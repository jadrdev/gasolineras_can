import 'package:flutter_test/flutter_test.dart';
import 'package:gasolineras_can/features/recarga/charging_correction.dart';
import 'package:gasolineras_can/features/recarga/charging_detail_page.dart';
import 'package:gasolineras_can/features/recarga/charging_point.dart';
import 'package:gasolineras_can/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  ChargingPoint punto([ChargingSource source = ChargingSource.ocm]) =>
      ChargingPoint(
        id: 'ocm:208957',
        name: 'Manocar',
        address: 'Avenida Los Majuelos',
        latitude: 28.44,
        longitude: -16.31,
        source: source,
      );

  Widget app(Widget home) => MaterialApp(
    locale: const Locale('es'),
    localizationsDelegates: delegadosIdioma,
    supportedLocales: AppLocalizations.supportedLocales,
    home: home,
  );

  Future<void> abrir(
    WidgetTester tester,
    Future<void> Function(ChargingPoint, Correccion) enviar,
  ) async {
    await tester.pumpWidget(
      app(
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => corregirPunto(context, punto(), enviar: enviar),
              child: const Text('abrir'),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.text('abrir'));
    await tester.pumpAndSettle();
  }

  final boton = find.widgetWithText(FilledButton, 'Enviar');

  testWidgets('Solo envía lo que ha cambiado y da las gracias', (tester) async {
    Correccion? enviada;
    await abrir(tester, (_, c) async => enviada = c);
    expect(tester.widget<FilledButton>(boton).onPressed, isNull);
    await tester.enterText(
      find.widgetWithText(TextField, 'Nombre'),
      ' Carretera del Sobradillo ',
    );
    await tester.pump();
    await tester.tap(boton);
    await tester.pumpAndSettle();
    expect(enviada, (
      nombre: 'Carretera del Sobradillo',
      direccion: null,
      comentario: null,
    ));
    expect(find.text('¡Gracias! Revisaremos la corrección.'), findsOneWidget);
  });

  testWidgets('Si falla, avisa y conserva lo escrito', (tester) async {
    await abrir(tester, (_, _) async => throw Exception('offline'));
    await tester.enterText(find.widgetWithText(TextField, 'Nombre'), 'Otro');
    await tester.pump();
    await tester.tap(boton);
    await tester.pumpAndSettle();
    expect(find.textContaining('No se pudo enviar'), findsOneWidget);
    expect(find.text('Otro'), findsOneWidget);
  });

  testWidgets('Los puntos de Red Eléctrica no se pueden corregir', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 3000);
    addTearDown(tester.view.reset);
    await tester.pumpWidget(app(ChargingDetailPage(point: punto())));
    expect(find.text('Corregir nombre o dirección'), findsOneWidget);
    await tester.pumpWidget(
      app(ChargingDetailPage(point: punto(ChargingSource.reve))),
    );
    expect(find.text('Corregir nombre o dirección'), findsNothing);
  });
}
