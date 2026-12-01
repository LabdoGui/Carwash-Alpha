// Carwash — lib/mapa.dart
// Mapa das unidades (flutter_map + OpenStreetMap), com os mesmos pinos do site.
// No modo escuro o mapa é escurecido por um filtro de cor, como no site.
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'config.dart';
import 'icones.dart';
import 'interface.dart';
import 'tema.dart';

/// Matriz de cor equivalente ao filtro CSS do site:
/// invert(1) hue-rotate(180deg) brightness(.95) contrast(.88) saturate(.6)
List<double> _matrizEscura() {
  List<double> mul(List<double> a, List<double> b) {
    // a ∘ b (aplica b primeiro, depois a) com matrizes 4x5
    final r = List<double>.filled(20, 0);
    for (var i = 0; i < 4; i++) {
      for (var j = 0; j < 5; j++) {
        var s = j == 4 ? a[i * 5 + 4] : 0.0;
        for (var k = 0; k < 4; k++) {
          s += a[i * 5 + k] * b[k * 5 + j];
        }
        r[i * 5 + j] = s;
      }
    }
    return r;
  }

  const invert = <double>[-1, 0, 0, 0, 255, 0, -1, 0, 0, 255, 0, 0, -1, 0, 255, 0, 0, 0, 1, 0];
  // hue-rotate(180deg)
  const h = <double>[
    -0.574, 1.430, 0.144, 0, 0, //
    0.426, 0.430, 0.144, 0, 0,
    0.426, 1.430, -0.856, 0, 0,
    0, 0, 0, 1, 0,
  ];
  const bri = <double>[.95, 0, 0, 0, 0, 0, .95, 0, 0, 0, 0, 0, .95, 0, 0, 0, 0, 0, 1, 0];
  const ct = .88, o = (1 - ct) * 127.5;
  const con = <double>[ct, 0, 0, 0, o, 0, ct, 0, 0, o, 0, 0, ct, 0, o, 0, 0, 0, 1, 0];
  const s = .6;
  const sat = <double>[
    .213 + .787 * s, .715 - .715 * s, .072 - .072 * s, 0, 0, //
    .213 - .213 * s, .715 + .285 * s, .072 - .072 * s, 0, 0,
    .213 - .213 * s, .715 - .715 * s, .072 + .928 * s, 0, 0,
    0, 0, 0, 1, 0,
  ];
  return mul(sat, mul(con, mul(bri, mul(h, invert))));
}

final _filtroEscuro = ColorFilter.matrix(_matrizEscura());

class MapaUnidades extends StatefulWidget {
  /// Unidade selecionada (pino vermelho e maior).
  final String? selecionada;

  /// Se preenchido, o mapa abre centralizado nessa unidade (página da unidade).
  final Unidade? foco;
  final ValueChanged<String> onPino;
  final double altura;
  const MapaUnidades({super.key, this.selecionada, this.foco, required this.onPino, this.altura = 250});
  @override
  State<MapaUnidades> createState() => _MapaUnidadesState();
}

class _MapaUnidadesState extends State<MapaUnidades> {
  final _ctrl = MapController();
  bool _rodaLivre = false, _pronto = false;

  @override
  void didUpdateWidget(MapaUnidades old) {
    super.didUpdateWidget(old);
    if (!_pronto) return;
    if (widget.foco != null && widget.foco?.id != old.foco?.id) {
      _ctrl.move(LatLng(widget.foco!.lat, widget.foco!.lng), 16);
    } else if (widget.foco == null && widget.selecionada != null && widget.selecionada != old.selecionada) {
      final u = unidades.firstWhere((x) => x.id == widget.selecionada);
      final z = _ctrl.camera.zoom < 15 ? 15.0 : _ctrl.camera.zoom;
      _ctrl.move(LatLng(u.lat, u.lng), z);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final f = widget.foco;
    final mapa = FlutterMap(
      mapController: _ctrl,
      options: MapOptions(
        initialCenter: f != null ? LatLng(f.lat, f.lng) : const LatLng(-23.57, -46.66),
        initialZoom: f != null ? 16 : 13,
        initialCameraFit: f != null
            ? null
            : CameraFit.coordinates(coordinates: [for (final u in unidades) LatLng(u.lat, u.lng)], padding: const EdgeInsets.all(26)),
        minZoom: 10,
        maxZoom: 19,
        backgroundColor: c.surface2,
        onMapReady: () => _pronto = true,
        onTap: (_, _) => setState(() => _rodaLivre = true),
        interactionOptions: InteractionOptions(
          // a rolagem do mouse só dá zoom depois de um toque no mapa, para não prender a rolagem da página
          flags: _rodaLivre
              ? InteractiveFlag.all & ~InteractiveFlag.rotate
              : InteractiveFlag.all & ~InteractiveFlag.rotate & ~InteractiveFlag.scrollWheelZoom,
        ),
      ),
      children: [
        TileLayer(
          urlTemplate: mapTiles,
          userAgentPackageName: 'br.com.carwash.carwash',
          maxZoom: 19,
          tileBuilder: c.dark ? (context, tile, _) => ColorFiltered(colorFilter: _filtroEscuro, child: tile) : null,
        ),
        MarkerLayer(
          markers: [
            for (final u in unidades.where((u) => u.id != widget.selecionada)) _pino(u, false, c),
            for (final u in unidades.where((u) => u.id == widget.selecionada)) _pino(u, true, c),
          ],
        ),
        Align(
          alignment: Alignment.bottomRight,
          child: Container(
            margin: EdgeInsets.zero,
            padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
            color: c.surface.withValues(alpha: .92),
            child: InkWell(
              onTap: () => abrirLink('https://www.openstreetmap.org/copyright'),
              child: Text('© $mapAttr', style: TextStyle(fontSize: 10.5, color: c.muted)),
            ),
          ),
        ),
        Positioned(
          left: 10,
          top: 10,
          child: Container(
            decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(6), boxShadow: c.shadow),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _zoom('+', 'Aproximar', () => _ctrl.move(_ctrl.camera.center, (_ctrl.camera.zoom + 1).clamp(10, 19)), c),
                Container(height: 1, width: 30, color: c.border),
                _zoom('−', 'Afastar', () => _ctrl.move(_ctrl.camera.center, (_ctrl.camera.zoom - 1).clamp(10, 19)), c),
              ],
            ),
          ),
        ),
      ],
    );
    return Semantics(
      label: f != null ? 'Mapa: ${f.id}' : 'Mapa das unidades',
      container: true,
      child: MouseRegion(
        onExit: (_) {
          if (_rodaLivre) setState(() => _rodaLivre = false);
        },
        child: Container(
          height: widget.altura,
          decoration: BoxDecoration(
            color: c.surface2,
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(16),
            boxShadow: c.shadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: mapa,
        ),
      ),
    );
  }

  Widget _zoom(String t, String dica, VoidCallback onTap, Cores c) => Tooltip(
    message: dica,
    child: InkWell(
      onTap: onTap,
      child: SizedBox(
        width: 30,
        height: 30,
        child: Center(
          child: Text(
            t,
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: c.text),
          ),
        ),
      ),
    ),
  );

  Marker _pino(Unidade u, bool sel, Cores c) => Marker(
    point: LatLng(u.lat, u.lng),
    width: 28 * 1.35,
    height: 35 * 1.35,
    alignment: Alignment.topCenter,
    child: Tooltip(
      message: u.id.replaceFirst('FMU ', ''),
      preferBelow: false,
      child: Semantics(
        button: true,
        label: '${u.id}${sel ? ' (selecionada)' : ''}',
        child: GestureDetector(
          onTap: () => widget.onPino(u.id),
          child: Align(
            alignment: Alignment.bottomCenter,
            child: AnimatedScale(
              scale: sel ? 1.35 : 1,
              alignment: Alignment.bottomCenter,
              duration: const Duration(milliseconds: 150),
              child: Container(
                width: 28,
                height: 35,
                decoration: const BoxDecoration(
                  boxShadow: [BoxShadow(color: Color(0x66020617), blurRadius: 3, offset: Offset(0, 2), spreadRadius: -6)],
                ),
                child: SvgPicture.string(pinSvg, theme: SvgTheme(currentColor: sel ? c.bad : c.primary)),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
