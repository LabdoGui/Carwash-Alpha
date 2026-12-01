// Carwash — lib/telas/tela_veiculos.dart
// TELA 02A — Garagem (primeira etapa do agendamento) e TELA 02B — Cadastro de veículos.
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../banco_local.dart';
import '../config.dart';
import '../icones.dart';
import '../interface.dart';
import '../janelas.dart';
import '../modelos.dart';
import '../navegacao.dart';
import '../regras_de_negocio.dart';
import '../tema.dart';
import '../utilidades.dart';
import '../validacoes.dart';

/// Placa: maiúsculas, só letras e números, no máximo 7.
class MascaraPlaca extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    final t = maskPlate(newValue.text);
    return TextEditingValue(
      text: t,
      selection: TextSelection.collapsed(offset: t.length),
    );
  }
}

class TelaVeiculos extends StatefulWidget {
  /// true = "Cadastro de veículos"; false = garagem do agendamento.
  final bool gerenciar;
  const TelaVeiculos({super.key, required this.gerenciar});
  @override
  State<TelaVeiculos> createState() => _TelaVeiculosState();
}

class _TelaVeiculosState extends State<TelaVeiculos> {
  late final _model = TextEditingController(text: S.gv.model),
      _color = TextEditingController(text: S.gv.color),
      _plate = TextEditingController(text: S.gv.plate);
  final _fnModel = FocusNode(), _fnColor = FocusNode();
  final Map<String, String?> _erros = {};
  String _formErr = '';

  @override
  void initState() {
    super.initState();
    _model.addListener(() => S.gv.model = _model.text);
    _color.addListener(() => S.gv.color = _color.text);
    _plate.addListener(() => S.gv.plate = _plate.text);
  }

  @override
  void dispose() {
    _model.dispose();
    _color.dispose();
    _plate.dispose();
    _fnModel.dispose();
    _fnColor.dispose();
    super.dispose();
  }

  void _limpa(String k) => setState(() {
    _erros[k] = null;
    _formErr = '';
  });

  void _salvar() {
    final g = S.gv, model = _model.text.trim(), color = _color.text.trim(), plate = maskPlate(_plate.text);
    _erros.clear();
    if (model.length < 2) _erros['model'] = 'Informe o modelo.';
    if (color.length < 3) _erros['color'] = 'Informe a cor.';
    if (!plateRe.hasMatch(plate)) {
      _erros['plate'] = 'Placa Mercosul inválida. Ex.: ABC1D23.';
    } else if (D.vehicles.any((v) => v.plate == plate)) {
      _erros['plate'] = 'Esta placa já está cadastrada.';
    }
    if (_erros.values.any((e) => e != null)) {
      setState(() => _formErr = msgErroForm(_erros, {'model': 'Modelo', 'color': 'Cor', 'plate': 'Placa (padrão Mercosul)'}));
      return;
    }
    final v = Veiculo(
      id: uid(),
      userId: S.userId!,
      cat: g.cat,
      sub: g.sub,
      model: model,
      color: color[0].toUpperCase() + color.substring(1),
      plate: plate,
    );
    D.vehicles.add(v);
    save();
    S.draft.vehicleId = v.id;
    _model.clear();
    _color.clear();
    _plate.clear();
    S.showForm = false;
    render();
    toast('Veículo salvo na sua garagem');
  }

  Future<void> _remover(Veiculo v) async {
    if (D.bookings.any((b) => b.vehicleId == v.id)) {
      toast('Este veículo possui agendamentos e não pode ser removido.');
      return;
    }
    if (!await confirmar('Remover este veículo da garagem?')) return;
    D.vehicles.removeWhere((x) => x.id == v.id);
    if (S.draft.vehicleId == v.id) S.draft.vehicleId = null;
    save();
    render();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, g = S.gv, list = myVehicles(), manage = widget.gerenciar;
    final mostrarForm = S.showForm || list.isEmpty;
    final lista = list.isEmpty
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Column(
              children: [
                for (var i = 0; i < list.length; i++)
                  Opcao(
                    margin: EdgeInsets.only(top: i == 0 ? 0 : 10),
                    icone: list[i].cat == 'Moto' ? 'moto' : 'car',
                    titulo: list[i].model,
                    descricao: '${list[i].cat} · ${list[i].sub} · ${list[i].color}',
                    sel: !manage && S.draft.vehicleId == list[i].id,
                    tick: !manage,
                    onTap: manage
                        ? null
                        : () {
                            S.draft.vehicleId = list[i].id;
                            render();
                          },
                    fim: [
                      Placa(list[i].plate),
                      Tooltip(
                        message: 'Remover ${list[i].model}',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: () => _remover(list[i]),
                          child: SizedBox(
                            width: 36,
                            height: 36,
                            child: Center(child: Ic('trash', size: 18, color: c.muted)),
                          ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          );
    final form = mostrarForm
        ? Cartao(
            child: Pilha(
              children: [
                Text(
                  'Cadastrar veículo',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: c.text),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Categoria',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.text),
                    ),
                    const SizedBox(height: 8),
                    Seg(
                      opcoes: const [('Carro', 'car', 'Carro'), ('Moto', 'moto', 'Moto')],
                      valor: g.cat,
                      onTap: (v) => setState(() {
                        g.cat = v;
                        g.sub = subs[v]!.first;
                      }),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Tipo',
                      style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.text),
                    ),
                    const SizedBox(height: 8),
                    Pilulas(
                      children: [for (final s in subs[g.cat]!) Pilula(s, sel: g.sub == s, onTap: () => setState(() => g.sub = s))],
                    ),
                  ],
                ),
                Campo(
                  label: 'Modelo',
                  controller: _model,
                  focusNode: _fnModel,
                  placeholder: g.cat == 'Moto' ? 'Ex.: CB 500' : 'Ex.: Corolla',
                  capitalizacao: TextCapitalization.words,
                  erro: _erros['model'],
                  onChanged: (_) => _limpa('model'),
                ),
                RawAutocomplete<String>(
                  textEditingController: _color,
                  focusNode: _fnColor,
                  optionsBuilder: (v) {
                    final q = v.text.trim().toLowerCase();
                    return cores.where((x) => x.toLowerCase().startsWith(q) && x.toLowerCase() != q);
                  },
                  onSelected: (_) => _limpa('color'),
                  fieldViewBuilder: (context, ctrl, fn, onSubmit) => Campo(
                    label: 'Cor',
                    controller: ctrl,
                    focusNode: fn,
                    placeholder: 'Ex.: Prata',
                    capitalizacao: TextCapitalization.sentences,
                    erro: _erros['color'],
                    onChanged: (_) => _limpa('color'),
                  ),
                  optionsViewBuilder: (context, onSelected, options) => Align(
                    alignment: Alignment.topLeft,
                    child: Material(
                      color: c.surface,
                      elevation: 4,
                      borderRadius: BorderRadius.circular(12),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 220, maxWidth: 300),
                        child: ListView(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          shrinkWrap: true,
                          children: [
                            for (final o in options)
                              InkWell(
                                onTap: () => onSelected(o),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                                  child: Text(o, style: TextStyle(color: c.text)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
                Campo(
                  label: 'Placa (padrão Mercosul)',
                  controller: _plate,
                  placeholder: 'ABC1D23',
                  hint: '3 letras, 1 número, 1 letra e 2 números.',
                  capitalizacao: TextCapitalization.characters,
                  formatos: [MascaraPlaca()],
                  erro: _erros['plate'],
                  onChanged: (_) => _limpa('plate'),
                  onSubmitted: (_) => _salvar(),
                ),
                if (_formErr.isNotEmpty) ErroForm(_formErr),
                Botao('Salvar veículo', onTap: _salvar),
              ],
            ),
          )
        : Botao.ghost(
            'Cadastrar novo veículo',
            icone: 'plus',
            onTap: () {
              S.showForm = true;
              render();
              WidgetsBinding.instance.addPostFrameCallback((_) => _fnModel.requestFocus());
            },
          );
    if (manage) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Voltar(to: 'home'),
          const H1('Cadastro de veículos'),
          Sub(
            list.isNotEmpty
                ? 'Seus veículos cadastrados. Para agendar, volte e toque em “Realizar um agendamento”.'
                : 'Cadastre seu primeiro carro ou moto.',
          ),
          lista,
          form,
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Etapas(0),
        const Voltar(to: 'home'),
        H1('Olá ${firstName(dispName(S.user))}, gostaria de realizar a limpeza em qual veículo?'),
        const Sub('Escolha um veículo salvo ou cadastre um novo.'),
        lista,
        form,
        const SizedBox(height: 18),
        Botao('Continuar', onTap: S.draft.vehicleId != null && vehById(S.draft.vehicleId) != null ? () => go('services') : null),
      ],
    );
  }
}
