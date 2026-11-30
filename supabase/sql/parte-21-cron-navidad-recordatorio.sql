-- Parte 21: recordatorio del código de Navidad (30/11/2026)
--
-- Los 27 códigos de 25% salieron el 12/11 y al 30/11 no los había usado
-- NADIE. No es raro: cayeron con el Black Friday encima, donde había hasta
-- 40% en toda la web, así que un 25% no servía para nada. Terminado el Black
-- Friday el código vuelve a ser el mejor precio, y vence el 8/12.
--
-- Se dispara UNA vez, el 2/12 a las 11:00 de Argentina (14:00 UTC). La fecha
-- la eligió Juan: ya cobró la gente y ya se siente diciembre.
--
-- La función descarta sola a quien ya usó el código, a quien se dio de baja y
-- a quien ya recibió el recordatorio (columna reminded_at), así que se la
-- puede volver a llamar a mano sin miedo a duplicar.
--
-- OJO: la expresión de cron no tiene año, así que este job vuelve a dispararse
-- el 2/12 del año que viene. No hace daño (no va a quedar nadie sin avisar y
-- la función devuelve 0), pero conviene borrarlo cuando pase diciembre:
--   select cron.unschedule(jobid) from cron.job
--    where jobname = 'yokoo-navidad-recordatorio';
--
-- ⚠️ NUNCA escribir el valor real del secreto en este archivo: el repo es
-- PÚBLICO. Ya pasó una vez (17/9/2026), GitGuardian lo detectó y hubo que
-- rotarlo. Al correr esto, reemplazar el placeholder a mano en una copia
-- temporal FUERA del repo y ejecutar esa copia.

alter table public.navidad_codigos
  add column if not exists reminded_at timestamptz;

comment on column public.navidad_codigos.reminded_at is
  'Cuando se le mando el recordatorio (navidad-recordatorio). Null = todavia no.';

-- Borra el job anterior si existe (no falla si no existe).
select cron.unschedule(jobid) from cron.job where jobname = 'yokoo-navidad-recordatorio';

select cron.schedule(
  'yokoo-navidad-recordatorio',
  '0 14 2 12 *',
  $$
  select net.http_post(
    url := 'https://givnsohzgsugvrfuftcm.supabase.co/functions/v1/navidad-recordatorio',
    headers := '{"Content-Type":"application/json","x-yokoo-cron-secret":"REEMPLAZAR_POR_EL_CAMPAIGN_SECRET"}'::jsonb,
    body := '{}'::jsonb
  );
  $$
);
