create schema if not exists scent_private;
revoke all on schema scent_private from public, anon, authenticated;
grant usage on schema scent_private to service_role;

create table scent_private.collections (
  owner_id uuid primary key references auth.users(id) on delete cascade,
  version bigint not null check (version >= 0),
  entries jsonb not null
);

create table scent_private.purchases (
  platform text not null check (platform in ('ios', 'android')),
  environment text not null check (environment in ('production', 'sandbox')),
  fingerprint text not null check (fingerprint ~ '^[0-9a-f]{64}$'),
  proof_id text not null,
  product_id text not null,
  owner_id uuid references auth.users(id) on delete set null,
  active boolean not null,
  checked_at timestamptz not null,
  reconcile_after timestamptz not null default (now() + interval '1 day'),
  permanently_voided boolean not null default false,
  primary key (platform, environment, fingerprint)
);

create index purchases_by_owner on scent_private.purchases(owner_id) where active;

create table scent_private.purchase_sessions (
  user_id uuid not null references auth.users(id) on delete cascade,
  platform text not null,
  environment text not null,
  fingerprint text not null,
  validated_at timestamptz not null default now(),
  primary key (user_id, platform, environment, fingerprint),
  foreign key (platform, environment, fingerprint)
    references scent_private.purchases on delete cascade
);

alter table scent_private.collections enable row level security;
alter table scent_private.purchases enable row level security;
alter table scent_private.purchase_sessions enable row level security;

create function scent_private.require_user(p_allow_anonymous boolean default false)
returns uuid language plpgsql stable security definer set search_path = '' as $$
declare
  account_id uuid := auth.uid();
begin
  if account_id is null or not exists (
    select 1 from auth.users u where u.id = account_id and
      (p_allow_anonymous and coalesce(u.is_anonymous, false)
       or not coalesce(u.is_anonymous, false) and u.email_confirmed_at is not null)
  ) then
    raise exception 'account_required' using errcode = '42501';
  end if;
  return account_id;
end;
$$;

create function public.get_collection()
returns jsonb language plpgsql stable security definer set search_path = '' as $$
declare
  account_id uuid := scent_private.require_user();
begin
  return coalesce(
    (select jsonb_build_object('version', version, 'entries', entries)
       from scent_private.collections where owner_id = account_id),
    '{"version":0,"entries":[]}'::jsonb);
end;
$$;

create function public.sync_collection(p_version bigint, p_entries jsonb)
returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  account_id uuid := scent_private.require_user();
  current_version bigint;
  current_entries jsonb;
begin
  if p_version is null or p_version < 0 or p_entries is null or
     jsonb_typeof(p_entries) <> 'array' or octet_length(p_entries::text) > 4000000
  then raise exception 'invalid_collection' using errcode = '22023';
  end if;
  if exists (
    select 1 from jsonb_array_elements(p_entries) item
     where jsonb_typeof(item) <> 'object'
        or jsonb_typeof(item->'id') is distinct from 'string'
        or length(item->>'id') not between 1 and 200
        or item->'example' = 'true'::jsonb
  ) or exists (
    select 1 from jsonb_array_elements(p_entries) item
      group by item->>'id' having count(*) > 1
  ) then
    raise exception 'invalid_entries' using errcode = '22023';
  end if;
  insert into scent_private.collections values (account_id, 0, '[]')
    on conflict do nothing;
  select version, entries into current_version, current_entries
    from scent_private.collections where owner_id = account_id for update;

  -- Acknowledges an identical snapshot after a network failure without increasing its version.
  if current_entries = p_entries then
    return jsonb_build_object('applied', true, 'version', current_version, 'entries', current_entries);
  end if;
  if current_version <> p_version then
    return jsonb_build_object('applied', false, 'version', current_version, 'entries', current_entries);
  end if;
  update scent_private.collections
    set entries = p_entries, version = current_version + 1
    where owner_id = account_id;
  return jsonb_build_object('applied', true, 'version', current_version + 1, 'entries', p_entries);
end;
$$;

create function scent_private.is_pro(p_user_id uuid, p_platform text default null)
returns boolean language sql stable set search_path = '' as $$
  select exists (select 1 from scent_private.purchases
                  where owner_id = p_user_id and active)
      or exists (
        select 1 from scent_private.purchase_sessions sessions
          join scent_private.purchases purchases using (platform, environment, fingerprint)
        where sessions.user_id = p_user_id and sessions.platform = p_platform
          and purchases.active and sessions.validated_at > now() - interval '30 days');
$$;

create function public.get_pro(p_platform text default null)
returns jsonb language sql stable security definer set search_path = '' as $$
  select jsonb_build_object('active',
    scent_private.is_pro(scent_private.require_user(true), p_platform));
$$;

-- Server only. Store proof is linked to a durable account after explicit consent.
create function public.record_store_purchase(
  p_user_id uuid, p_platform text, p_environment text, p_fingerprint text,
  p_proof_id text, p_product_id text, p_active boolean,
  p_checked_at timestamptz, p_link boolean
) returns jsonb language plpgsql security definer set search_path = '' as $$
declare
  purchase_owner uuid;
  is_guest boolean;
  can_link boolean;
  purchase_active boolean;
begin
  if p_user_id is not null then
    select coalesce(is_anonymous, false),
           not coalesce(is_anonymous, false) and email_confirmed_at is not null
      into is_guest, can_link from auth.users where id = p_user_id;
    if not found or not (coalesce(is_guest, false) or coalesce(can_link, false)) then
      raise exception 'account_required' using errcode = '42501';
    end if;
  end if;
  insert into scent_private.purchases (
    platform, environment, fingerprint, proof_id, product_id, active, checked_at
  ) values (p_platform, p_environment, p_fingerprint, p_proof_id, p_product_id, p_active, p_checked_at)
  on conflict (platform, environment, fingerprint) do update set
    active = excluded.active, checked_at = excluded.checked_at,
    reconcile_after = now() + interval '1 day'
    where not purchases.permanently_voided and
      (excluded.checked_at > purchases.checked_at
      or excluded.checked_at = purchases.checked_at and not excluded.active);

  select owner_id, active into purchase_owner, purchase_active
    from scent_private.purchases
    where platform = p_platform and environment = p_environment and fingerprint = p_fingerprint
    for update;

  if not purchase_active or p_user_id is null then
    return jsonb_build_object('status', 'recorded', 'active', purchase_active);
  end if;
  if p_link then
    if not coalesce(can_link, false) then
      return jsonb_build_object('status', 'account_required', 'active', false);
    end if;
    if purchase_owner is not null and purchase_owner <> p_user_id then
      return jsonb_build_object('status', 'purchase_already_linked', 'active', false);
    end if;
    update scent_private.purchases set owner_id = p_user_id
      where platform = p_platform and environment = p_environment and fingerprint = p_fingerprint;
  elsif not is_guest and purchase_owner is distinct from p_user_id then
    return jsonb_build_object('status',
      case when purchase_owner is null then 'link_required' else 'purchase_already_linked' end,
      'active', false);
  end if;
  insert into scent_private.purchase_sessions (user_id, platform, environment, fingerprint)
    values (p_user_id, p_platform, p_environment, p_fingerprint)
    on conflict (user_id, platform, environment, fingerprint)
    do update set validated_at = now();
  return jsonb_build_object('status', 'recorded', 'active', true);
end;
$$;

create function public.void_google_purchase(p_environment text, p_fingerprint text)
returns void language sql security definer set search_path = '' as $$
  update scent_private.purchases set active = false, permanently_voided = true, checked_at = now()
  where platform = 'android' and environment = p_environment and fingerprint = p_fingerprint;
$$;

create function public.store_purchase_candidates(p_environment text, p_count integer default 12)
returns table (platform text, environment text, proof_id text)
language sql security definer set search_path = '' as $$
  with selected as (
    select p.platform, p.fingerprint from scent_private.purchases p
    where p.active and p.environment = p_environment and p.reconcile_after <= now()
    order by p.reconcile_after limit least(50, greatest(1, p_count)) for update skip locked
  )
  update scent_private.purchases p set reconcile_after = now() + interval '1 hour'
  from selected s where p.environment = p_environment and p.platform = s.platform
    and p.fingerprint = s.fingerprint
  returning p.platform, p.environment, p.proof_id;
$$;

revoke all on function public.get_collection(), public.sync_collection(bigint,jsonb),
  public.get_pro(text),
  public.record_store_purchase(uuid,text,text,text,text,text,boolean,timestamptz,boolean),
  public.void_google_purchase(text,text),
  public.store_purchase_candidates(text,integer)
  from public, anon, authenticated;
grant execute on function public.get_collection(), public.sync_collection(bigint,jsonb),
  public.get_pro(text) to authenticated;
grant execute on function public.record_store_purchase(uuid,text,text,text,text,text,boolean,timestamptz,boolean),
  public.void_google_purchase(text,text),
  public.store_purchase_candidates(text,integer) to service_role;
