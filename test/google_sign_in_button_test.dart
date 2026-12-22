import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gasolineras_can/l10n/l10n.dart';
import 'package:gasolineras_can/features/auth/social_sign_in_section.dart';

Widget _app(Locale locale, Brightness brightness, VoidCallback onPressed) {
  return MaterialApp(
    locale: locale,
    theme: ThemeData(brightness: brightness),
    localizationsDelegates: delegadosIdioma,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: GoogleSignInButton(onPressed: onPressed)),
  );
}

void main() {
  testWidgets('Muestra el texto traducido y avisa al pulsarlo', (tester) async {
    var pulsado = 0;
    await tester.pumpWidget(
      _app(const Locale('es'), Brightness.light, () => pulsado++),
    );
    expect(find.text('Continuar con Google'), findsOneWidget);
    await tester.tap(find.byType(GoogleSignInButton));
    expect(pulsado, 1);

    await tester.pumpWidget(_app(const Locale('en'), Brightness.light, () {}));
    expect(find.text('Continue with Google'), findsOneWidget);
    await tester.pumpWidget(_app(const Locale('de'), Brightness.light, () {}));
    expect(find.text('Weiter mit Google'), findsOneWidget);
  });

  testWidgets('Usa los colores de la guía de Google en claro y oscuro', (
    tester,
  ) async {
    Color? fondo() {
      final boton = tester.widget<OutlinedButton>(find.byType(OutlinedButton));
      return boton.style?.backgroundColor?.resolve({});
    }

    await tester.pumpWidget(_app(const Locale('es'), Brightness.light, () {}));
    expect(fondo(), const Color(0xFFFFFFFF));
    await tester.pumpWidget(_app(const Locale('es'), Brightness.dark, () {}));
    await tester.pumpAndSettle();
    expect(fondo(), const Color(0xFF131314));
  });
}
