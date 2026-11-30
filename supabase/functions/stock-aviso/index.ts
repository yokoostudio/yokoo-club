// Anota a alguien para avisarle cuando una prenda vuelva a tener stock.
//
// La llama el formulario que aparece en la ficha del producto cuando el talle
// elegido está agotado (ver tema/snipplets/yk-aviso-stock.tpl). Después,
// stock-vigilante revisa el stock cada tanto y manda los mails.
//
// Es un endpoint público: lo puede llamar cualquiera desde la web, sin
// credenciales. Por eso no devuelve NADA de la base (ni siquiera si ese mail
// ya estaba anotado) y tiene topes para que no se pueda usar de buzón.

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "content-type",
};

// Cuántas esperas puede tener una misma casilla a la vez. Quien de verdad
// está esperando prendas no pasa de unas pocas.
const MAX_POR_MAIL = 30;

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "POST") return json({ ok: false }, 405);

  const body = await req.json().catch(() => ({}));

  const productId = Number(body?.productId);
  if (!Number.isInteger(productId) || productId <= 0) {
    return json({ ok: false, error: "Falta el producto" }, 400);
  }

  const email = String(body?.email || "").trim().toLowerCase();
  // A propósito simple: no se trata de validar el RFC entero, sino de frenar
  // lo que claramente no es un mail. Si alguien escribe mal el suyo, el aviso
  // rebota y listo.
  if (!/^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/.test(email) || email.length > 200) {
    return json({ ok: false, error: "Ese mail no parece un mail" }, 400);
  }

  // El talle llega como el texto que eligió la persona ("M"). Vacío = el
  // producto no tiene talles.
  const talleCrudo = String(body?.talle || "").trim();
  const talle = talleCrudo.length > 0 ? talleCrudo.slice(0, 40) : null;

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const svcHeaders = {
    "Content-Type": "application/json",
    apikey: serviceRoleKey,
    Authorization: `Bearer ${serviceRoleKey}`,
  };

  // Tope por casilla, contando sólo lo que todavía espera.
  const cuentaRes = await fetch(
    `${supabaseUrl}/rest/v1/stock_avisos?select=id&email=eq.${encodeURIComponent(email)}&notified_at=is.null`,
    { headers: { ...svcHeaders, Prefer: "count=exact", Range: "0-0" } },
  );
  const rango = cuentaRes.headers.get("content-range") || "";
  const total = Number(rango.split("/")[1] || 0);
  if (total >= MAX_POR_MAIL) {
    // No se le dice que es por el tope: no hace falta y es información de más.
    return json({ ok: true, ya: true }, 200);
  }

  // El nombre se copia acá, no se busca después: así la vista de negocio de
  // la app de socios es una sola consulta a la base, y una prenda que mañana
  // se borre del catálogo sigue apareciendo con su nombre y no como un
  // número. Si Tiendanube no contesta, se guarda igual sin nombre: perder el
  // aviso de alguien sería mucho peor.
  const prod = await traerProducto(supabaseUrl, svcHeaders, productId);

  const res = await fetch(`${supabaseUrl}/rest/v1/stock_avisos`, {
    method: "POST",
    headers: { ...svcHeaders, Prefer: "return=minimal" },
    body: JSON.stringify({
      product_id: productId,
      talle,
      email,
      product_name: prod?.nombre ?? null,
      product_handle: prod?.handle ?? null,
    }),
  });

  // 409 = ya estaba anotado para ese producto y talle (lo frena el índice
  // único de los pendientes). Para quien mira la pantalla es lo mismo que
  // haberse anotado recién, así que se contesta igual.
  if (!res.ok && res.status !== 409) {
    console.error("No pude anotar el aviso:", res.status, await res.text());
    return json({ ok: false, error: "No se pudo anotar" }, 500);
  }

  return json({ ok: true, ya: res.status === 409 }, 200);
});

// Nombre y handle de un producto, para guardarlos junto al aviso.
// Devuelve null ante cualquier problema: es un dato lindo de tener, no un
// motivo para no anotar a nadie.
async function traerProducto(
  supabaseUrl: string,
  svcHeaders: Record<string, string>,
  productId: number,
): Promise<{ nombre: string | null; handle: string | null } | null> {
  try {
    const connRes = await fetch(
      `${supabaseUrl}/rest/v1/tiendanube_connection?select=store_id,access_token&limit=1`,
      { headers: svcHeaders },
    );
    const conn = connRes.ok ? (await connRes.json())?.[0] : null;
    if (!conn) return null;

    const token = Deno.env.get("TIENDANUBE_PRODUCTS_TOKEN") || conn.access_token;
    const res = await fetch(
      `https://api.tiendanube.com/v1/${conn.store_id}/products/${productId}?fields=id,name,handle`,
      { headers: { Authentication: `bearer ${token}`, "User-Agent": "Yokoo Club" } },
    );
    if (!res.ok) return null;

    const p = await res.json();
    const texto = (v: unknown): string | null => {
      if (!v) return null;
      if (typeof v === "string") return v;
      const o = v as Record<string, string>;
      return o.es || Object.values(o).find((x) => x) || null;
    };
    return { nombre: texto(p?.name), handle: texto(p?.handle) };
  } catch (e) {
    console.error("No pude traer el nombre del producto:", e);
    return null;
  }
}

function json(body: unknown, status: number) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json", ...CORS },
  });
}
