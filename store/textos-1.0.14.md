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

- **App Store:** build 31 subida el 26/12 con `xcodebuild -exportArchive`. Versión 1.0.14 con la build 31, novedades en es/en-GB/de y nota para revisión actualizada. **Enviada a revisión el 26/12**, publicación automática.
- **Google Play:** AAB 31 (1.0.14) guardado en Producción, notas en es-ES/en-GB/de-DE. **Enviada a revisión el 26/12**, lanzamiento completo.
- **Privacidad:** no hay que cambiar nada en las tiendas; «Otro contenido del usuario» ya estaba declarado en las dos. En `docs/privacy-policy.html` se añaden las correcciones de puntos de recarga.
- **Sin probar:** enviar una propuesta de verdad desde un móvil.
