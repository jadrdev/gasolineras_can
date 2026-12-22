import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:sign_in_with_apple/sign_in_with_apple.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:equatable/equatable.dart';
import '../../core/config.dart';
import '../../core/notifications/push_service.dart';
import '../../l10n/l10n.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final SupabaseClient _supabase = Supabase.instance.client;

  StreamSubscription<dynamic>? _authSubscription;

  AuthBloc() : super(AuthInitial()) {
    // Handlers
    on<AuthLoggedIn>((event, emit) => emit(Authenticated()));
    on<AuthLoggedOut>((event, emit) => emit(Unauthenticated()));
    on<AuthLoadingEvent>((event, emit) => emit(AuthLoading()));
    on<RegistrationSuccessEvent>((event, emit) => emit(RegistrationSuccess()));
    on<AuthErrorEvent>((event, emit) => emit(AuthError(event.message)));

    // Escuchar cambios de sesión
    _authSubscription = _supabase.auth.onAuthStateChange.listen((data) {
      final AuthChangeEvent eventType = data.event;
      final session = data.session;

      if (session != null && eventType == AuthChangeEvent.signedIn) {
        add(AuthLoggedIn());
      } else if (eventType == AuthChangeEvent.signedOut) {
        add(AuthLoggedOut());
      }
    });

    // Estado inicial según si hay sesión
    final hasSession = _supabase.auth.currentSession != null;
    if (hasSession) {
      add(AuthLoggedIn());
    } else {
      add(AuthLoggedOut());
    }
  }

  // LOGIN
  Future<void> login({required String email, required String password}) async {
    try {
      add(AuthLoadingEvent());
      await _supabase.auth.signInWithPassword(email: email, password: password);
    } on AuthException catch (e) {
      add(AuthErrorEvent(e.message));
    } catch (_) {
      add(AuthErrorEvent(l10nSistema.authErrorInesperadoLogin));
    }
  }

  // APPLE (solo iOS): Apple da un identityToken y Supabase crea o recupera
  // la cuenta. El nonce evita que se reutilice un token interceptado:
  // a Apple se le pasa su SHA-256 y a Supabase el valor original.
  Future<void> signInWithApple() async {
    try {
      add(AuthLoadingEvent());
      final random = Random.secure();
      final rawNonce = base64Url.encode(
        List<int>.generate(32, (_) => random.nextInt(256)),
      );
      final credential = await SignInWithApple.getAppleIDCredential(
        scopes: [AppleIDAuthorizationScopes.email],
        nonce: sha256.convert(utf8.encode(rawNonce)).toString(),
      );
      final idToken = credential.identityToken;
      if (idToken == null) {
        throw AuthException(l10nSistema.authAppleSinIdentidad);
      }
      await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.apple,
        idToken: idToken,
        nonce: rawNonce,
      );
    } on SignInWithAppleAuthorizationException catch (e) {
      // Cancelar el diálogo de Apple no es un error.
      if (e.code == AuthorizationErrorCode.canceled) {
        add(AuthLoggedOut());
      } else {
        add(AuthErrorEvent(l10nSistema.authErrorApple));
      }
    } on AuthException catch (e) {
      add(AuthErrorEvent(l10nSistema.authErrorAppleDetalle(e.message)));
    } catch (_) {
      add(AuthErrorEvent(l10nSistema.authErrorApple));
    }
  }

  // GOOGLE (iOS y Android): google_sign_in da un idToken emitido para el
  // cliente web (serverClientId) y Supabase crea o recupera la cuenta. En iOS
  // el SDK de Google no deja fijar el nonce, por eso en Supabase está activado
  // «Skip nonce checks» para Google.
  static Future<void>? _googleListo;

  /// GoogleSignIn.initialize solo puede llamarse una vez por proceso.
  Future<void> _iniciarGoogle() {
    return _googleListo ??= GoogleSignIn.instance.initialize(
      clientId: defaultTargetPlatform == TargetPlatform.iOS
          ? AppConfig.googleIosClientId
          : null,
      serverClientId: AppConfig.googleWebClientId,
    );
  }

  Future<void> signInWithGoogle() async {
    try {
      add(AuthLoadingEvent());
      await _iniciarGoogle();
      final cuenta = await GoogleSignIn.instance.authenticate();
      final idToken = cuenta.authentication.idToken;
      if (idToken == null) {
        throw AuthException(l10nSistema.authGoogleSinIdentidad);
      }
      await _supabase.auth.signInWithIdToken(
        provider: OAuthProvider.google,
        idToken: idToken,
      );
    } on GoogleSignInException catch (e) {
      // Cerrar el selector de cuentas no es un error.
      if (e.code == GoogleSignInExceptionCode.canceled ||
          e.code == GoogleSignInExceptionCode.interrupted) {
        add(AuthLoggedOut());
      } else {
        debugPrint('⚠️ Google Sign-In: ${e.code} ${e.description}');
        add(AuthErrorEvent(l10nSistema.authErrorGoogle));
      }
    } on AuthException catch (e) {
      add(AuthErrorEvent(l10nSistema.authErrorGoogleDetalle(e.message)));
    } catch (e) {
      debugPrint('⚠️ Google Sign-In: $e');
      add(AuthErrorEvent(l10nSistema.authErrorGoogle));
    }
  }

  bool get _entroConGoogle {
    final providers =
        (_supabase.auth.currentUser?.appMetadata['providers'] as List?) ?? [];
    return providers.contains('google');
  }

  /// Al cerrar sesión se olvida la cuenta de Google elegida, para que la
  /// próxima vez se pueda escoger otra. Si falla, no impide cerrar sesión.
  Future<void> _cerrarGoogle({required bool retirarPermiso}) async {
    if (!_entroConGoogle || kIsWeb) return;
    try {
      await _iniciarGoogle();
      if (retirarPermiso) {
        await GoogleSignIn.instance.disconnect();
      } else {
        await GoogleSignIn.instance.signOut();
      }
    } catch (e) {
      debugPrint('⚠️ No se pudo cerrar la sesión de Google: $e');
    }
  }

  /// Si la cuenta entró con Apple, Apple pide retirar el permiso al
  /// eliminarla. Se pide un código nuevo (Face ID) y la función apple-revoke
  /// lo canjea y lo revoca. Si el usuario cancela, no se borra nada; si falla
  /// Apple, se sigue con el borrado para no dejar al usuario sin poder irse.
  Future<void> _revokeAppleIfNeeded() async {
    final providers =
        (_supabase.auth.currentUser?.appMetadata['providers'] as List?) ?? [];
    if (!providers.contains('apple') ||
        defaultTargetPlatform != TargetPlatform.iOS) {
      return;
    }
    final credential = await SignInWithApple.getAppleIDCredential(scopes: []);
    try {
      await _supabase.functions.invoke(
        'apple-revoke',
        body: {'authorizationCode': credential.authorizationCode},
      );
    } catch (e) {
      debugPrint('⚠️ No se pudo retirar el permiso de Apple: $e');
    }
  }

  // REGISTER
  Future<void> register({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _supabase.auth.signUp(
        email: email,
        password: password,
        //emailRedirectTo: 'http://localhost:3000/thank-you.html', // Para desarrollo local
        emailRedirectTo:
            'https://jadrdev.github.io/gasolineras_can/thank-you.html', // Para producción
      );

      if (response.user != null) {
        add(RegistrationSuccessEvent());
      }
    } on AuthException catch (e) {
      // Manejar error específico de envío de email
      if (e.message.contains('Error sending confirmation email') ||
          e.statusCode == '500') {
        add(AuthErrorEvent(l10nSistema.authErrorEmailConfirmacion));
      } else {
        add(AuthErrorEvent(l10nSistema.authErrorDetalle(e.message)));
      }
    } catch (e) {
      add(AuthErrorEvent(l10nSistema.authErrorInesperado(e.toString())));
    }
  }

  @override
  Future<void> close() async {
    await _authSubscription?.cancel();
    return super.close();
  }

  // LOGOUT
  Future<void> logout() async {
    // Antes de cerrar sesión: después ya no hay usuario para quitar el token.
    await PushService.unregister();
    await _cerrarGoogle(retirarPermiso: false);
    await _supabase.auth.signOut();
  }

  // BORRAR CUENTA: la función delete_my_account (supabase/delete_my_account.sql)
  // borra favoritos, perfil y el usuario de auth. Lanza si el servidor falla.
  Future<void> deleteAccount() async {
    await _revokeAppleIfNeeded();
    // Antes del borrado: después ya no hay usuario para saber el proveedor.
    await _cerrarGoogle(retirarPermiso: true);
    await _supabase.rpc('delete_my_account');
    // Los tokens se borran en cascada; aquí solo se invalida el del móvil.
    await PushService.unregister();
    // El usuario ya no existe en el servidor: solo cerramos la sesión local.
    await _supabase.auth.signOut(scope: SignOutScope.local);
  }
}
