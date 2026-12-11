create table scent_private.feeds (
  id text primary key,
  merchant text not null,
  merchant_hosts text[] not null,
  authorized_at timestamptz,
  show_history boolean not null default false,
  allow_alerts boolean not null default false,
  affiliate boolean not null default false,
  max_age_seconds integer not null check (max_age_seconds between 60 and 172800),
  last_success_at timestamptz
);

create table scent_private.feed_matches (
  feed_id text not null references scent_private.feeds on delete cascade,
  sku text not null,
  catalog_id text not null,
  volume_ml numeric(10,3) not null check (volume_ml > 0),
  format text not null check (format in ('bottle','sample','decant','refill','tester','set')),
  gtin text check (gtin ~ '^[0-9]{8,14}$'),
  reviewed_at timestamptz not null,
  primary key (feed_id, sku)
);

create table scent_private.unmatched_products (
  feed_id text not null references scent_private.feeds on delete cascade,
  sku text not null,
  title text not null,
  gtin text,
  reason text not null check (reason in ('unmapped','gtin_changed')),
  seen_at timestamptz not null,
  primary key (feed_id, sku)
);

create table scent_private.offers (
  id uuid primary key default gen_random_uuid(),
  feed_id text not null,
  sku text not null,
  region text not null check (region in ('mainland','azores','madeira')),
  price_cents integer not null check (price_cents between 1 and 10000000),
  shipping_cents integer check (shipping_cents between 0 and 1000000),
  in_stock boolean not null,
  url text not null check (url ~ '^https://' and length(url) <= 4096),
  verified_at timestamptz not null,
  unique (feed_id, sku, region),
  foreign key (feed_id, sku) references scent_private.feed_matches on delete cascade
);

create table scent_private.observations (
  offer_id uuid not null references scent_private.offers on delete cascade,
  verified_at timestamptz not null,
  price_cents integer not null,
  shipping_cents integer,
  primary key (offer_id, verified_at)
);

create table scent_private.price_alerts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users on delete cascade,
  catalog_id text not null check (length(catalog_id) between 1 and 200),
  volume_ml numeric(10,3) not null check (volume_ml > 0),
  format text not null check (format in ('bottle','sample','decant','refill','tester','set')),
  region text not null check (region in ('mainland','azores','madeira')),
  mode text not null check (mode in ('target','drop')),
  basis text not null check (basis in ('total','item')),
  target_cents integer check (target_cents between 1 and 11000000),
  merchant text check (length(merchant) between 1 and 200),
  active boolean not null,
  muted boolean not null,
  created_at timestamptz not null default now(),
  condition_met boolean not null default false,
  last_cents integer,
  rule_version integer not null default 1,
  check (mode <> 'target' or target_cents is not null)
);

create index price_alerts_by_owner on scent_private.price_alerts(user_id, created_at, id);

create table scent_private.price_events (
  id uuid primary key default gen_random_uuid(),
  alert_id uuid not null references scent_private.price_alerts on delete cascade,
  offer_id uuid references scent_private.offers on delete set null,
  rule_version integer not null,
  catalog_id text not null,
  region text not null,
  volume_ml numeric(10,3) not null,
  format text not null,
  basis text not null,
  observed_cents integer not null,
  offer_verified_at timestamptz not null,
  created_at timestamptz not null default now(),
  unique (alert_id, rule_version, offer_id, offer_verified_at)
);

create table scent_private.push_devices (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users on delete cascade,
  token text not null unique check (length(token) between 20 and 4096),
  locale text not null check (locale in ('pt-PT','en')),
  active boolean not null default true,
  updated_at timestamptz not null default now()
);

create table scent_private.push_queue (
  event_id uuid not null references scent_private.price_events on delete cascade,
  device_id uuid not null references scent_private.push_devices on delete cascade,
  sent_at timestamptz,
  next_at timestamptz not null default now(),
  attempts integer not null default 0,
  primary key (event_id, device_id)
);

alter table scent_private.feeds enable row level security;
alter table scent_private.feed_matches enable row level security;
alter table scent_private.unmatched_products enable row level security;
alter table scent_private.offers enable row level security;
alter table scent_private.observations enable row level security;
alter table scent_private.price_alerts enable row level security;
alter table scent_private.price_events enable row level security;
alter table scent_private.push_devices enable row level security;
alter table scent_private.push_queue enable row level security;

create function scent_private.fresh_offers(p_catalog_id text, p_volume_ml numeric, p_region text)
returns table (id uuid, catalog_id text, volume_ml numeric, format text,
  merchant text, price_cents integer, shipping_cents integer, in_stock boolean,
  url text, verified_at timestamptz, affiliate boolean, allow_alerts boolean)
language sql stable set search_path = '' as $$
  select offers.id, matches.catalog_id, matches.volume_ml, matches.format,
    feeds.merchant, offers.price_cents, offers.shipping_cents, offers.in_stock,
    offers.url, offers.verified_at, feeds.affiliate, feeds.allow_alerts
    from scent_private.offers offers
    join scent_private.feed_matches matches using (feed_id, sku)
    join scent_private.feeds feeds on feeds.id = offers.feed_id
    where feeds.authorized_at <= now() and matches.reviewed_at <= now()
      and offers.verified_at >= now() - make_interval(secs => feeds.max_age_seconds)
      and matches.catalog_id = p_catalog_id and offers.region = p_region
      and (p_volume_ml is null or matches.volume_ml = p_volume_ml);
$$;

create function public.get_offers(
  p_catalog_id text, p_volume_ml numeric default null, p_region text default 'mainland'
) returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'id', id, 'catalogId', catalog_id, 'volumeMl', volume_ml, 'format', format,
    'merchant', merchant, 'priceCents', price_cents, 'shippingCents', shipping_cents,
    'totalCents', price_cents + shipping_cents, 'verifiedAt', verified_at, 'url', url,
    'inStock', in_stock, 'affiliate', affiliate, 'currency', 'EUR', 'region', p_region,
    'alertsAvailable', allow_alerts
  ) order by in_stock desc, (price_cents + shipping_cents) nulls last, price_cents, id), '[]'::jsonb)
  from scent_private.fresh_offers(p_catalog_id, p_volume_ml, p_region);
$$;

create function public.get_price_history(p_offer_id uuid, p_platform text default null)
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(jsonb_build_object(
    'verifiedAt', h.verified_at, 'priceCents', h.price_cents, 'shippingCents', h.shipping_cents
  ) order by h.verified_at), '[]'::jsonb)
    from scent_private.observations h
    join scent_private.offers o on o.id = h.offer_id
    join scent_private.feeds f on f.id = o.feed_id
    where scent_private.is_pro(scent_private.require_user(true), p_platform)
      and h.offer_id = p_offer_id and f.show_history and f.authorized_at <= now()
      and h.verified_at >= now() - interval '90 days';
$$;

create function scent_private.alert_json(a scent_private.price_alerts)
returns jsonb language sql immutable set search_path = '' as $$
  select jsonb_build_object(
    'id', a.id, 'catalogId', a.catalog_id, 'volumeMl', a.volume_ml, 'format', a.format,
    'region', a.region, 'mode', a.mode, 'basis', a.basis, 'targetCents', a.target_cents,
    'merchant', a.merchant, 'active', a.active, 'muted', a.muted, 'conditionMet', a.condition_met);
$$;

create function public.get_price_alerts()
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(scent_private.alert_json(a) order by a.created_at, a.id), '[]'::jsonb)
  from scent_private.price_alerts a where a.user_id = scent_private.require_user(true);
$$;

create function public.get_price_events()
returns jsonb language sql stable security definer set search_path = '' as $$
  select coalesce(jsonb_agg(payload order by event_time desc), '[]'::jsonb)
  from (
    select e.created_at as event_time, jsonb_build_object(
      'id', e.id, 'alertId', a.id, 'offerId', e.offer_id,
      'catalogId', e.catalog_id, 'region', e.region, 'volumeMl', e.volume_ml,
      'format', e.format, 'basis', e.basis, 'priceCents', e.observed_cents,
      'verifiedAt', e.offer_verified_at, 'createdAt', e.created_at) as payload
    from scent_private.price_alerts a join scent_private.price_events e on e.alert_id = a.id
    where a.user_id = scent_private.require_user(true) order by e.created_at desc limit 200
  ) items;
$$;

create function scent_private.evaluate_alert(p_id uuid)
returns void language plpgsql set search_path = '' as $$
declare
  a scent_private.price_alerts%rowtype;
  quote record;
  reached boolean;
  event_id uuid;
begin
  select * into a from scent_private.price_alerts where id = p_id and active for update;
  if not found then return; end if;
  select o.*, case a.basis when 'total' then o.price_cents + o.shipping_cents
      else o.price_cents end as basis_price into quote
    from scent_private.fresh_offers(a.catalog_id, a.volume_ml, a.region) o
    where o.allow_alerts and o.in_stock and o.format = a.format
      and (a.basis <> 'total' or o.shipping_cents is not null)
      and (a.merchant is null or o.merchant = a.merchant)
    order by basis_price, o.id limit 1;
  -- Stale, unavailable or incomplete quotes cannot fire or reset a condition.
  if not found then return; end if;

  reached := case
    when a.mode = 'target' then quote.basis_price <= a.target_cents
    when a.last_cents is null then false
    when a.condition_met then quote.basis_price <= a.last_cents
    else quote.basis_price < a.last_cents
  end;
  update scent_private.price_alerts set condition_met = reached, last_cents = quote.basis_price
    where id = p_id;
  if reached and not a.condition_met then
    insert into scent_private.price_events (alert_id, offer_id, rule_version, catalog_id,
      region, volume_ml, format, basis, observed_cents, offer_verified_at)
      values (p_id, quote.id, a.rule_version, a.catalog_id, a.region, a.volume_ml, a.format,
        a.basis, quote.basis_price, quote.verified_at)
      on conflict do nothing returning id into event_id;
    if event_id is not null and not a.muted then
      insert into scent_private.push_queue (event_id, device_id)
        select event_id, d.id from scent_private.push_devices d
        where d.user_id = a.user_id and d.active and d.updated_at > now() - interval '90 days'
        on conflict do nothing;
    end if;
  end if;
end;
$$;

create function public.save_price_alert(p_rule jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  account_id uuid := scent_private.require_user(true);
  alert_id uuid := coalesce((p_rule->>'id')::uuid, gen_random_uuid());
  max_alerts integer := case when scent_private.is_pro(account_id, p_rule->>'platform') then 20 else 1 end;
  catalog text := p_rule->>'catalogId';
  volume numeric := (p_rule->>'volumeMl')::numeric;
  format text := coalesce(p_rule->>'format', 'bottle');
  region text := coalesce(p_rule->>'region', 'mainland');
  mode text := p_rule->>'mode';
  basis text := coalesce(p_rule->>'basis', 'total');
  target integer := (p_rule->>'targetCents')::integer;
  merchant text := p_rule->>'merchant';
  enabled boolean := coalesce((p_rule->>'active')::boolean, true);
  muted boolean := coalesce((p_rule->>'muted')::boolean, false);
  existing scent_private.price_alerts%rowtype;
  rule_changed boolean;
begin
  if jsonb_typeof(p_rule) is distinct from 'object' or volume is null or volume <> round(volume, 3) then
    raise exception 'invalid_rule' using errcode = '22023';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(account_id::text, 2048));
  select * into existing from scent_private.price_alerts a where a.id = alert_id for update;
  if found and existing.user_id <> account_id then
    raise exception 'alert_unavailable' using errcode = '42501';
  end if;
  if enabled and (select count(*) from scent_private.price_alerts a
       where a.active and a.user_id = account_id and a.id <> alert_id) >= max_alerts then
    raise exception 'alert_limit' using errcode = '22023';
  end if;
  rule_changed := (existing.catalog_id, existing.volume_ml, existing.format, existing.region,
    existing.mode, existing.basis, existing.target_cents, existing.merchant)
    is distinct from (catalog, volume, format, region, mode, basis, target, merchant);
  insert into scent_private.price_alerts (
    id,user_id,catalog_id,volume_ml,format,region,mode,basis,target_cents,merchant,active,muted
  ) values (alert_id,account_id,catalog,volume,format,region,mode,basis,target,merchant,enabled,muted)
  on conflict (id) do update set
    catalog_id = excluded.catalog_id, volume_ml = excluded.volume_ml, format = excluded.format,
    region = excluded.region, mode = excluded.mode, basis = excluded.basis, target_cents = excluded.target_cents,
    merchant = excluded.merchant, active = excluded.active, muted = excluded.muted,
    rule_version = case when rule_changed then price_alerts.rule_version + 1 else price_alerts.rule_version end,
    condition_met = (not rule_changed and price_alerts.condition_met),
    last_cents = case when rule_changed then null else price_alerts.last_cents end
  where price_alerts.user_id = account_id;
  if not found then raise exception 'alert_unavailable' using errcode = '42501'; end if;
  perform scent_private.evaluate_alert(alert_id);
  return (select scent_private.alert_json(a) from scent_private.price_alerts a where a.id = alert_id);
end;
$$;

create function public.delete_price_alert(p_id uuid)
returns void language sql security definer set search_path = '' as $$
  delete from scent_private.price_alerts where id = p_id and user_id = scent_private.require_user(true);
$$;

create function public.set_push_device(p_token text, p_locale text, p_active boolean)
returns void language plpgsql security definer set search_path = '' as $$
declare
  account_id uuid := scent_private.require_user(true);
begin
  if p_active then
    insert into scent_private.push_devices (user_id, token, locale)
      values (account_id, p_token, p_locale)
      on conflict (token) do update set
        user_id = excluded.user_id, locale = excluded.locale, active = true, updated_at = now();
  else
    delete from scent_private.push_devices where token = p_token and user_id = account_id;
  end if;
end;
$$;

create function public.process_price_alerts()
returns integer language plpgsql security definer set search_path = '' as $$
declare
  candidate record;
  processed integer := 0;
begin
  -- Apply the current entitlement after a purchase revocation. Keep rule data for later editing.
  update scent_private.price_alerts a set active = false from (
    select id, user_id, row_number() over (partition by user_id order by created_at, id) as rank
      from scent_private.price_alerts where active
  ) excess where excess.id = a.id and excess.rank >
    case when scent_private.is_pro(excess.user_id, 'ios') or scent_private.is_pro(excess.user_id, 'android')
      then 20 else 1 end;

  for candidate in select id from scent_private.price_alerts where active order by id for update skip locked
  loop
    perform scent_private.evaluate_alert(candidate.id);
    processed := processed + 1;
  end loop;
  delete from scent_private.observations where verified_at < now() - interval '90 days';
  delete from scent_private.push_queue where next_at < now() - interval '2 days';
  delete from scent_private.push_devices where updated_at < now() - interval '90 days';
  return processed;
end;
$$;

create function public.lease_push_messages(p_count integer default 50)
returns table (event_id uuid, device_id uuid, token text, locale text, attempt integer)
language sql security definer set search_path = '' as $$
  with pending as (
    select q.event_id, q.device_id, d.token, d.locale
    from scent_private.push_queue q join scent_private.push_devices d on d.id = q.device_id
      join scent_private.price_events e on e.id = q.event_id
      join scent_private.price_alerts a on a.id = e.alert_id and a.user_id = d.user_id
      join scent_private.offers o on o.id = e.offer_id
      join scent_private.feeds f on f.id = o.feed_id
      join scent_private.feed_matches m on m.feed_id = o.feed_id and m.sku = o.sku
    where q.sent_at is null and q.attempts < 5 and q.next_at <= now()
      and e.created_at > now() - interval '1 day' and d.active and a.active and not a.muted
      and a.rule_version = e.rule_version and a.condition_met
      and m.catalog_id = e.catalog_id and m.volume_ml = e.volume_ml
      and m.format = e.format and o.region = e.region
      and f.authorized_at <= now() and f.allow_alerts and o.in_stock
      and o.verified_at >= now() - make_interval(secs => f.max_age_seconds)
      and case a.basis when 'total' then o.price_cents + o.shipping_cents
          else o.price_cents end <= e.observed_cents
    order by q.next_at limit least(100, greatest(1, p_count)) for update of q skip locked
  )
  update scent_private.push_queue q set attempts = attempts + 1,
    next_at = now() + make_interval(mins => 5 * (q.attempts + 1))
  from pending p where q.event_id = p.event_id and q.device_id = p.device_id
  returning q.event_id, q.device_id, p.token, p.locale, q.attempts;
$$;

create function public.finish_push_message(
  p_event_id uuid, p_device_id uuid, p_attempt integer, p_status text
) returns void language plpgsql security definer set search_path = '' as $$
begin
  if p_status = 'unregistered' then
    delete from scent_private.push_devices d where d.id = p_device_id and exists (
      select 1 from scent_private.push_queue q where q.device_id = d.id
        and q.event_id = p_event_id and q.attempts = p_attempt);
  elsif p_status = 'sent' then
    update scent_private.push_queue set sent_at = now() where event_id = p_event_id
      and device_id = p_device_id and attempts = p_attempt;
  elsif p_status <> 'retry' then
    raise exception 'invalid_status' using errcode = '22023';
  end if;
end;
$$;

revoke all on function public.get_offers(text,numeric,text), public.get_price_history(uuid,text),
  public.get_price_alerts(), public.get_price_events(), public.save_price_alert(jsonb),
  public.delete_price_alert(uuid), public.set_push_device(text,text,boolean),
  public.process_price_alerts(), public.lease_push_messages(integer),
  public.finish_push_message(uuid,uuid,integer,text)
  from public, anon, authenticated;
grant execute on function public.get_offers(text,numeric,text) to anon, authenticated;
grant execute on function public.get_price_history(uuid,text), public.get_price_alerts(),
  public.get_price_events(), public.save_price_alert(jsonb), public.delete_price_alert(uuid),
  public.set_push_device(text,text,boolean) to authenticated;
grant execute on function public.process_price_alerts(), public.lease_push_messages(integer),
  public.finish_push_message(uuid,uuid,integer,text) to service_role;
