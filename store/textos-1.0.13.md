# Textos de la 1.0.13

La 1.0.13 (build 30) añade «Continuar con Google» en las pantallas de inicio de sesión y registro, en iOS y Android (Apple sigue solo en iOS).

- Google Cloud (proyecto gasolineras-can, cuenta jadrdevcm): pantalla de consentimiento en producción con `openid`, `email` y `profile`; clientes OAuth iOS, web (para Supabase) y Android con las huellas de depuración, de subida y de firma de Play.
- Supabase: proveedor Google activado con los ID web e iOS y «Skip nonce checks».
- Si el correo de Google coincide con una cuenta que ya existe, Supabase las une y se conservan los favoritos.
- La política de privacidad (`docs/privacy-policy.html`) ya menciona el inicio de sesión con Apple y con Google.

## Novedades de la versión

Apple no acepta emojis en las novedades.

- **es:** `Nuevo: inicia sesión con tu cuenta de Google en un toque y sincroniza tus favoritos.`
- **en:** `New: sign in with your Google account in one tap and sync your favourites.`
- **de:** `Neu: Melde dich mit einem Tipp mit deinem Google-Konto an und synchronisiere deine Favoriten.`

**Google Play**
```
<es-ES>
Nuevo: inicia sesión con tu cuenta de Google en un toque y sincroniza tus favoritos.
</es-ES>
<en-GB>
New: sign in with your Google account in one tap and sync your favourites.
</en-GB>
<de-DE>
Neu: Melde dich mit einem Tipp mit deinem Google-Konto an und synchronisiere deine Favoriten.
</de-DE>
```

Nombre, subtítulo, palabras clave y capturas: los mismos de la 1.0.10 (`store/textos-1.0.10.md`).

## Estado

- **App Store:** build 30 subida el 22/12 con `xcodebuild -exportArchive`. Versión 1.0.13 con la build 30, novedades en es/en-GB/de y nota para revisión («WHAT'S NEW IN 1.0.13: optional sign-in with Google…»). Privacidad de la app: añadido «Nombre» (funcionalidad, vinculado, sin seguimiento). **Enviada a revisión el 22/12**, publicación automática.
- **Google Play:** AAB 30 (1.0.13) en Producción al 100 %, notas en es-ES/en-GB/de-DE. Seguridad de los datos: añadidos «Nombre» (opcional, gestión de cuentas) y OAuth como método de creación de cuentas. **Enviada a revisión el 22/12.**
- **Sin probar:** eliminar una cuenta creada con Google y el login con Google en Android con la firma de Play.
