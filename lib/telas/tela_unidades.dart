// Carwash — lib/telas/tela_unidades.dart
// TELA 04 — Local (mapa + lista). Com S.browse a mesma tela vira "Nossas unidades", fora do agendamento.
// TELA 04B — Página da unidade: mapa, fotos da região e tour 360°.
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';

import '../banco_local.dart';
import '../config.dart';
import '../eventos.dart';
import '../icones.dart';
import '../interface.dart';
import '../janelas.dart';
import '../mapa.dart';
import '../navegacao.dart';
import '../regras_de_negocio.dart';
import '../tema.dart';
import '../tour360.dart';

String unitLine(Unidade u) => (u.addr.isNotEmpty ? u.addr : u.city) + (u.approx ? ' · localização aproximada' : '');

class TelaUnidades extends StatelessWidget {
  const TelaUnidades({super.key});
  @override
  Widget build(BuildContext context) {
    final br = S.browse, largo = MediaQuery.sizeOf(context).width >= 900;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (br) ...[
          const Voltar(to: 'home'),
          const H1('Nossas unidades'),
          const Sub('Unidades FMU na cidade de São Paulo. Toque em uma unidade para ver o mapa, as fotos e o tour 360°.'),
        ] else ...[
          const Etapas(2),
          const Voltar(to: 'services'),
          const H1('Onde você quer lavar?'),
          const Sub('Unidades FMU na cidade de São Paulo. Escolha no mapa ou na lista.'),
        ],
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: MapaUnidades(selecionada: br ? null : S.draft.unit, onPino: mapPick, altura: largo ? 300 : 250),
        ),
        for (var i = 0; i < unidades.length; i++)
          br
              ? Opcao(
                  margin: EdgeInsets.only(top: i == 0 ? 0 : 10),
                  icone: 'pin',
                  titulo: unidades[i].id,
                  descricao: unitLine(unidades[i]),
                  chev: true,
                  onTap: () => openPlace(unidades[i].id),
                )
              : Opcao(
                  margin: EdgeInsets.only(top: i == 0 ? 0 : 10),
                  icone: 'pin',
                  titulo: unidades[i].id,
                  descricao: unitLine(unidades[i]),
                  descricaoWidget: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: LinkBtn('Fotos e tour 360°', icone: 'image', fontSize: 13, onTap: () => openPlace(unidades[i].id)),
                  ),
                  sel: S.draft.unit == unidades[i].id,
                  tick: true,
                  onTap: () => selUnit(unidades[i].id),
                ),
        if (!br)
          _Fixo(
            Botao(
              S.draft.unit != null ? 'Continuar · ${S.draft.unit}' : 'Continuar',
              onTap: S.draft.unit == null ? null : () => go('time'),
            ),
          ),
      ],
    );
  }
}

/// Botão "Continuar" com fundo em degradê (.stick).
class _Fixo extends StatelessWidget {
  final Widget child;
  const _Fixo(this.child);
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      margin: const EdgeInsets.only(top: 8),
      padding: const EdgeInsets.only(top: 14, bottom: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [c.bg.withValues(alpha: 0), c.bg],
          stops: const [0, .38],
        ),
      ),
      child: child,
    );
  }
}

/* ============ página da unidade ============ */
const _abas = [('mapa', 'map', 'Mapa'), ('fotos', 'image', 'Fotos'), ('tour', 'pano', 'Tour 360°')];

class TelaUnidade extends StatelessWidget {
  const TelaUnidade({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c, p = S.place!, u = unitById(p.id)!;
    final largo = MediaQuery.sizeOf(context).width >= 900;
    final corpo = switch (p.tab) {
      'mapa' => MapaUnidades(key: const ValueKey('mapa-unidade'), selecionada: u.id, foco: u, onPino: mapPick, altura: largo ? 420 : 340),
      'fotos' => GaleriaUnidade(u),
      _ => TourUnidade(u),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Voltar(to: 'unit', label: S.browse ? 'Todas as unidades' : 'Voltar'),
        const Eyebrow('Unidade'),
        H1(u.id),
        Sub(u.addr.isNotEmpty ? '${u.addr} · São Paulo/SP' : u.city),
        Container(
          margin: const EdgeInsets.only(bottom: 14),
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: c.surface2,
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              for (var i = 0; i < _abas.length; i++) ...[
                if (i > 0) const SizedBox(width: 4),
                Expanded(
                  child: Semantics(
                    selected: p.tab == _abas[i].$1,
                    button: true,
                    child: Material(
                      color: p.tab == _abas[i].$1 ? c.surface : Colors.transparent,
                      borderRadius: BorderRadius.circular(10),
                      elevation: 0,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () {
                          p.tab = _abas[i].$1;
                          render();
                        },
                        child: Container(
                          constraints: const BoxConstraints(minHeight: 42),
                          decoration: p.tab == _abas[i].$1
                              ? BoxDecoration(borderRadius: BorderRadius.circular(10), boxShadow: c.shadow)
                              : null,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Ic(_abas[i].$2, size: 18, color: p.tab == _abas[i].$1 ? c.link : c.muted),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  _abas[i].$3,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 14,
                                    color: p.tab == _abas[i].$1 ? c.link : c.muted,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        corpo,
        if (u.approx)
          const Aviso('Localização aproximada no mapa. Confirme o endereço com a equipe antes de sair.', margin: EdgeInsets.only(top: 12)),
        const SizedBox(height: 16),
        Botao(S.browse ? 'Agendar nesta unidade' : 'Escolher esta unidade', onTap: () => pickUnit(u.id)),
        const SizedBox(height: 10),
        Botao.outline(
          'Como chegar',
          icone: 'route',
          onTap: () => abrirLink('https://www.google.com/maps/dir/?api=1&destination=${u.lat},${u.lng}'),
        ),
      ],
    );
  }
}

/* ============ fotos da região ============ */
class Foto {
  final String thumb, full, title, credit, page;
  const Foto({required this.thumb, required this.full, this.title = '', this.credit = '', this.page = ''});
}

class _Galeria {
  bool loading = true, err = false, own = false;
  List<Foto> list = [];
}

final Map<String, _Galeria> _fotos = {};

List<Foto> _ownPhotos(Unidade u) => [for (final p in u.photos) Foto(thumb: p.src, full: p.src, title: p.t, credit: p.credit)];

String _wmUrl(Object? s) {
  final x = Uri.tryParse((s ?? '').toString());
  if (x == null || x.scheme != 'https' || !RegExp(r'(^|\.)wikimedia\.org$').hasMatch(x.host)) return '';
  return x.toString();
}

String _plain(Object? h) => (h ?? '')
    .toString()
    .replaceAll(RegExp(r'<[^>]*>'), ' ')
    .replaceAll('&amp;', '&')
    .replaceAll('&nbsp;', ' ')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

Future<Map<String, dynamic>> _getJSON(String url) async {
  final r = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 15));
  if (r.statusCode != 200) throw Exception(r.statusCode);
  return Map<String, dynamic>.from(jsonDecode(utf8.decode(r.bodyBytes)) as Map);
}

/// Lugares da Wikipédia perto da unidade + foto principal de cada um no Wikimedia Commons (APIs abertas, sem chave).
Future<List<Foto>> regionPhotos(Unidade u) async {
  var near = <Map<String, dynamic>>[];
  for (final r in [1200, 4000]) {
    // raio em metros; amplia se houver poucos lugares perto
    final j = await _getJSON('$wikiNear&ggsradius=$r&ggscoord=${u.lat}%7C${u.lng}');
    final pages = ((j['query'] as Map?)?['pages'] as Map?)?.values.map((e) => Map<String, dynamic>.from(e as Map)).toList() ?? [];
    pages.sort((a, b) => ((a['index'] ?? 0) as num).compareTo((b['index'] ?? 0) as num));
    near = pages.where((p) {
      final img = (p['pageimage'] ?? '').toString();
      return img.isNotEmpty &&
          RegExp(r'\.jpe?g$', caseSensitive: false).hasMatch(img) &&
          !RegExp(r'mapa|\bmap\b|locator|localiza|bandeira|flag|bras[aã]o|logo|escudo', caseSensitive: false).hasMatch(img);
    }).toList();
    if (near.length >= 6) break;
  }
  final seen = <String>{};
  final files = <(String, String)>[];
  for (final p in near) {
    final f = 'File:${p['pageimage'].toString().replaceAll('_', ' ')}';
    if (!seen.contains(f) && files.length < 20) {
      seen.add(f);
      files.add((f, (p['title'] ?? '').toString()));
    }
  }
  if (files.isEmpty) return [];
  final j = await _getJSON(commonsFiles + Uri.encodeComponent(files.map((x) => x.$1).join('|')));
  final info = <String, Map<String, dynamic>>{};
  for (final p in ((j['query'] as Map?)?['pages'] as Map?)?.values ?? const []) {
    final m = Map<String, dynamic>.from(p as Map);
    final ii = m['imageinfo'] as List?;
    if (ii != null && ii.isNotEmpty) info[m['title'] as String] = Map<String, dynamic>.from(ii.first as Map);
  }
  final out = <Foto>[];
  for (final (f, place) in files) {
    final i = info[f];
    if (i == null || i['mime'] != 'image/jpeg') continue;
    final w = (i['width'] as num? ?? 0).toDouble(), h = (i['height'] as num? ?? 0).toDouble();
    if (w < 640 || h < 400) continue;
    final r = w / h;
    if (r < .5 || r > 2.4) continue;
    final thumb = _wmUrl(i['thumburl']), page = _wmUrl(i['descriptionurl']);
    if (thumb.isEmpty || page.isEmpty) continue;
    final m = Map<String, dynamic>.from((i['extmetadata'] as Map?) ?? {});
    final artista = _plain((m['Artist'] as Map?)?['value']);
    final licenca = _plain((m['LicenseShortName'] as Map?)?['value']);
    final url = _wmUrl(i['url']);
    out.add(
      Foto(
        thumb: thumb,
        page: page,
        title: place,
        full: w > 1280 ? thumb.replaceFirst(RegExp(r'/\d+px-'), '/1280px-') : (url.isNotEmpty ? url : thumb),
        credit: [artista.length > 60 ? artista.substring(0, 60) : artista, licenca].where((x) => x.isNotEmpty).join(' · '),
      ),
    );
    if (out.length == 9) break;
  }
  return out;
}

void _carregarFotos(Unidade u) {
  if (_fotos[u.id] != null) return;
  final g = _fotos[u.id] = _Galeria();
  regionPhotos(u).then(
    (l) {
      g
        ..list = l
        ..loading = false;
      render();
    },
    onError: (_) {
      g
        ..err = true
        ..loading = false;
      render();
    },
  );
}

class GaleriaUnidade extends StatelessWidget {
  final Unidade u;
  const GaleriaUnidade(this.u, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final own = _ownPhotos(u);
    if (own.isNotEmpty) {
      _fotos[u.id] = _Galeria()
        ..loading = false
        ..own = true
        ..list = own;
    } else {
      _carregarFotos(u);
    }
    final g = _fotos[u.id]!;
    if (g.loading) {
      return Cartao(
        child: Center(
          child: Text('Carregando fotos…', style: TextStyle(color: c.muted)),
        ),
      );
    }
    if (g.err) {
      return Cartao(
        child: Column(
          children: [
            Text(
              'Não foi possível carregar as fotos. Verifique sua conexão.',
              textAlign: TextAlign.center,
              style: TextStyle(color: c.muted),
            ),
            const SizedBox(height: 12),
            Botao.ghost(
              'Tentar de novo',
              sm: true,
              full: false,
              onTap: () {
                _fotos.remove(u.id);
                render();
              },
            ),
          ],
        ),
      );
    }
    if (g.list.isEmpty) {
      return Cartao(
        child: Center(
          child: Text('Ainda não há fotos desta unidade.', style: TextStyle(color: c.muted)),
        ),
      );
    }
    final l = g.list;
    Widget ph(int i, {bool grande = false}) => _Miniatura(
      foto: l[i],
      grande: grande,
      onTap: () => abrirFoto(l, i),
      rotulo: 'Ampliar foto ${i + 1} de ${l.length}${l[i].title.isNotEmpty ? ': ${l[i].title}' : ''}',
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, k) {
            const gap = 8.0;
            final cel = (k.maxWidth - 2 * gap) / 3;
            final linhas = <Widget>[];
            // a primeira foto ocupa 2 colunas e 2 linhas, como no site
            linhas.add(
              SizedBox(
                height: cel * 2 + gap,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(width: cel * 2 + gap, child: ph(0, grande: true)),
                    const SizedBox(width: gap),
                    SizedBox(
                      width: cel,
                      child: Column(
                        children: [
                          SizedBox(height: cel, child: l.length > 1 ? ph(1) : null),
                          const SizedBox(height: gap),
                          SizedBox(height: cel, child: l.length > 2 ? ph(2) : null),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
            for (var i = 3; i < l.length; i += 3) {
              linhas.add(const SizedBox(height: gap));
              linhas.add(
                SizedBox(
                  height: cel,
                  child: Row(
                    children: [
                      for (var j = 0; j < 3; j++) ...[
                        if (j > 0) const SizedBox(width: gap),
                        SizedBox(width: cel, child: i + j < l.length ? ph(i + j) : null),
                      ],
                    ],
                  ),
                ),
              );
            }
            return Column(children: linhas);
          },
        ),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Text(
            g.own
                ? 'Fotos da unidade. Toque para ampliar.'
                : 'Lugares conhecidos perto da unidade, com fotos do Wikimedia Commons. Toque para ampliar e ver o crédito.',
            style: TextStyle(fontSize: 12.5, color: c.muted),
          ),
        ),
      ],
    );
  }
}

Widget _imagem(String src, {BoxFit fit = BoxFit.cover, ImageErrorWidgetBuilder? erro}) =>
    src.startsWith('assets/') ? Image.asset(src, fit: fit, errorBuilder: erro) : Image.network(src, fit: fit, errorBuilder: erro);

class _Miniatura extends StatelessWidget {
  final Foto foto;
  final bool grande;
  final VoidCallback onTap;
  final String rotulo;
  const _Miniatura({required this.foto, required this.grande, required this.onTap, required this.rotulo});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Semantics(
      button: true,
      label: rotulo,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Material(
          color: c.surface2,
          child: InkWell(
            onTap: onTap,
            child: Stack(
              fit: StackFit.expand,
              children: [
                _imagem(foto.thumb, erro: (_, _, _) => const SizedBox.shrink()),
                if (foto.title.isNotEmpty)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: grande ? const EdgeInsets.fromLTRB(10, 22, 10, 8) : const EdgeInsets.fromLTRB(7, 16, 7, 5),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x00020617), Color(0xC7020617)],
                        ),
                      ),
                      child: Text(
                        foto.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: Colors.white, fontSize: grande ? 13 : 11, fontWeight: FontWeight.w600, height: 1.2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Foto ampliada, com crédito e navegação (anterior/próxima).
void abrirFoto(List<Foto> l, int i) => abrirJanela((_) => _FotoAmpliada(l, i), fundo: const Color(0xEB020617));

class _FotoAmpliada extends StatefulWidget {
  final List<Foto> l;
  final int i;
  const _FotoAmpliada(this.l, this.i);
  @override
  State<_FotoAmpliada> createState() => _FotoAmpliadaState();
}

class _FotoAmpliadaState extends State<_FotoAmpliada> {
  late int i = widget.i;
  final _fn = FocusNode();

  @override
  void dispose() {
    _fn.dispose();
    super.dispose();
  }

  void _nav(int d) {
    final n = widget.l.length;
    if (n < 2) return;
    setState(() => i = (i + d + n) % n);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.l[i], n = widget.l.length;
    final h = MediaQuery.sizeOf(context).height;
    Widget nav(int d, String dica, {bool nx = false}) => Tooltip(
      message: dica,
      child: Opacity(
        opacity: n > 1 ? 1 : .4,
        child: Material(
          color: Colors.white.withValues(alpha: .08),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: Colors.white.withValues(alpha: .25)),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: n > 1 ? () => _nav(d) : null,
            child: SizedBox(
              width: 44,
              height: 44,
              child: Center(child: Ic(nx ? 'chev' : 'back', color: Colors.white)),
            ),
          ),
        ),
      ),
    );
    return KeyboardListener(
      focusNode: _fn,
      autofocus: true,
      onKeyEvent: (e) {
        if (e is! KeyDownEvent) return;
        if (e.logicalKey == LogicalKeyboardKey.arrowLeft) _nav(-1);
        if (e.logicalKey == LogicalKeyboardKey.arrowRight) _nav(1);
      },
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(12),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 920),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: h * .7),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      color: const Color(0xFF0B1220),
                      child: _imagem(
                        p.full,
                        fit: BoxFit.contain,
                        erro: (_, _, _) => _imagem(p.thumb, fit: BoxFit.contain),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                DefaultTextStyle.merge(
                  style: const TextStyle(color: Color(0xFFE2E8F0), fontSize: 13),
                  textAlign: TextAlign.center,
                  child: Column(
                    children: [
                      if (p.title.isNotEmpty) Text(p.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                      Wrap(
                        alignment: WrapAlignment.center,
                        children: [
                          Text(p.credit),
                          if (p.page.isNotEmpty) ...[
                            if (p.credit.isNotEmpty) const Text(' · '),
                            InkWell(
                              onTap: () => abrirLink(p.page),
                              child: const Text(
                                'Ver no Wikimedia Commons',
                                style: TextStyle(
                                  color: Color(0xFF93C5FD),
                                  decoration: TextDecoration.underline,
                                  decorationColor: Color(0xFF93C5FD),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    nav(-1, 'Foto anterior'),
                    const SizedBox(width: 10),
                    Text(
                      '${i + 1} / $n',
                      style: const TextStyle(color: Color(0xFFE2E8F0), fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    const SizedBox(width: 10),
                    nav(1, 'Próxima foto', nx: true),
                    const SizedBox(width: 10),
                    Material(
                      color: Colors.white.withValues(alpha: .08),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(color: Colors.white.withValues(alpha: .25)),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => Navigator.pop(context),
                        child: const SizedBox(
                          height: 44,
                          child: Padding(
                            padding: EdgeInsets.symmetric(horizontal: 12),
                            child: Center(
                              child: Text(
                                'Fechar',
                                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/* ============ tour 360° ============ */
String _svUrl(Unidade u) => gmapsKey.isNotEmpty
    ? 'https://www.google.com/maps/embed/v1/streetview?key=${Uri.encodeComponent(gmapsKey)}&location=${u.lat},${u.lng}&heading=${u.heading}&fov=90'
    : 'https://www.google.com/maps?layer=c&cbll=${u.lat},${u.lng}&cbp=11,${u.heading},0,0,0&output=svembed';

String _panoUrl(String src) =>
    'https://cdn.pannellum.org/2.5/pannellum.htm#panorama=${Uri.encodeComponent(src)}&autoLoad=true&autoRotate=-2&hfov=100';

class TourUnidade extends StatelessWidget {
  final Unidade u;
  const TourUnidade(this.u, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c, p = S.place!, largo = MediaQuery.sizeOf(context).width >= 900;
    final caixa = BoxDecoration(
      color: const Color(0xFF0B1220),
      border: Border.all(color: c.border),
      borderRadius: BorderRadius.circular(16),
      boxShadow: c.shadow,
    );
    final nota = TextStyle(fontSize: 12.5, color: c.muted);
    if (u.pano.isNotEmpty) {
      final n = p.scene.clamp(0, u.pano.length - 1);
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (u.pano.length > 1)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Pilulas(
                children: [
                  for (var i = 0; i < u.pano.length; i++)
                    Pilula(
                      u.pano[i].t,
                      sel: i == n,
                      onTap: () {
                        p.scene = i;
                        render();
                      },
                    ),
                ],
              ),
            ),
          Container(
            height: largo ? 420 : 360,
            decoration: caixa,
            clipBehavior: Clip.antiAlias,
            child: VisorWeb(url: _panoUrl(u.pano[n].src), titulo: 'Tour 360° de ${u.id}'),
          ),
          Padding(
            padding: const EdgeInsets.only(top: 10),
            child: Text('Arraste para olhar ao redor. Use dois dedos ou a rolagem do mouse para aproximar.', style: nota),
          ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: largo ? 420 : 360,
          decoration: caixa,
          clipBehavior: Clip.antiAlias,
          child: VisorWeb(url: _svUrl(u), titulo: 'Tour 360° — ${u.id}'),
        ),
        Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                'Vista 360° da rua pelo Google Street View${u.approx ? ', em um ponto aproximado' : ''}. Arraste para olhar ao redor. ',
                style: nota,
              ),
              InkWell(
                onTap: () => abrirLink('https://www.google.com/maps/@?api=1&map_action=pano&viewpoint=${u.lat},${u.lng}'),
                child: Text(
                  'Abrir no Google Maps',
                  style: nota.copyWith(color: c.link, decoration: TextDecoration.underline, decorationColor: c.link),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
