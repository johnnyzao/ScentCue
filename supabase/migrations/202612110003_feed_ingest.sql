alter table scent_private.feeds
  add column lease_until timestamptz,
  add column last_attempt_at timestamptz,
  add column last_outcome text,
  add column source_imported_at timestamptz;

create function public.lease_product_feed(p_feed_id text)
returns jsonb language sql security definer set search_path = '' as $$
  update scent_private.feeds f set lease_until = now() + interval '10 minutes',
    last_attempt_at = now(), last_outcome = 'running'
    where f.id = p_feed_id and f.authorized_at <= now()
      and (f.lease_until is null or f.lease_until <= now())
    returning jsonb_build_object('id', f.id, 'merchantHosts', f.merchant_hosts,
      'affiliate', f.affiliate, 'startedAt', f.last_attempt_at);
$$;

create function public.record_feed_failure(p_feed_id text, p_started_at timestamptz)
returns void language sql security definer set search_path = '' as $$
  update scent_private.feeds set last_outcome = 'failed', lease_until = null
    where id = p_feed_id and last_attempt_at = p_started_at;
$$;

create function public.ingest_product_feed(
  p_feed_id text, p_started_at timestamptz, p_imported_at timestamptz, p_rows jsonb
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  f scent_private.feeds%rowtype;
  imported integer;
  unmatched integer;
begin
  select * into f from scent_private.feeds where id = p_feed_id for update;
  if not found or f.authorized_at is null or f.authorized_at > now() or
     f.last_attempt_at is distinct from p_started_at or not coalesce(f.lease_until > now(), false)
  then raise exception 'inactive_feed' using errcode = '42501';
  end if;
  if coalesce(jsonb_typeof(p_rows), '') <> 'array' or jsonb_array_length(p_rows) = 0 or
     jsonb_array_length(p_rows) > 40000 or p_imported_at is null or
     p_imported_at > p_started_at + interval '5 minutes' or
     p_imported_at < now() - make_interval(secs => f.max_age_seconds) or
     p_imported_at < coalesce(f.source_imported_at, '-infinity'::timestamptz)
  then raise exception 'invalid_feed' using errcode = '22023';
  end if;
  -- Remove offers for entries that left this complete snapshot or can no longer be trusted.
  update scent_private.offers o set in_stock = false
  where o.feed_id = p_feed_id and o.in_stock
    and not exists (
      select 1 from jsonb_to_recordset(p_rows) as row(
        sku text, gtin text, region text
      ) join scent_private.feed_matches m
        on m.feed_id = p_feed_id and m.sku = row.sku
        and m.reviewed_at <= p_started_at
        and (m.gtin is null or row.gtin = m.gtin)
      where row.sku = o.sku and row.region = o.region
    );

  insert into scent_private.unmatched_products (feed_id, sku, title, gtin, reason, seen_at)
  select distinct on (row.sku) p_feed_id, row.sku, row.title, row.gtin,
    case when m.sku is null then 'unmapped' else 'gtin_changed' end, p_started_at
    from jsonb_to_recordset(p_rows) as row(sku text, title text, gtin text)
    left join scent_private.feed_matches m on m.feed_id = p_feed_id and m.sku = row.sku
    where m.sku is null or m.gtin is not null and row.gtin is distinct from m.gtin
    order by row.sku
    on conflict (feed_id, sku) do update set
      title = excluded.title, gtin = excluded.gtin, reason = excluded.reason, seen_at = excluded.seen_at;
  get diagnostics unmatched = row_count;

  with updated as (
    insert into scent_private.offers (
      feed_id, sku, region, price_cents, shipping_cents, in_stock, url, verified_at
    )
    select p_feed_id, row.sku, row.region, row.price_cents, row.shipping_cents,
      row.in_stock, row.url, least(p_imported_at, p_started_at)
    from jsonb_to_recordset(p_rows) as row(
      sku text, gtin text, region text, price_cents integer, shipping_cents integer, in_stock boolean, url text
    ) join scent_private.feed_matches m
      on m.feed_id = p_feed_id and m.sku = row.sku and m.reviewed_at <= p_started_at
      and (m.gtin is null or row.gtin = m.gtin)
    where split_part(row.url, '/', 3) = any(f.merchant_hosts)
    on conflict (feed_id, sku, region) do update set
      price_cents = excluded.price_cents, shipping_cents = excluded.shipping_cents,
      in_stock = excluded.in_stock, url = excluded.url, verified_at = excluded.verified_at
    where offers.verified_at <= excluded.verified_at
    returning id, verified_at, price_cents, shipping_cents, in_stock
  ), recorded as (
    insert into scent_private.observations (offer_id, verified_at, price_cents, shipping_cents)
    select id, verified_at, price_cents, shipping_cents from updated
      where f.show_history and in_stock
    on conflict do nothing
  )
  select count(*) into imported from updated;

  delete from scent_private.unmatched_products u where u.feed_id = p_feed_id
    and (u.seen_at < now() - interval '30 days' or exists (
      select 1 from scent_private.offers o
      where o.feed_id = p_feed_id and o.sku = u.sku and o.verified_at = least(p_imported_at, p_started_at)
    ));
  update scent_private.feeds set lease_until = null,
    last_success_at = now(), source_imported_at = p_imported_at, last_outcome = 'ready' where id = p_feed_id;
  return jsonb_build_object('imported', imported, 'unmatched', unmatched);
end;
$$;

revoke all on function public.lease_product_feed(text), public.record_feed_failure(text,timestamptz),
  public.ingest_product_feed(text,timestamptz,timestamptz,jsonb) from public, anon, authenticated;
grant execute on function public.lease_product_feed(text), public.record_feed_failure(text,timestamptz),
  public.ingest_product_feed(text,timestamptz,timestamptz,jsonb) to service_role;
