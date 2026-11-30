// Devuelve los precios de hoy de un puñado de productos, para que el carrusel
// "BUY THE OUTFIT" de la home deje de tenerlos escritos a mano.
//
// El problema que resuelve (26/11/2026): los precios del carrusel vivían
// copiados dentro de snipplets/home/home-buy-the-outfit.tpl. Cada vez que se
// tocaba un precio en el panel de Tiendanube, el carrusel seguía mostrando el
// viejo hasta que alguien se acordaba de editar el tema. En el Black Friday
// quedaron todos desactualizados de golpe.
//
// Cómo se usa: el tema pide
//     GET /functions/v1/outfit-precios?ids=369174314,369172843
// y recibe, por cada id, el precio final, el precio tachado (si está en
// oferta) y el porcentaje de descuento. El tema sigue trayendo los precios
// escritos a mano como respaldo: si esta función falla o tarda, la página
// muestra esos y no se rompe nada.
//
// Es información pública (los mismos precios que ve cualquiera en la tienda),
// así que no pide secreto y responde a cualquier origen.
//
// DE DÓNDE SALE EL PERMISO PARA LEER PRECIOS (30/11/2026)
// La app grande del Club ("Clientes Yokoo", la del Portal de Partners) no
// tiene el permiso read_products, y no se le pudo agregar porque la cuenta de
// Partners que la creó quedó inaccesible. La salida fue crear desde el panel
// de la tienda una "aplicación a medida" de SÓLO LECTURA DE PRODUCTOS, cuyo
// token vive en el secret TIENDANUBE_PRODUCTS_TOKEN.
//
// Es mejor así de todos modos: este token no puede tocar pedidos ni cupones
// (probado: la API le contesta 403), mientras que ampliarle el alcance a la
// app grande habría agrandado lo que se pierde si ese token se filtra.
//
// Si el secret no está, se cae al token de la app grande, que es lo que había
// antes. En ese caso la API contesta 403 y acá se devuelve ok:false, que para
// el tema significa "quedate con los precios escritos a mano".

// Tope de productos por pedido. El carrusel tiene 11; 40 deja aire de sobra
// sin que nadie pueda usar esto para barrer el catálogo entero.
const MAX_IDS = 40;

// Cuánto puede quedar cacheada la respuesta. Cinco minutos es suficiente para
// que un cambio de precio en el panel se vea casi en el momento, y evita
// pegarle a la API de Tiendanube en cada visita a la home.
const CACHE_SEGUNDOS = 300;

const CORS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "GET, OPTIONS",
  "Access-Control-Allow-Headers": "content-type",
};

type Variante = { price: string | null; promotional_price: string | null };
type Producto = { id: number; variants: Variante[] };

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: CORS });
  if (req.method !== "GET") return json({ ok: false, error: "Method not allowed" }, 405);

  const url = new URL(req.url);
  const ids = (url.searchParams.get("ids") || "")
    .split(",")
    .map((s) => s.trim())
    .filter((s) => /^\d+$/.test(s))
    .slice(0, MAX_IDS);

  if (ids.length === 0) return json({ ok: false, error: "Faltan los ids" }, 400);

  const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
  const svcHeaders = {
    apikey: serviceRoleKey,
    Authorization: `Bearer ${serviceRoleKey}`,
  };

  const connRes = await fetch(
    `${supabaseUrl}/rest/v1/tiendanube_connection?select=store_id,access_token&limit=1`,
    { headers: svcHeaders },
  );
  const conn = connRes.ok ? (await connRes.json())?.[0] : null;
  if (!conn) return json({ ok: false, error: "Sin conexión con Tiendanube" }, 200);

  // El número de tienda sale igual de la conexión de siempre; lo único que
  // cambia es con qué token se pregunta (ver el comentario de arriba).
  const token = Deno.env.get("TIENDANUBE_PRODUCTS_TOKEN") || conn.access_token;

  // Un solo pedido para todos los productos, no uno por producto.
  const tnRes = await fetch(
    `https://api.tiendanube.com/v1/${conn.store_id}/products` +
      `?ids=${ids.join(",")}&fields=id,variants&per_page=${MAX_IDS}`,
    {
      headers: {
        Authentication: `bearer ${token}`,
        // Tiendanube exige un User-Agent. Genérico a propósito: no van datos
        // personales de nadie en un pedido a un servicio de afuera.
        "User-Agent": "Yokoo Club",
      },
    },
  );

  if (!tnRes.ok) {
    const detalle = await tnRes.text();
    console.error("Tiendanube respondió", tnRes.status, detalle);
    // El caso esperable es 403 por falta del permiso read_products.
    return json(
      {
        ok: false,
        error: tnRes.status === 403
          ? "La app de Tiendanube todavía no tiene permiso de lectura de productos"
          : `Tiendanube respondió ${tnRes.status}`,
      },
      200,
    );
  }

  const productos = (await tnRes.json()) as Producto[];
  const salida: Record<string, { precio: number; antes: number | null; descuento: number }> = {};

  for (const p of productos) {
    const variantes = (p.variants || [])
      .map((v) => {
        const lista = Number(v.price);
        const promo = v.promotional_price == null ? null : Number(v.promotional_price);
        const final = promo && promo > 0 ? promo : lista;
        return { lista, promo, final };
      })
      // Un talle sin precio no sirve para nada acá.
      .filter((v) => Number.isFinite(v.final) && v.final > 0);

    if (variantes.length === 0) continue;

    // Si los talles tienen precios distintos se muestra el más barato, que es
    // lo mismo que hace la ficha del producto.
    variantes.sort((a, b) => a.final - b.final);
    const elegida = variantes[0];

    const enOferta = elegida.promo != null && elegida.promo > 0 &&
      Number.isFinite(elegida.lista) && elegida.lista > elegida.promo;

    salida[String(p.id)] = {
      precio: elegida.final,
      antes: enOferta ? elegida.lista : null,
      descuento: enOferta ? Math.round((1 - elegida.promo! / elegida.lista) * 100) : 0,
    };
  }

  return json({ ok: true, productos: salida }, 200, {
    "Cache-Control": `public, max-age=${CACHE_SEGUNDOS}`,
  });
});

function json(body: unknown, status: number, extra: Record<string, string> = {}) {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json", ...CORS, ...extra },
  });
}
