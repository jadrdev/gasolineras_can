import { assertEquals } from "jsr:@std/assert@1";
import { corregir } from "./correcciones.ts";

Deno.test("aplica las correcciones y manda la última", () => {
  const puntos = [
    { id: 208957, name: "Manocar", address: "Avenida Los Majuelos", max_kw: 7.4 },
    { id: 1, name: "Ikea", address: null, max_kw: 22 },
  ];
  const r = corregir(puntos, [
    { punto_id: "ocm:208957", nombre: "Sobradillo", direccion: "Esquina Majuelos" },
    { punto_id: "ocm:208957", nombre: " Carretera del Sobradillo ", direccion: "" },
    { punto_id: "ocm:99", nombre: "Otro", direccion: null },
  ]);
  assertEquals(r[0], { id: 208957, name: "Carretera del Sobradillo", address: "Esquina Majuelos", max_kw: 7.4 });
  assertEquals(r[1], puntos[1]);
});
