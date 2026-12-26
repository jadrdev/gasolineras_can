import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../l10n/l10n.dart';
import 'charging_point.dart';

/// Lo que propone el usuario. Los campos que no ha tocado van a null.
typedef Correccion = ({String? nombre, String? direccion, String? comentario});

/// La guarda como pendiente (supabase/correcciones_recarga.sql).
Future<void> enviarCorreccion(ChargingPoint point, Correccion c) =>
    Supabase.instance.client.rpc(
      'proponer_correccion',
      params: {
        'p_punto': point.id,
        'p_nombre': c.nombre,
        'p_direccion': c.direccion,
        'p_comentario': c.comentario,
      },
    );

/// Abre el formulario para corregir un punto y da las gracias al enviarlo.
Future<void> corregirPunto(
  BuildContext context,
  ChargingPoint point, {
  Future<void> Function(ChargingPoint, Correccion) enviar = enviarCorreccion,
}) async {
  final messenger = ScaffoldMessenger.of(context);
  final gracias = context.l10n.evFixThanks;
  final enviada = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _FormularioCorreccion(point: point, enviar: enviar),
  );
  if (enviada == true) {
    messenger.showSnackBar(SnackBar(content: Text(gracias)));
  }
}

class _FormularioCorreccion extends StatefulWidget {
  const _FormularioCorreccion({required this.point, required this.enviar});

  final ChargingPoint point;
  final Future<void> Function(ChargingPoint, Correccion) enviar;

  @override
  State<_FormularioCorreccion> createState() => _FormularioCorreccionState();
}

class _FormularioCorreccionState extends State<_FormularioCorreccion> {
  late final _nombre = TextEditingController(text: widget.point.name);
  late final _direccion = TextEditingController(
    text: widget.point.address ?? '',
  );
  final _comentario = TextEditingController();
  bool _enviando = false;
  bool _fallo = false;

  @override
  void dispose() {
    _nombre.dispose();
    _direccion.dispose();
    _comentario.dispose();
    super.dispose();
  }

  /// El texto si ha cambiado respecto a [antes]; vacío no cuenta.
  String? _cambio(TextEditingController campo, String? antes) {
    final texto = campo.text.trim();
    return texto.isEmpty || texto == (antes ?? '').trim() ? null : texto;
  }

  Correccion get _correccion => (
    nombre: _cambio(_nombre, widget.point.name),
    direccion: _cambio(_direccion, widget.point.address),
    comentario: _cambio(_comentario, null),
  );

  Future<void> _enviar() async {
    setState(() {
      _enviando = true;
      _fallo = false;
    });
    try {
      await widget.enviar(widget.point, _correccion);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      debugPrint('Corrección no enviada: $e');
      if (mounted) {
        setState(() {
          _enviando = false;
          _fallo = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final theme = Theme.of(context);
    final c = _correccion;
    final hayCambios =
        c.nombre != null || c.direccion != null || c.comentario != null;
    Widget campo(
      TextEditingController controller,
      String etiqueta,
      int maximo, {
      int lineas = 1,
    }) => Padding(
      padding: const EdgeInsets.only(top: 12),
      child: TextField(
        controller: controller,
        enabled: !_enviando,
        maxLength: maximo,
        minLines: 1,
        maxLines: lineas,
        textCapitalization: TextCapitalization.sentences,
        decoration: InputDecoration(
          labelText: etiqueta,
          counterText: '',
          border: const OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() {}),
      ),
    );
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        0,
        16,
        16 +
            MediaQuery.viewInsetsOf(context).bottom +
            MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.evFixTitle, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(l10n.evFixIntro, style: theme.textTheme.bodyMedium),
          campo(_nombre, l10n.evFixName, 120),
          campo(_direccion, l10n.evFixAddress, 200, lineas: 2),
          campo(_comentario, l10n.evFixComment, 500, lineas: 3),
          if (_fallo) ...[
            const SizedBox(height: 12),
            Text(
              l10n.evFixError,
              style: TextStyle(color: theme.colorScheme.error),
            ),
          ],
          const SizedBox(height: 16),
          FilledButton(
            onPressed: hayCambios && !_enviando ? _enviar : null,
            child: _enviando
                ? const SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(l10n.evFixSend),
          ),
        ],
      ),
    );
  }
}
