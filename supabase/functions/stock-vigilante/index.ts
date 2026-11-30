// Revisa si volvió el stock de las prendas que alguien está esperando y le
// manda el aviso. La llama el cron de la base (ver supabase/sql/parte-23).
//
// CÓMO DECIDE QUE "VOLVIÓ"
// Le pregunta a Tiendanube el producto entero y busca la variante cuyo talle
// coincide con el que la persona eligió. Si esa variante tiene stock mayor a
// cero, avisa. Para los productos sin talles (una gorra, una bufanda) alcanza
// con que CUALQUIER variante tenga stock.
//
// Además chequea que el producto siga publicado: si está despublicado, el link
// del mail llevaría a una página que no existe.
//
// Se protege con CAMPAIGN_SECRET (o CRON_SECRET) en x-yokoo-cron-secret.
//
// MODOS
//   { "dryRun": true }   dice a quién le avisaría, sin mandar nada

import { sendStockVueltoEmail } from "../_shared/notify.ts";

// Tope de mails por corrida. La cuota de Resend es 100 por día y se comparte
// con el login, las estrellas y las campañas, así que este número es a
// propósito conservador. Lo que no entra, entra en la corrida siguiente.
const MAX_MAILS_POR_CORRIDA = 40;

Deno.serve(async (req: Request) => {
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const campaignSecret = Deno.env.get("CAMPAIGN_SECRET");
  const cronSecret = Deno.env.get("CRON_SECRET");
  const given = req.headers.get("x-yokoo-cron-secret");
  const ok = (campaignSecret && given === campaignSecret) || (cronSecret && given === cronSecret);
  if (!ok) return json({ error: "No autorizado" }, 401);

  const body = await req.json().catch(() => ({}));
  const dryRun = body?.dryRun === true;

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const resendKey = Deno.env.get("RESEND_API_KEY")!;
  const svcHeaders = {
    "Content-Type": "application/json",
    apikey: serviceRoleKey,
    Authorization: `Bearer ${serviceRoleKey}`,
  };

  const pendRes = await fetch(
    `${supabaseUrl}/rest/v1/stock_avisos?select=id,product_id,talle,email,notified_count&notified_at=is.null&order=created_at`,
    { headers: svcHeaders },
  );
  if (!pendRes.ok) {
    console.error("No pude leer stock_avisos:", pendRes.status, await pendRes.text());
    return json({ error: "No se pudo leer los avisos" }, 500);
  }
  const pendientes = (await pendRes.json()) as {
    id: string; product_id: number; talle: string | null; email: string; notified_count: number;
  }[];

  if (pendientes.length === 0) return json({ ok: true, avisados: 0, esperando: 0 }, 200);

  // Un pedido a Tiendanube por tanda de productos, no uno por persona.
  const idsProductos = [...new Set(pendientes.map((p) => p.product_id))];
  const productos = await traerProductos(supabaseUrl, svcHeaders, idsProductos);
  if (productos === null) {
    return json({ error: "No se pudo leer el catálogo de Tiendanube" }, 502);
  }

  const listos = pendientes.filter((p) => hayStock(productos.get(p.product_id), p.talle));

  if (dryRun) {
    return json({
      ok: true,
      modo: "simulacro",
      esperando: pendientes.length,
      les_avisaria_a: listos.length,
      muestra: listos.slice(0, 5).map((l) => ({
        producto: nombreDe(productos.get(l.product_id)),
        talle: l.talle,
        mail: enmascarar(l.email),
      })),
    }, 200);
  }

  let avisados = 0;
  const fallados: string[] = [];

  for (const l of listos.slice(0, MAX_MAILS_POR_CORRIDA)) {
    const prod = productos.get(l.product_id)!;
    const fue = await sendStockVueltoEmail({
      apiKey: resendKey,
      toEmail: l.email,
      producto: nombreDe(prod),
      talle: l.talle,
      url: urlDe(prod),
      imagen: imagenDe(prod),
    });

    if (!fue) {
      // No se marca: la próxima corrida lo vuelve a intentar.
      fallados.push(enmascarar(l.email));
      continue;
    }

    await fetch(`${supabaseUrl}/rest/v1/stock_avisos?id=eq.${l.id}`, {
      method: "PATCH",
      headers: { ...svcHeaders, Prefer: "return=minimal" },
      body: JSON.stringify({
        notified_at: new Date().toISOString(),
        notified_count: (l.notified_count || 0) + 1,
      }),
    });
    avisados++;
  }

  console.log(`Avisos de stock: ${avisados} enviados, ${fallados.length} fallados, ${pendientes.length - listos.length} siguen esperando`);
  return json({
    ok: true,
    avisados,
    fallados: fallados.length,
    siguen_esperando: pendientes.length - listos.length,
  }, 200);
});

type Variante = { stock: number | null; values?: { es?: string }[] };
type Producto = {
  id: number;
  name: Record<string, string> | string;
  handle: Record<string, string> | string;
  published: boolean;
  variants: Variante[];
  images?: { src: string }[];
};

// Trae sólo los productos que alguien está esperando, de a tandas.
// Usa el token de sólo lectura de productos si está (ver outfit-precios);
// si no, el de la app grande.
async function traerProductos(
  supabaseUrl: string,
  svcHeaders: Record<string, string>,
  ids: number[],
): Promise<Map<number, Producto> | null> {
  const connRes = await fetch(
    `${supabaseUrl}/rest/v1/tiendanube_connection?select=store_id,access_token&limit=1`,
    { headers: svcHeaders },
  );
  const conn = connRes.ok ? (await connRes.json())?.[0] : null;
  if (!conn) return null;

  const token = Deno.env.get("TIENDANUBE_PRODUCTS_TOKEN") || conn.access_token;
  const mapa = new Map<number, Producto>();

  for (let i = 0; i < ids.length; i += 40) {
    const tanda = ids.slice(i, i + 40);
    const res = await fetch(
      `https://api.tiendanube.com/v1/${conn.store_id}/products` +
        `?ids=${tanda.join(",")}&per_page=40`,
      {
        headers: {
          Authentication: `bearer ${token}`,
          "User-Agent": "Yokoo Club",
        },
      },
    );
    if (!res.ok) {
      console.error("Tiendanube respondió", res.status, await res.text());
      return null;
    }
    for (const p of (await res.json()) as Producto[]) mapa.set(p.id, p);
  }
  return mapa;
}

// ¿Volvió el talle que esta persona esperaba?
function hayStock(prod: Producto | undefined, talle: string | null): boolean {
  if (!prod || !prod.published) return false;

  // Stock null en Tiendanube significa "sin control de stock", o sea que
  // siempre se puede comprar.
  const disponible = (v: Variante) => v.stock === null || Number(v.stock) > 0;

  if (!talle) return (prod.variants || []).some(disponible);

  const buscado = talle.trim().toLowerCase();
  return (prod.variants || []).some((v) =>
    disponible(v) &&
    (v.values || []).some((val) => String(val?.es || "").trim().toLowerCase() === buscado)
  );
}

function texto(v: Record<string, string> | string | undefined): string {
  if (!v) return "";
  if (typeof v === "string") return v;
  return v.es || Object.values(v).find((x) => x) || "";
}

function nombreDe(p: Producto | undefined): string {
  return texto(p?.name) || "la prenda";
}

function urlDe(p: Producto | undefined): string {
  const h = texto(p?.handle);
  return h ? `https://www.yokoo.com.ar/productos/${h}/` : "https://www.yokoo.com.ar";
}

function imagenDe(p: Producto | undefined): string | null {
  const src = p?.images?.[0]?.src;
  return src ? (src.startsWith("//") ? "https:" + src : src) : null;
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
