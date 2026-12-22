import 'package:flutter_dotenv/flutter_dotenv.dart';

class AppConfig {
  static String get googleMapsApiKey {
    return dotenv.env['GOOGLE_MAPS_API_KEY'] ?? '';
  }

  // Clientes OAuth de «Iniciar sesión con Google» (Google Cloud, proyecto
  // gasolineras-can). Los ID de cliente son públicos; el secreto del cliente
  // web solo está en Supabase (Authentication → Providers → Google).
  //
  // El web va como serverClientId: Google emite el idToken para él, y
  // Supabase lo acepta porque está en su lista de Client IDs. En Android es
  // obligatorio; los clientes Android de Google Cloud solo autorizan el
  // paquete com.jadrdev.gasolinera con las huellas de depuración, de subida y
  // de firma de Play.
  static const googleWebClientId =
      '786696478134-bi7a26m8n5ut5rfk3lqtjsflm0r0e64a.apps.googleusercontent.com';
  static const googleIosClientId =
      '786696478134-nval1ou8fqfmj68980u21o1lpdisqgtu.apps.googleusercontent.com';
}
