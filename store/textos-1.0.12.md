# Textos de la 1.0.12

La 1.0.12 (build 29) se adapta a la política «Minimum Scope Location» de Google Play, que desde el 27/01/2027 exige justificar `ACCESS_FINE_LOCATION` (aviso por correo del 8/12/2026):

- Android ya no pide ubicación precisa, solo `ACCESS_COARSE_LOCATION`, y la posición se pide con precisión baja. Para listar gasolineras en un radio de 16 km basta.
- La distancia se muestra como aproximada en las tres lenguas: «3,2 km aprox. en línea recta», «About 3,2 km in a straight line», «Ca. 3,2 km Luftlinie».
- iOS mantiene la precisión alta; solo cambia el texto de la distancia.

Pendiente de probar en un Android real: que el permiso salga como «Aproximada» y que la lista y el orden por distancia funcionen.

## Novedades de la versión

Apple no acepta emojis en las novedades.

- **es:** `En Android, GasoCan solo usa tu ubicación aproximada: basta para encontrar las gasolineras cercanas y protege mejor tu privacidad.`
- **en:** `On Android, GasoCan now only uses your approximate location: it is enough to find nearby stations and better protects your privacy.`
- **de:** `Unter Android nutzt GasoCan jetzt nur noch deinen ungefähren Standort: Das reicht, um Tankstellen in der Nähe zu finden, und schützt deine Privatsphäre besser.`

En el App Store, la frase genérica: `Mejoras de estabilidad y rendimiento.` / `Stability and performance improvements.` / `Verbesserungen bei Stabilität und Leistung.`

**Google Play**
```
<es-ES>
En Android, GasoCan solo usa tu ubicación aproximada: basta para encontrar las gasolineras cercanas y protege mejor tu privacidad.
</es-ES>
<en-GB>
On Android, GasoCan now only uses your approximate location: it is enough to find nearby stations and better protects your privacy.
</en-GB>
<de-DE>
Unter Android nutzt GasoCan jetzt nur noch deinen ungefähren Standort: Das reicht, um Tankstellen in der Nähe zu finden, und schützt deine Privatsphäre besser.
</de-DE>
```

Nombre, subtítulo, palabras clave y capturas: los mismos de la 1.0.10 (`store/textos-1.0.10.md`).

En Play Console, después de publicarla, revisar en Contenido de la aplicación → Permisos de ubicación que no quede pendiente ninguna declaración de `ACCESS_FINE_LOCATION`.

## Estado

- **App Store:** build 29 subida el 9/12 con `xcodebuild -exportArchive`. Versión 1.0.12 con la build 29, novedades en es/en-GB/de y nota para revisión («WHAT'S NEW IN 1.0.12: the distance now says it is approximate…»). **Enviada a revisión el 9/12.**
- **Google Play:** AAB 1.0.12 (29) en Producción con notas en es-ES/en-GB/de-DE, sin perder dispositivos (12.692 teléfonos). **Enviada a revisión el 9/12** (lanzamiento completo).
