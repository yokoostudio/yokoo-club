-- Parte 23: el cron que avisa cuando vuelve el stock (30/11/2026)
--
-- Corre una vez por hora, de 10 a 20 de Argentina (13 a 23 UTC). Si no hay
-- nadie esperando, la función devuelve enseguida sin pedirle nada a
-- Tiendanube, así que las corridas vacías no cuestan nada.
--
-- Por qué sólo de día y no las 24 horas: el stock lo cargan ellos a mano, así
-- que de madrugada no cambia nada, y un mail a las 4 de la mañana molesta.
--
-- Para anotar a alguien NO se toca este cron: lo hace sola la función
-- stock-aviso cuando alguien deja su mail en la ficha del producto.
--
-- ⚠️ NUNCA escribir el valor real del secreto en este archivo: el repo es
-- PÚBLICO. Ya pasó una vez (17/9/2026), GitGuardian lo detectó y hubo que
-- rotarlo. Al correr esto, reemplazar el placeholder a mano en una copia
-- temporal FUERA del repo y ejecutar esa copia.

-- Borra el job anterior si existe (no falla si no existe).
select cron.unschedule(jobid) from cron.job where jobname = 'yokoo-stock-vigilante';

select cron.schedule(
  'yokoo-stock-vigilante',
  '0 13-23 * * *',
  $$
  select net.http_post(
    url := 'https://givnsohzgsugvrfuftcm.supabase.co/functions/v1/stock-vigilante',
    headers := '{"Content-Type":"application/json","x-yokoo-cron-secret":"REEMPLAZAR_POR_EL_CAMPAIGN_SECRET"}'::jsonb,
    body := '{}'::jsonb
  );
  $$
);
