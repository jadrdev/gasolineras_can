// Correcciones aprobadas de puntos de Open Charge Map
// (supabase/correcciones_recarga.sql). Aparte de index.ts para probarla.

export type Correccion = {
  punto_id: string;
  nombre: string | null;
  direccion: string | null;
};

/** Pone el nombre y la dirección corregidos. Las correcciones van de la más
 *  antigua a la más nueva: si hay varias de un punto, manda la última. */
export function corregir<T extends { id: number; name: unknown; address: unknown }>(
  puntos: T[],
  correcciones: Correccion[],
): T[] {
  const porPunto = new Map<string, { name?: string; address?: string }>();
  for (const c of correcciones) {
    porPunto.set(c.punto_id, {
      ...porPunto.get(c.punto_id),
      ...(c.nombre?.trim() ? { name: c.nombre.trim() } : {}),
      ...(c.direccion?.trim() ? { address: c.direccion.trim() } : {}),
    });
  }
  return puntos.map((p) => ({ ...p, ...porPunto.get(`ocm:${p.id}`) }));
}
