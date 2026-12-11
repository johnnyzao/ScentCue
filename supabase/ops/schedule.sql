-- Requires Supabase Cron, pg_net and two Vault secrets prepared by the operator.
-- scent_functions_url = https://<project-ref>.supabase.co/functions/v1
-- scent_job_secret is the same random value as SC_JOB_SECRET.
create extension if not exists pg_cron;
create extension if not exists pg_net;

select cron.schedule('scent-price-jobs', '15 */4 * * *', $job$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'scent_functions_url') || '/price-jobs',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' ||
      (select decrypted_secret from vault.decrypted_secrets where name = 'scent_job_secret')
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 55000
  )
$job$);

select cron.schedule('scent-purchase-reconciliation', '45 * * * *', $job$
  select net.http_post(
    url := (select decrypted_secret from vault.decrypted_secrets where name = 'scent_functions_url') || '/reconcile-purchases',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'Authorization', 'Bearer ' ||
      (select decrypted_secret from vault.decrypted_secrets where name = 'scent_job_secret')
    ),
    body := '{}'::jsonb,
    timeout_milliseconds := 55000
  )
$job$);
