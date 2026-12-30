# Textos de la 1.0.15

La 1.0.15 (build 32) hace más fácil ver de un vistazo cuál es la gasolinera más barata y a qué distancia está.

- «Precio más bajo» en la lista y marcador ámbar con estrella en el mapa. Solo entre las que se ven y con precio de 14 días o menos; si hay empate, todas.
- Distancia grande a la derecha del precio, en gasolineras y puntos de carga.
- Aviso de precio antiguo (48 horas o más) justo encima del precio.
- Cabecera con una fila menos: «Mapa» junto al buscador.
- La ficha compara precios cercanos en el propio móvil y ya no envía la ubicación a Precioil.

## Novedades de la versión

Apple no acepta emojis en las novedades.

**Google Play**
```
<es-ES>
La gasolinera más barata ahora destaca en la lista y en el mapa, y la distancia se ve mejor junto al precio. Si un precio es antiguo, te avisamos antes. Y la comparación con gasolineras cercanas se calcula en tu móvil, sin enviar tu ubicación.
</es-ES>
<en-GB>
The cheapest petrol station now stands out in the list and on the map, and the distance is easier to see next to the price. Out-of-date prices are flagged more clearly. And nearby price comparisons are now worked out on your phone, without sending your location.
</en-GB>
<de-DE>
Die günstigste Tankstelle fällt jetzt in der Liste und auf der Karte sofort auf, und die Entfernung steht gut sichtbar neben dem Preis. Veraltete Preise erkennst du schneller. Der Preisvergleich in der Nähe wird jetzt auf deinem Handy berechnet, ohne deinen Standort zu senden.
</de-DE>
```

App Store: los mismos textos en es, en-GB y de.

## Estado

- **Probada** el 29/12 en iPhone 12 Pro y Xiaomi 12T (letra al 117 %).
- **App Store:** build 32 subida el 29/12 con `xcodebuild -exportArchive`; novedades en es/en-GB/de y nota para revisión puestas. **Enviada a revisión el 29/12**, publicación automática.
- **Google Play:** AAB 32 (1.0.15) en Producción, con notas en es-ES/en-GB/de-DE. **Enviada a revisión el 29/12**, lanzamiento completo.
- **Al publicarse:** actualizar la frase sobre Precioil en `docs/privacy-policy.html`.
- **Capturas:** nuevas en `store/marketing` (es/en/de, 30/12), sin subir a las tiendas. Google Play: al publicarse la 1.0.15. App Store: con la próxima versión.
