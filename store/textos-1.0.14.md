# Textos de la 1.0.14

La 1.0.14 (build 31) ordena los puntos de carga por cercanía y deja que los usuarios propongan correcciones de nombre y dirección.

- Los puntos de carga empiezan por distancia (antes, por precio) y los averiados salen en su sitio, con su aviso.
- «Corregir nombre o dirección» en la ficha de los puntos de Open Charge Map; en los de Red Eléctrica no, porque sus condiciones no dejan alterar los datos.
- Las propuestas se revisan en Supabase, tabla `charging_corrections`: «estado» a `aprobada` o `rechazada`. Salen en la app en unos 15 minutos.
- El servidor ya está desplegado (26/12): `supabase/correcciones_recarga.sql` y la función `charging-stations`.

## Novedades de la versión

Apple no acepta emojis en las novedades.

**Google Play**
```
<es-ES>
Los puntos de carga más cercanos salen ahora primero. Y si ves un nombre o una dirección mal, puedes proponer la corrección desde su ficha.
</es-ES>
<en-GB>
The nearest charging points now come first. And if you spot a wrong name or address, you can suggest a correction from its page.
</en-GB>
<de-DE>
Die nächstgelegenen Ladepunkte stehen jetzt zuerst. Und wenn ein Name oder eine Adresse nicht stimmt, kannst du auf der Detailseite eine Korrektur vorschlagen.
</de-DE>
```

App Store: los mismos textos en es, en-GB y de.

## Estado

- Sin subir ni enviar a revisión.
- **Sin probar:** enviar una propuesta desde un móvil.
- **Por revisar antes de enviar:** si hay que declarar las propuestas (texto libre, sin cuenta) en la privacidad de las dos tiendas y en `docs/privacy-policy.html`.
