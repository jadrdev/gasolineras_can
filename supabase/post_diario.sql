-- Lanza cada mañana el flujo «Post diario» de GitHub Actions.
--
-- GitHub no es fiable con sus tareas programadas: en diciembre de 2026 lanzaba
-- 1 o 2 de los 8 intentos diarios, casi siempre fuera de 9:00-13:00 de
-- Canarias, y la mayoría de días no salía el post. pg_cron sí es puntual, así
-- que desde aquí se llama a la API de GitHub (workflow_dispatch) con
-- prueba=false. El flujo no mira la hora cuando se lanza así, pero sí si ya
-- hay post de hoy, de modo que el segundo intento solo publica si el primero
-- falló.
--
-- pg_cron va en UTC: 9:07 y 10:07 UTC son 9:07 y 10:07 en Canarias en
-- invierno, y 10:07 y 11:07 en verano.
--
-- Necesita en el Vault el secreto github_post_diario_token: un token de
-- GitHub de grano fino, solo para jadrdev/gasolineras_can, con el permiso
-- «Actions: Read and write». Dos formas de configurarlo:
--   - Con la CLI de Supabase: supabase/configurar_post_diario.sh (guarda el
--     token y ejecuta este archivo).
--   - Desde el panel: Project Settings → Vault → Add new secret, con nombre
--     github_post_diario_token y el token como valor; después, pegar este
--     archivo en el SQL Editor y ejecutarlo.

create extension if not exists pg_cron;
create extension if not exists pg_net;

select cron.unschedule('post-diario')
where exists (select 1 from cron.job where jobname = 'post-diario');

select cron.schedule(
  'post-diario',
  '7 9,10 * * *',
  $$
  select net.http_post(
    url := 'https://api.github.com/repos/jadrdev/gasolineras_can/actions/workflows/post-diario.yml/dispatches',
    headers := jsonb_build_object(
      'Accept', 'application/vnd.github+json',
      'Authorization', 'Bearer ' || (
        select decrypted_secret from vault.decrypted_secrets
        where name = 'github_post_diario_token'
      ),
      'X-GitHub-Api-Version', '2022-11-28',
      'User-Agent', 'gasocan-supabase-cron'
    ),
    body := '{"ref": "main", "inputs": {"prueba": "false"}}'::jsonb,
    timeout_milliseconds := 30000
  );
  $$
);
