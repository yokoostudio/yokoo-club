-- Parte 22: "avisame cuando vuelva" (30/11/2026)
--
-- Hoy, cuando una prenda se queda sin stock, la persona entra, elige el talle,
-- ve "Sin stock" y se va. No queda ni rastro de que la quería. Con esto deja
-- su mail y se le avisa sola cuando vuelve.
--
-- Se guarda POR TALLE, no por producto: a quien quiere el M no le sirve que
-- entre el XL. El talle se guarda como el texto que eligió ("M", "L"), que es
-- lo que se puede comparar después contra lo que devuelve Tiendanube.
--
-- El mail de la persona es dato personal: esta tabla NO es legible por nadie
-- desde el browser (sin políticas de lectura), sólo la tocan las funciones con
-- la service role key. Y se borra junto con el resto cuando alguien pide que
-- se borren sus datos (ver tn-webhook-customers-redact).

create table if not exists public.stock_avisos (
  id uuid primary key default gen_random_uuid(),
  product_id bigint not null,
  -- El talle tal como lo eligió la persona. Null = el producto no tiene
  -- talles (una gorra, una bufanda): alcanza con que vuelva el producto.
  talle text,
  email text not null,
  created_at timestamptz not null default now(),
  notified_at timestamptz,
  -- Para no avisar dos veces por lo mismo si el stock sube, baja y vuelve a
  -- subir en la misma semana.
  notified_count int not null default 0
);

-- Una persona, un producto, un talle: una sola espera a la vez. El índice es
-- PARCIAL (sólo las que todavía esperan) a propósito: si ya se le avisó y
-- meses después se vuelve a anotar por lo mismo, tiene que poder.
create unique index if not exists stock_avisos_pendiente_unico
  on public.stock_avisos (product_id, coalesce(talle, ''), lower(email))
  where notified_at is null;

-- Por el que vigila: busca pendientes agrupados por producto.
create index if not exists stock_avisos_pendientes_idx
  on public.stock_avisos (product_id)
  where notified_at is null;

alter table public.stock_avisos enable row level security;

-- Sin políticas: nadie llega a esta tabla con la anon key. Las funciones
-- entran con la service role key, que saltea RLS.

drop policy if exists "staff read stock_avisos" on public.stock_avisos;
create policy "staff read stock_avisos"
  on public.stock_avisos for select
  using (public.is_staff());

-- Agregado el 30/11/2026, para la vista de negocio de la app de socios.
--
-- El nombre y el handle se guardan EN LA FILA, copiados de Tiendanube en el
-- momento en que la persona se anota. Podría buscarse después por product_id,
-- pero entonces la lista dependería de la API de Tiendanube para mostrarse, y
-- una prenda borrada del catálogo aparecería como un número sin nombre.
-- Guardarlo acá hace que la vista sea una sola consulta y que el dato siga
-- teniendo sentido más adelante.
alter table public.stock_avisos
  add column if not exists product_name text,
  add column if not exists product_handle text;
