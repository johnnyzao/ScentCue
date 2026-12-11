begin;
insert into auth.users values
  ('00000000-0000-0000-0000-000000000001', false, now()),
  ('00000000-0000-0000-0000-000000000002', false, now()),
  ('00000000-0000-0000-0000-000000000003', true, null),
  ('00000000-0000-0000-0000-000000000004', true, null);

create function pg_temp.assert(value boolean, label text) returns void language plpgsql as $$
begin
  if value is distinct from true then raise exception 'Failed %', label; end if;
end;
$$;

set local role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000001', true);

select pg_temp.assert(public.get_collection() = '{"version":0,"entries":[]}', 'empty collection');
select pg_temp.assert(public.sync_collection(0, '[{"id":"local-1","name":"A","destination":"wishlist"}]')->>'version' = '1', 'save');
select pg_temp.assert(public.sync_collection(0, '[{"id":"local-1","name":"A","destination":"wishlist"}]')->>'version' = '1', 'network retry');
select pg_temp.assert(public.sync_collection(0, '[]')->>'applied' = 'false', 'version conflict');
select pg_temp.assert(public.sync_collection(1, '[]')->>'version' = '2', 'delete');
select pg_temp.assert(public.sync_collection(1, '[{"id":"local-1"}]')->>'applied' = 'false', 'deleted entry cannot resurrect');

do $$
begin
  perform public.sync_collection(2, '[{"id":"dupe"},{"id":"dupe"}]');
  raise exception 'Accepted duplicate ID';
exception when invalid_parameter_value then null;
end;
$$;

do $$
begin
  perform public.sync_collection(2, '[{"id":"example","example":true}]');
  raise exception 'Accepted demo entry';
exception when invalid_parameter_value then null;
end;
$$;

select pg_temp.assert(not has_schema_privilege('authenticated', 'scent_private','usage'), 'schema isolation');
select pg_temp.assert(not has_function_privilege('authenticated', 'public.process_price_alerts()', 'execute'), 'service only');

select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000002', true);
select pg_temp.assert(public.get_collection() = '{"version":0,"entries":[]}', 'other user isolation');
select pg_temp.assert(public.get_pro() = '{"active":false}', 'no local bypass');

select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000003', true);
do $$
begin
  perform public.get_collection();
  raise exception 'Guest can synchronise inventory';
exception when insufficient_privilege then null;
end;
$$;

reset role;
set local role service_role;
select pg_temp.assert(
  public.record_store_purchase('00000000-0000-0000-0000-000000000003',
    'ios','sandbox',repeat('a',64),'1','scent_cue_pro',true,now(),false)->>'active' = 'true',
  'guest purchase on iOS');
select pg_temp.assert(
  public.record_store_purchase('00000000-0000-0000-0000-000000000001',
    'ios','sandbox',repeat('a',64),'1','scent_cue_pro',true,now(),true)->>'active' = 'true',
  'explicit link to durable account');
select pg_temp.assert(
  public.record_store_purchase('00000000-0000-0000-0000-000000000002',
    'ios','sandbox',repeat('a',64),'1','scent_cue_pro',true,now(),true)->>'status' = 'purchase_already_linked',
  'link collision');
select pg_temp.assert(
  public.record_store_purchase('00000000-0000-0000-0000-000000000004',
    'ios','sandbox',repeat('a',64),'1','scent_cue_pro',true,now(),false)->>'active' = 'true',
  'new guest can restore same-platform purchase');
select pg_temp.assert(
  public.record_store_purchase('00000000-0000-0000-0000-000000000001',
    'android','sandbox',repeat('b',64),'2','scent_cue_pro',true,now(),true)->>'active' = 'true',
  'second valid purchase');

set local role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000001', true);
select pg_temp.assert(public.get_pro('android')->>'active' = 'true', 'cross store Pro');
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000004', true);
select pg_temp.assert(public.get_pro('ios')->>'active' = 'true', 'guest on original platform');
select pg_temp.assert(public.get_pro('android')->>'active' = 'false', 'guest cannot use other platform');

set local role service_role;
select public.record_store_purchase(null, 'ios','sandbox',repeat('a',64),'1','scent_cue_pro',false,now() + interval '1 second',false);
select public.record_store_purchase(null, 'ios','sandbox',repeat('a',64),'1','scent_cue_pro',true,now(),false);
set local role authenticated;
select pg_temp.assert(public.get_pro('ios')->>'active' = 'false', 'old response cannot reverse refund');
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000001', true);
select pg_temp.assert(public.get_pro()->>'active' = 'true', 'other purchase survives refund');
reset role;

insert into scent_private.feeds (id, merchant, merchant_hosts, authorized_at, show_history, allow_alerts, max_age_seconds)
values ('synthetic', 'Fixture', '{fixture.invalid}', now() - interval '1 week', true, true, 600),
       ('disabled', 'Fixture', '{fixture.invalid}', null, false, false, 600);
insert into scent_private.feed_matches values
  ('synthetic','edt','edt',100,'bottle',null,now()),
  ('synthetic','edp','edp',50,'bottle',null,now()),
  ('synthetic','sample','edp',50,'sample',null,now());

set local role authenticated;
select public.set_push_device('synthetic-token-0000000001', 'pt-PT', true);
select public.save_price_alert('{
  "id":"11111111-0000-0000-0000-000000000001","mode":"target",
  "catalogId":"edp","volumeMl":50,"targetCents":6500,"basis":"total"
}');
select pg_temp.assert(public.get_price_events() = '[]', 'no offer when creating a rule');
set local role service_role;

do $$
declare
  lease jsonb := public.lease_product_feed('synthetic');
  started timestamptz := (lease->>'startedAt')::timestamptz;
  decision jsonb;
begin
  perform pg_temp.assert(public.lease_product_feed('disabled') is null, 'unauthorized sources never imported');
  perform pg_temp.assert(public.lease_product_feed('synthetic') is null, 'feed lease prevents concurrent imports');
  decision := public.ingest_product_feed('synthetic', started, started - interval '2 seconds', '[
    {"sku":"edp","title":"EDP","region":"mainland","price_cents":6200,"in_stock":true,"url":"https://fixture.invalid/edp"},
    {"sku":"edt","title":"EDT","region":"mainland","price_cents":4900,"shipping_cents":0,"in_stock":true,"url":"https://fixture.invalid/edt"},
    {"sku":"sample","title":"Sample","region":"mainland","price_cents":500,"shipping_cents":0,"in_stock":true,"url":"https://fixture.invalid/sample"},
    {"sku":"other","title":"Other","region":"mainland","price_cents":7000,"shipping_cents":0,"in_stock":true,"url":"https://fixture.invalid/other"}
  ]');
  perform pg_temp.assert(decision = '{"imported":3,"unmatched":1}', 'variant review and atomic feed');
end;
$$;

select public.process_price_alerts();
set local role authenticated;
select pg_temp.assert(public.get_price_events() = '[]', 'wrong variant, format and unknown shipping');
select pg_temp.assert(public.get_offers('edp', 50)->0->>'format' = 'sample', 'unknown shipping ordered after known total');
select pg_temp.assert(public.get_offers('edp', 50, 'madeira') = '[]', 'absence in islands');
reset role;

update scent_private.offers set in_stock=false, shipping_cents = 200
where sku = 'edp';
select public.process_price_alerts();
select pg_temp.assert(public.get_price_events() = '[]', 'out of stock');

update scent_private.offers set in_stock=true, price_cents = 6700, shipping_cents = 200
where sku = 'edp';
select public.process_price_alerts();
select pg_temp.assert(public.get_price_events() = '[]', '6900 delivered');

update scent_private.offers set price_cents = 6200, verified_at = now()
where sku = 'edp';
select public.process_price_alerts();
select public.process_price_alerts();
select pg_temp.assert(jsonb_array_length(public.get_price_events()) = 1, 'deduplication');
select pg_temp.assert(public.get_price_events()->0->>'priceCents' = '6400', '6200 + 200 qualifies');
select pg_temp.assert((select count(*)=1 from public.lease_push_messages()) = true, 'one push leased');
select pg_temp.assert((select count(*)=0 from public.lease_push_messages()) = true, 'lease prevents double sends');

set local role authenticated;
select set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-000000000002', true);
select pg_temp.assert(public.get_price_alerts() = '[]' and public.get_price_events() = '[]', 'price alert isolation');
do $$
begin
  perform public.save_price_alert('{"id":"11111111-0000-0000-0000-000000000001","mode":"target",
  "catalogId":"edp","volumeMl":50,"targetCents":6500}');
  raise exception 'Other account can edit alert';
exception when insufficient_privilege then null;
end;
$$;
select pg_temp.assert(public.save_price_alert('{
  "id":"11111111-0000-0000-0000-000000000002","mode":"target",
  "catalogId":"edp","volumeMl":50,"targetCents":6500
}')->>'conditionMet' = 'true', 'already below price target');
do $$
begin
  perform public.save_price_alert('{"mode":"drop","catalogId":"edp","volumeMl":50}');
  raise exception 'Free account can exceed limit';
exception when invalid_parameter_value then null;
end;
$$;
select public.delete_price_alert('11111111-0000-0000-0000-000000000002');
select public.save_price_alert('{"mode":"drop","catalogId":"edp","volumeMl":50}');
select pg_temp.assert(public.get_price_events() = '[]', 'baseline suppresses drop at creation');

reset role;
update scent_private.offers set price_cents = 5700, verified_at = now() + interval '1 second'
where sku = 'edp';
select public.process_price_alerts();
select pg_temp.assert(jsonb_array_length(public.get_price_events()) = 1, 'observed drop');
update scent_private.offers set price_cents = 5900 where sku = 'edp';
select public.process_price_alerts();
update scent_private.offers set price_cents = 5800, verified_at = now() + interval '2 seconds'
where sku = 'edp';
select public.process_price_alerts();
select pg_temp.assert(jsonb_array_length(public.get_price_events()) = 2, 'drop rearmed after price increase');
update scent_private.offers set verified_at = now() - interval '1 hour' where sku = 'edp';
select pg_temp.assert(public.get_offers('edp', 50)->1 is null, 'stale offer hidden');

delete from auth.users where id = '00000000-0000-0000-0000-000000000001';
select pg_temp.assert(
  not exists (select 1 from scent_private.collections where owner_id = '00000000-0000-0000-0000-000000000001')
    and not exists (select 1 from scent_private.price_alerts where user_id = '00000000-0000-0000-0000-000000000001')
    and not exists (select 1 from scent_private.push_devices where user_id = '00000000-0000-0000-0000-000000000001'),
    'account cascade');
select pg_temp.assert(
  public.record_store_purchase('00000000-0000-0000-0000-000000000002',
    'android','sandbox',repeat('b',64),'2','scent_cue_pro',true,now(),true)->>'active' = 'true',
  'active purchase reclaimed after account deletion');
rollback;
select 'Scent Cue backend SQL contracts passed' as evidence;
