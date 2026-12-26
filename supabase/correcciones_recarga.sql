-- Correcciones de puntos de recarga que proponen los usuarios desde la app.
--
-- La app llama a proponer_correccion (sin sesión y sin guardar quién la manda).
-- Quedan pendientes: nada cambia hasta que se aprueban a mano. Para revisarlas:
-- Dashboard > Table Editor > charging_corrections; se cambia «estado» a
-- 'aprobada' o 'rechazada' (antes se puede retocar el nombre o la dirección).
-- charging-stations aplica las aprobadas en su siguiente pasada (15 min).
--
-- Solo para puntos de Open Charge Map: las condiciones de Red Eléctrica no
-- dejan alterar sus datos. Se puede ejecutar más de una vez.

create table if not exists public.charging_corrections (
  id         bigint generated always as identity primary key,
  punto_id   text not null,               -- id de charging_stations: «ocm:<id>»
  nombre     text check (char_length(nombre) <= 120),
  direccion  text check (char_length(direccion) <= 200),
  comentario text check (char_length(comentario) <= 500),
  estado     text not null default 'pendiente'
             check (estado in ('pendiente', 'aprobada', 'rechazada')),
  creada     timestamptz not null default now()
);

create index if not exists charging_corrections_estado_idx
  on public.charging_corrections (estado, creada);

-- Sin políticas: desde la app no se puede leer ni escribir directamente.
alter table public.charging_corrections enable row level security;
revoke all on public.charging_corrections from anon, authenticated;
grant select on public.charging_corrections to service_role;

create or replace function public.proponer_correccion(
  p_punto text,
  p_nombre text default null,
  p_direccion text default null,
  p_comentario text default null
)
returns void
language plpgsql
security definer
set search_path = ''
as $$
declare
  v_nombre text := nullif(btrim(p_nombre), '');
  v_direccion text := nullif(btrim(p_direccion), '');
  v_comentario text := nullif(btrim(p_comentario), '');
begin
  if v_nombre is null and v_direccion is null and v_comentario is null then
    raise exception 'correccion_vacia';
  end if;
  if not exists (
    select 1 from public.charging_stations
    where id = p_punto and source = 'ocm'
  ) then
    raise exception 'punto_no_valido';
  end if;
  -- Freno al abuso: por punto y en total al día.
  if (select count(*) from public.charging_corrections
      where punto_id = p_punto and estado = 'pendiente') >= 10
    or (select count(*) from public.charging_corrections
        where creada > now() - interval '1 day') >= 300 then
    raise exception 'demasiadas_correcciones';
  end if;
  insert into public.charging_corrections (punto_id, nombre, direccion, comentario)
  values (p_punto, v_nombre, v_direccion, v_comentario);
end;
$$;

revoke all on function public.proponer_correccion(text, text, text, text) from public;
grant execute on function public.proponer_correccion(text, text, text, text)
  to anon, authenticated;

-- Primera corrección: salía como «Manocar», la tienda de al lado.
insert into public.charging_corrections (punto_id, nombre, direccion, estado)
select 'ocm:208957', 'Carretera del Sobradillo',
       'Carretera del Sobradillo, esquina avenida Los Majuelos', 'aprobada'
where not exists (
  select 1 from public.charging_corrections where punto_id = 'ocm:208957'
);
