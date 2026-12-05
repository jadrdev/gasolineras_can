# Textos de la 1.0.11

La 1.0.11 (build 28) no trae nada nuevo a la vista. Corrige el aviso de Google Play «Tu aplicación podría fallar en dispositivos de 16 kB» (17/11/2026):

- `shared_preferences_android` traía AndroidX DataStore 1.2.1, cuya `libdatastore_shared_counter.so` estaba compilada con el NDK r20.
- `android/app/build.gradle.kts` fuerza DataStore 1.3.0, compilada con el NDK r27. En el AAB todas las `.so` quedan con NDK r27 o posterior y alineación de 16 kB o más.

En iOS no cambia nada, pero se sube la misma versión para que ambas tiendas vayan a la par.

## Novedades de la versión

Apple no acepta emojis en las novedades.

- **es:** `Mejoras de estabilidad y compatibilidad con los móviles Android más recientes.`
- **en:** `Stability improvements and support for the latest Android phones.`
- **de:** `Verbesserte Stabilität und Unterstützung für die neuesten Android-Smartphones.`

En el App Store, mejor la frase de la 1.0.9: `Mejoras de estabilidad y rendimiento.` / `Stability and performance improvements.` / `Verbesserungen bei Stabilität und Leistung.`

**Google Play**
```
<es-ES>
Mejoras de estabilidad y compatibilidad con los móviles Android más recientes.
</es-ES>
<en-GB>
Stability improvements and support for the latest Android phones.
</en-GB>
<de-DE>
Verbesserte Stabilität und Unterstützung für die neuesten Android-Smartphones.
</de-DE>
```

Nombre, subtítulo, palabras clave y capturas: los mismos de la 1.0.10 (`store/textos-1.0.10.md`).

## Estado

- **App Store:** build 28 subida el 4/12 con `xcodebuild -exportArchive` (destination upload). Versión 1.0.11 creada con la build 28, novedades en es/en-GB/de y la nota para revisión actualizada («WHAT'S NEW IN 1.0.11: no visible changes»). Enviada a revisión el 4/12, **publicada**.
- **Google Play:** AAB 1.0.11 (28) en un borrador de Producción con notas en es-ES/en-GB/de-DE. Enviada a revisión el 4/12, **publicada el 4/12** (lanzamiento completo al 100 %). Mantiene los 12.706 teléfonos compatibles de la 1.0.10.

El 5/12 el panel de Play Console aún muestra la notificación de 16 kB, pero es la del 17/11 (anterior a esta versión). Si en unos días aparece una nueva, revisarla.
