// Carwash — lib/telas/tela_servicos.dart
// TELA 03 — Serviços: tabela com os tipos de lavagem e valores, e o campo "Algo a dizer?".
import 'package:material_ui/material_ui.dart';

import '../banco_local.dart';
import '../config.dart';
import '../interface.dart';
import '../navegacao.dart';
import '../regras_de_negocio.dart';
import '../tema.dart';
import '../utilidades.dart';

class TelaServicos extends StatefulWidget {
  const TelaServicos({super.key});
  @override
  State<TelaServicos> createState() => _TelaServicosState();
}

class _TelaServicosState extends State<TelaServicos> {
  late final _obs = TextEditingController(text: S.draft.obs);

  @override
  void dispose() {
    _obs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c, v = vehById(S.draft.vehicleId);
    if (v == null) return const SizedBox.shrink();
    final list = servicos.where((x) => x.only == null || x.only == v.cat).toList();
    if (S.draft.serviceId != null && !list.any((x) => x.id == S.draft.serviceId)) S.draft.serviceId = null;
    final sel = S.draft.serviceId, sv = svcById(sel);
    final linhas = <Widget>[];
    String? grupo;
    for (final x in list) {
      if (x.grp != grupo) {
        grupo = x.grp;
        linhas.add(
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: c.bg,
              border: Border(top: BorderSide(color: c.border)),
            ),
            child: Text(
              x.grp.toUpperCase(),
              style: TextStyle(color: c.link, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .84),
            ),
          ),
        );
      }
      final on = sel == x.id;
      linhas.add(
        Semantics(
          inMutuallyExclusiveGroup: true,
          checked: on,
          button: true,
          label: '${x.name}, ${money(x.price)}',
          child: Material(
            color: on ? c.primarySoft : c.surface,
            child: InkWell(
              onTap: () => setState(() => S.draft.serviceId = x.id),
              child: Container(
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.border)),
                ),
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    SizedBox(
                      width: 30,
                      child: Radio<String>(
                        value: x.id,
                        // ignore: deprecated_member_use
                        groupValue: sel,
                        activeColor: c.primary,
                        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        visualDensity: VisualDensity.compact,
                        // ignore: deprecated_member_use
                        onChanged: (_) => setState(() => S.draft.serviceId = x.id),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            x.name,
                            style: TextStyle(fontWeight: FontWeight.w700, color: c.text),
                          ),
                          Text(x.desc, style: TextStyle(fontSize: 13, color: c.muted)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 14),
                    Text(
                      money(x.price),
                      style: TextStyle(fontWeight: FontWeight.w800, color: c.text),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }
    TextStyle th = TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: c.muted, letterSpacing: .72);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Etapas(1),
        const Voltar(to: 'garage'),
        H1('Olá ${firstName(dispName(S.user))}, gostaria de lavar o veículo de qual maneira?'),
        Sub(
          null,
          child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, children: [Text('${v.model} · '), Placa(v.plate)]),
        ),
        Container(
          decoration: BoxDecoration(
            color: c.surface,
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(16),
            boxShadow: c.shadow,
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                color: c.surface2,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    const SizedBox(width: 44),
                    Expanded(child: Text('SERVIÇO', style: th)),
                    Text('VALOR', style: th),
                  ],
                ),
              ),
              ...linhas,
            ],
          ),
        ),
        const SizedBox(height: 18),
        Campo(
          label: 'Algo a dizer? ',
          labelExtra: Text(
            '(opcional)',
            style: TextStyle(color: c.muted, fontWeight: FontWeight.w500, fontSize: 14),
          ),
          controller: _obs,
          multilinha: true,
          maxLength: 200,
          placeholder: 'Ex.: favor não retirar o tapete; ter cuidado com o risco na porta traseira.',
          hintWidget: Text('Aparece no seu comprovante e para o colaborador que fará a lavagem. ${_obs.text.length}/200'),
          onChanged: (t) => setState(() => S.draft.obs = t),
        ),
        const SizedBox(height: 18),
        Botao(sv != null ? 'Continuar · ${money(sv.price)}' : 'Continuar', onTap: sel == null ? null : () => go('unit')),
      ],
    );
  }
}
