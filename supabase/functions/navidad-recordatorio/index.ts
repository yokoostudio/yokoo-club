// Recordatorio del código de Navidad, para quien todavía no lo usó.
//
// POR QUÉ ES UNA FUNCIÓN APARTE Y NO UNA CAMPAÑA NORMAL
// campaign-send manda EL MISMO texto a toda la lista. Acá cada persona tiene
// SU código, así que el mail se arma uno por uno.
//
// ANTES DE MANDAR, DESCARTA:
//   - a quien ya usó su código (lo pregunta a Tiendanube, no lo adivina);
//   - a quien se dio de baja de los mails;
//   - a quien ya recibió este recordatorio (columna reminded_at).
// Esos tres chequeos son los que permiten correrla de nuevo sin miedo: si se
// corta a la mitad, se vuelve a llamar y sigue donde quedó.
//
// Se protege con CAMPAIGN_SECRET (o CRON_SECRET) en el header
// x-yokoo-cron-secret, igual que campaign-send.
//
// MODOS
//   { "dryRun": true }              cuenta a quién le mandaría, sin mandar
//   { "testEmails": ["a@b.com"] }   manda UNA muestra con un código de ejemplo
//                                   a esas casillas, sin tocar la base
//   { }                             corrida real

import { sendNavidadRecordatorioEmail } from "../_shared/notify.ts";

const PORCENTAJE = 25;
const VENCE_TEXTO = "8 de diciembre";
const TIENDA = "https://www.yokoo.com.ar";

// Tope de seguridad. Los códigos de Navidad fueron 27; si alguna vez este
// número se queda corto, es señal de que hay que mirar qué pasó antes de
// mandar de golpe.
const MAX_POR_CORRIDA = 200;

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const campaignSecret = Deno.env.get("CAMPAIGN_SECRET");
  const cronSecret = Deno.env.get("CRON_SECRET");
  const given = req.headers.get("x-yokoo-cron-secret");
  const ok = (campaignSecret && given === campaignSecret) || (cronSecret && given === cronSecret);
  if (!ok) return json({ error: "No autorizado" }, 401);

  const body = await req.json().catch(() => ({}));
  const dryRun = body?.dryRun === true;
  const testEmails: string[] = Array.isArray(body?.testEmails) ? body.testEmails : [];

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const resendKey = Deno.env.get("RESEND_API_KEY")!;
  const svcHeaders = {
    "Content-Type": "application/json",
    apikey: serviceRoleKey,
    Authorization: `Bearer ${serviceRoleKey}`,
  };

  // Mismo secreto y mismo formato que campaign-send, o los links de baja
  // que mande esta función no los va a reconocer campaign-unsubscribe.
  const unsubSecret = Deno.env.get("UNSUB_SECRET") || Deno.env.get("CRON_SECRET")!;
  const unsubBase = `${supabaseUrl}/functions/v1/campaign-unsubscribe`;
  const unsubUrl = async (email: string) =>
    `${unsubBase}?e=${encodeURIComponent(email)}&t=${await firmar(email, unsubSecret)}`;

  // --- Modo prueba: una muestra, sin tocar la base --------------------------
  if (testEmails.length > 0) {
    let enviados = 0;
    for (const email of testEmails) {
      const fue = await sendNavidadRecordatorioEmail({
        apiKey: resendKey,
        toEmail: email,
        displayName: "prueba",
        code: "YOKOONAVIDAD-EJEMPLO",
        percent: PORCENTAJE,
        hasta: VENCE_TEXTO,
        tiendaUrl: TIENDA,
        unsubUrl: await unsubUrl(email),
      });
      if (fue) enviados++;
    }
    return json({ ok: true, modo: "prueba", enviados }, 200);
  }

  // --- A quién le toca ------------------------------------------------------
  const codRes = await fetch(
    `${supabaseUrl}/rest/v1/navidad_codigos?select=id,customer_id,email,code&reminded_at=is.null`,
    { headers: svcHeaders },
  );
  if (!codRes.ok) {
    console.error("No pude leer navidad_codigos:", codRes.status, await codRes.text());
    return json({ error: "No se pudo leer los códigos" }, 500);
  }
  const codigos = (await codRes.json()) as
    { id: string; customer_id: string; email: string; code: string }[];

  if (codigos.length === 0) return json({ ok: true, enviados: 0, motivo: "no queda nadie" }, 200);
  if (codigos.length > MAX_POR_CORRIDA) {
    return json({ error: `Hay ${codigos.length} pendientes, más que el tope de ${MAX_POR_CORRIDA}` }, 400);
  }

  // Quién se dio de baja o ya no está en la lista.
  const ids = codigos.map((c) => `"${c.customer_id}"`).join(",");
  const cliRes = await fetch(
    `${supabaseUrl}/rest/v1/customers?select=id,display_name,unsubscribed&id=in.(${ids})`,
    { headers: svcHeaders },
  );
  const clientes = cliRes.ok
    ? (await cliRes.json()) as { id: string; display_name: string | null; unsubscribed: boolean }[]
    : [];
  const porId = new Map(clientes.map((c) => [c.id, c]));

  // Quién ya usó su código. Se le pregunta a Tiendanube: es la única fuente
  // que sabe de verdad si el cupón se canjeó.
  const usados = await codigosUsados(supabaseUrl, svcHeaders);

  const destinatarios = codigos.filter((c) => {
    const cliente = porId.get(c.customer_id);
    if (!cliente || cliente.unsubscribed) return false;
    if (usados.has(c.code)) return false;
    return true;
  });

  const descartados = {
    ya_lo_usaron: codigos.filter((c) => usados.has(c.code)).length,
    dados_de_baja: codigos.filter((c) => porId.get(c.customer_id)?.unsubscribed).length,
  };

  if (dryRun) {
    return json({
      ok: true,
      modo: "simulacro",
      pendientes: codigos.length,
      les_mandaria_a: destinatarios.length,
      descartados,
      muestra: destinatarios.slice(0, 5).map((d) => enmascarar(d.email)),
    }, 200);
  }

  // --- Envío ----------------------------------------------------------------
  let enviados = 0;
  const fallados: string[] = [];

  for (const d of destinatarios) {
    const cliente = porId.get(d.customer_id);
    const fue = await sendNavidadRecordatorioEmail({
      apiKey: resendKey,
      toEmail: d.email,
      displayName: cliente?.display_name ?? null,
      code: d.code,
      percent: PORCENTAJE,
      hasta: VENCE_TEXTO,
      tiendaUrl: TIENDA,
      unsubUrl: await unsubUrl(d.email),
    });

    if (!fue) {
      // No se marca: en la próxima corrida se vuelve a intentar.
      fallados.push(enmascarar(d.email));
      continue;
    }

    await fetch(`${supabaseUrl}/rest/v1/navidad_codigos?id=eq.${d.id}`, {
      method: "PATCH",
      headers: { ...svcHeaders, Prefer: "return=minimal" },
      body: JSON.stringify({ reminded_at: new Date().toISOString() }),
    });
    enviados++;
  }

  console.log(`Recordatorio de Navidad: ${enviados} enviados, ${fallados.length} fallados`);
  return json({ ok: true, enviados, fallados: fallados.length, descartados }, 200);
});

// Códigos de Navidad que ya fueron canjeados, según Tiendanube.
// Si la consulta falla devuelve un conjunto vacío a propósito: es preferible
// mandarle un recordatorio de más a alguien que ya compró, antes que no
// mandarle nada a los 27 porque la API tuvo un mal momento.
async function codigosUsados(
  supabaseUrl: string,
  svcHeaders: Record<string, string>,
): Promise<Set<string>> {
  const usados = new Set<string>();
  try {
    const connRes = await fetch(
      `${supabaseUrl}/rest/v1/tiendanube_connection?select=store_id,access_token&limit=1`,
      { headers: svcHeaders },
    );
    const conn = connRes.ok ? (await connRes.json())?.[0] : null;
    if (!conn) return usados;

    for (let pagina = 1; pagina <= 20; pagina++) {
      const res = await fetch(
        `https://api.tiendanube.com/v1/${conn.store_id}/coupons?per_page=200&page=${pagina}`,
        {
          headers: {
            Authentication: `bearer ${conn.access_token}`,
            "User-Agent": "Yokoo Club",
          },
        },
      );
      // La paginación de Tiendanube no termina con una lista vacía: termina
      // con un 404.
      if (res.status === 404) break;
      if (!res.ok) {
        console.error("Tiendanube respondió", res.status, "leyendo cupones");
        break;
      }
      const tanda = (await res.json()) as { code: string; used: number | null }[];
      if (tanda.length === 0) break;
      for (const c of tanda) if (Number(c.used || 0) > 0) usados.add(c.code);
    }
  } catch (e) {
    console.error("No pude chequear qué códigos se usaron:", e);
  }
  return usados;
}

async function firmar(email: string, secret: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(email.toLowerCase()));
  return Array.from(new Uint8Array(sig))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("")
    .slice(0, 32);
}

function enmascarar(email: string): string {
  const [u, d] = email.split("@");
  if (!d) return "***";
  return `${u.slice(0, 2)}***@${d}`;
}

function json(body: unknown, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}
