// Carwash — lib/telas/tela_admin.dart
// Painel administrativo: indicadores do dia, pátio em tempo real, agendamentos, clientes, colaboradores,
// solicitações, unidades, lucros, problemas, pagamentos e exportação para Excel (.xlsx).
import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../banco_local.dart';
import '../banco_supabase.dart';
import '../config.dart';
import '../dados_demonstracao.dart';
import '../eventos.dart';
import '../exportar_excel.dart';
import '../interface.dart';
import '../modelos.dart';
import '../navegacao.dart';
import '../painel_admin.dart';
import '../regras_de_negocio.dart';
import '../salvar_arquivo.dart';
import '../tema.dart';
import '../utilidades.dart';

/* ============ tabelas ============ */
class Col {
  final String t;
  final bool n;
  const Col(this.t, [this.n = false]);
}

/// Célula da tabela: o texto mostrado, o valor que vai para o Excel e, se precisar, um desenho próprio.
class Cel {
  final String texto;
  final Object? xls;
  final Widget Function(BuildContext)? w;
  final bool negrito, quebra;

  /// Largura máxima de uma célula com quebra de linha (padrão 120, como as colunas estreitas do site).
  final double? largura;
  const Cel(this.texto, {this.xls, this.w, this.negrito = false, this.quebra = false, this.largura});
  factory Cel.num(int n, {bool negrito = false}) => Cel('$n', xls: n, negrito: negrito);
  factory Cel.money(num v, {bool negrito = false}) => Cel(money(v), xls: XlsNum.money(v), negrito: negrito);
  factory Cel.pct(num n, num t, {bool negrito = false}) =>
      Cel(pctS(n, t), xls: XlsNum.pct(t == 0 ? 0 : (n / t * 1000).round() / 1000), negrito: negrito);
  factory Cel.pct0(num n, num t) {
    final p = t == 0 ? 0 : (n / t * 100).round();
    return Cel('$p%', xls: XlsNum.pct(p / 100));
  }
  Object? get valor => xls ?? texto;
}

class Painel {
  final String id, title;
  final String? subTexto;
  final String? tag;
  final List<Col> cols;
  final List<List<Cel>> rows;
  final String empty;
  final Widget Function(BuildContext)? note, topo, corpo;
  final List<List<Object?>> Function()? xlsRows;
  const Painel({
    required this.id,
    required this.title,
    this.subTexto,
    this.tag,
    this.cols = const [],
    this.rows = const [],
    this.empty = '',
    this.note,
    this.topo,
    this.corpo,
    this.xlsRows,
  });

  /// Linhas para a planilha: cabeçalho (sem colunas vazias) e valores.
  List<List<Object?>> planilha() {
    if (xlsRows != null) return xlsRows!();
    final keep = [for (final c in cols) c.t.isNotEmpty];
    return [
      [
        for (var i = 0; i < cols.length; i++)
          if (keep[i]) cols[i].t,
      ],
      for (final r in rows)
        [
          for (var i = 0; i < r.length && i < cols.length; i++)
            if (keep[i]) r[i].valor,
        ],
    ];
  }
}

final _chaves = <String, GlobalKey>{};
GlobalKey _chave(String id) => _chaves.putIfAbsent(id, GlobalKey.new);

/* ============ montagem dos painéis ============ */
Widget _texto2(BuildContext context, String a, String b) => Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  mainAxisSize: MainAxisSize.min,
  children: [
    Text(a, style: const TextStyle(fontWeight: FontWeight.w700)),
    Text(b, style: muted(context)),
  ],
);

Cel _cwCel(String code) => Cel(code, w: (_) => Codigo(code, pequeno: true));

Cel _veiculoCel(Veiculo? v) => Cel(
  '${v?.model ?? '—'} ${v?.plate ?? ''}'.trim(),
  quebra: true,
  w: (_) => Wrap(
    spacing: 6,
    runSpacing: 4,
    crossAxisAlignment: WrapCrossAlignment.center,
    children: [Text(v?.model ?? '—'), if (v != null) Placa(v.plate, fontSize: 12.5)],
  ),
);

Cel _servicoCel(Agendamento b) {
  final sv = svcById(b.serviceId);
  return Cel(
    sv?.name ?? '—',
    quebra: true,
    w: (context) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(sv?.name ?? '—'),
        if (b.obs.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text('Obs.: ${b.obs}', style: TextStyle(fontSize: 12, color: context.c.muted)),
          ),
      ],
    ),
  );
}

Cel _pagamentoCel(Agendamento b) => Cel(
  '${payLabel(b)} · ${payShort(b)}',
  w: (context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    mainAxisSize: MainAxisSize.min,
    children: [
      Text.rich(
        TextSpan(
          children: [
            TextSpan(text: payLabel(b)),
            TextSpan(
              text: ' · ${payShort(b)}',
              style: TextStyle(color: context.c.muted),
            ),
          ],
        ),
      ),
      if (b.pay == 'pix' && !b.paid && b.status != 'Cancelado')
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Botao.ghost('Confirmar Pix', sm: true, full: false, onTap: () => confirmPix(b.id, 'Administrador')),
        ),
    ],
  ),
);

Cel _statusCel(Agendamento b, List<String> opcoes) => Cel(b.status, w: (_) => SeletorStatus(b, opcoes));

List<Painel> paineis() {
  final a = adminStats(), x = adminExtra();
  final yard = a.today.toList()..sort((p, q) => p.time.compareTo(q.time));
  final list = allList();
  final totN = x.un.fold<int>(0, (s, u) => s + u.n);
  final totPay = a.pays.fold<int>(0, (s, p) => s + p.n);
  final maxT = maxOf(a.types.map((t) => t.$2));
  final tR = x.un.fold<List<double>>([0, 0, 0, 0], (s, u) => [s[0] + u.receita, s[1] + u.recebido, s[2] + u.areceber, s[3] + u.total]);
  final pixWait = D.bookings.where((b) => b.pay == 'pix' && !b.paid && b.status != 'Cancelado').toList();
  List<List<Cel>> veiculos(String cat) => [
    for (final v in D.vehicles.where((v) => v.cat == cat))
      [
        Cel(v.plate, w: (_) => Placa(v.plate, fontSize: 12.5)),
        Cel(v.model),
        Cel(v.sub, w: (_) => Etiqueta(v.sub)),
        Cel(v.color),
        Cel(userById(v.userId)?.name ?? '—'),
      ],
  ];
  final cars = veiculos('Carro'), motos = veiculos('Moto');
  final usuarios = D.users.toList()..sort((p, q) => (q.createdAt ?? 0) - (p.createdAt ?? 0));
  return [
    Painel(
      id: 'yard',
      title: 'Pátio em tempo real',
      subTexto: 'Altere o status operacional de cada veículo',
      cols: const [
        Col('Horário'),
        Col('Código'),
        Col('Cliente'),
        Col('Veículo'),
        Col('Serviço'),
        Col('Unidade'),
        Col('Colaborador'),
        Col('Pagamento'),
        Col('Status'),
      ],
      empty: 'Nenhum veículo agendado para hoje.',
      rows: [
        for (final b in yard)
          [
            Cel(b.time, negrito: true),
            _cwCel(b.code),
            Cel(userById(b.userId)?.name ?? '—'),
            _veiculoCel(vehById(b.vehicleId)),
            _servicoCel(b),
            Cel(b.unit, quebra: true),
            Cel(b.staff ?? (b.pref.isNotEmpty ? b.pref : '—')),
            _pagamentoCel(b),
            _statusCel(b, statuses),
          ],
      ],
    ),
    Painel(
      id: 'all',
      title: 'Agendamentos e códigos de lavagem',
      tag: '${list.length}',
      cols: const [
        Col('Código'),
        Col('Data · Hora'),
        Col('Cliente'),
        Col('Veículo'),
        Col('Serviço'),
        Col('Unidade'),
        Col('Pagamento'),
        Col('Valor', true),
        Col('Status'),
      ],
      empty: 'Nenhum agendamento encontrado.',
      topo: (_) => const FiltrosAdmin(),
      rows: [
        for (final b in list.take(S.adm.limit))
          [
            _cwCel(b.code),
            Cel('${brDate(b.date).substring(0, 5)} · ${b.time}'),
            () {
              final u = userById(b.userId);
              return Cel(
                '${u?.name ?? '—'} · ${u?.phone ?? ''}',
                quebra: true,
                largura: 175,
                w: (context) => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(u?.name ?? '—', style: const TextStyle(fontWeight: FontWeight.w700)),
                        if (u != null && u.useSocial && u.socialName.isNotEmpty) Etiqueta('social: ${u.socialName}'),
                      ],
                    ),
                    Text(u?.phone ?? '', style: muted(context)),
                  ],
                ),
              );
            }(),
            _veiculoCel(vehById(b.vehicleId)),
            _servicoCel(b),
            Cel(b.unit, quebra: true),
            _pagamentoCel(b),
            Cel.money(b.price),
            _statusCel(b, statusesAll),
          ],
      ],
      note: (context) {
        final sh = S.adm.limit < list.length ? S.adm.limit : list.length;
        return Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text('Mostrando $sh de ${list.length} agendamentos. Cancelar um agendamento libera o horário. '),
            if (sh < list.length)
              LinkBtn(
                'Mostrar mais',
                fontSize: 12,
                onTap: () {
                  S.adm.limit += 12;
                  render();
                },
              ),
          ],
        );
      },
      xlsRows: bookingsRows,
    ),
    Painel(
      id: 'cad',
      title: 'Clientes cadastrados',
      tag: '${D.users.length}',
      cols: const [
        Col('Nome civil'),
        Col('Nome social'),
        Col('Celular / WhatsApp'),
        Col('E-mail'),
        Col('Veículos', true),
        Col('Agendamentos', true),
        Col('Aceite dos termos'),
      ],
      empty: 'Nenhum cliente cadastrado ainda.',
      rows: [
        for (final u in usuarios)
          [
            Cel(u.name, negrito: true),
            Cel(
              u.socialName.isEmpty ? '—' : '${u.socialName} (${u.useSocial ? 'usa' : 'não usa'})',
              w: (context) => Text.rich(
                TextSpan(
                  children: [
                    TextSpan(text: u.socialName.isEmpty ? '—' : u.socialName),
                    if (u.socialName.isNotEmpty) TextSpan(text: ' (${u.useSocial ? 'usa' : 'não usa'})', style: muted(context)),
                  ],
                ),
              ),
            ),
            Cel(u.phone),
            Cel(u.email, quebra: true),
            Cel.num(D.vehicles.where((v) => v.userId == u.id).length),
            Cel.num(D.bookings.where((b) => b.userId == u.id && b.status != 'Cancelado').length),
            Cel(u.termsAt != null ? brDate(dkey(DateTime.fromMillisecondsSinceEpoch(u.termsAt!))) : '—'),
          ],
      ],
      note: (_) => const Text('Os dados de contato ficam guardados no cadastro para a equipe entrar em contato quando precisar.'),
    ),
    Painel(
      id: 'staff',
      title: 'Colaboradores',
      subTexto: 'quem lavou mais e quem está atendendo agora',
      cols: const [
        Col('#'),
        Col('Colaborador'),
        Col('Lavagens concluídas', true),
        Col('Participação', true),
        Col('Concluídas hoje', true),
        Col('Atendendo agora', true),
        Col('Com problema', true),
        Col('Pedidos de preferência', true),
      ],
      rows: [
        for (var i = 0; i < x.staff.length; i++)
          [
            Cel.num(i + 1),
            Cel(x.staff[i].n, negrito: true),
            Cel.num(x.staff[i].conc, negrito: true),
            Cel.pct(x.staff[i].conc, x.totConc),
            Cel.num(x.staff[i].hojeC),
            Cel.num(x.staff[i].agora),
            Cel.num(x.staff[i].prob),
            Cel.num(x.staff[i].pref),
          ],
      ],
      note: (_) => const Text(
        '“Atendendo agora” é a quantidade de veículos em andamento com o colaborador. “Pedidos de preferência” mostra quantos clientes pediram cada um.',
      ),
    ),
    Painel(
      id: 'req',
      title: 'Solicitações dos clientes',
      subTexto: 'reclamações, estornos, Fale conosco e reagendamentos',
      tag: '${D.requests.where((r) => r.status != 'Concluída').length} abertas',
      cols: const [Col('Data'), Col('Código'), Col('Cliente'), Col('Tipo'), Col('Mensagem'), Col('Situação'), Col('')],
      empty: 'Nenhuma solicitação ainda.',
      rows: [
        for (final r in x.reqs.take(25))
          [
            Cel(fmtDT(r.at).replaceFirst(' às ', ' · ')),
            _cwCel(r.code),
            Cel(userById(r.userId)?.name ?? '—'),
            Cel(r.type, w: (_) => Etiqueta(r.type)),
            Cel(r.text, quebra: true, largura: 260),
            Cel(r.status),
            Cel(
              '',
              w: (_) => r.status != 'Concluída'
                  ? Botao.ghost(
                      'Marcar como resolvida',
                      sm: true,
                      full: false,
                      onTap: () {
                        r.status = 'Concluída';
                        r.doneAt = agora();
                        save();
                        render();
                        toast('Solicitação marcada como resolvida');
                      },
                    )
                  : const SizedBox.shrink(),
            ),
          ],
      ],
    ),
    Painel(
      id: 'uagd',
      title: 'Agendamentos por unidade',
      subTexto: 'todos os períodos',
      cols: const [
        Col('Unidade'),
        Col('Agendamentos', true),
        Col('% do total', true),
        Col('Hoje', true),
        Col('Aguardando', true),
        Col('Em andamento', true),
        Col('Concluídos', true),
        Col('Cancelados', true),
      ],
      rows: [
        for (final u in x.un)
          [
            Cel(u.id, negrito: true),
            Cel.num(u.n),
            Cel.pct(u.n, totN),
            Cel.num(u.hoje),
            Cel.num(u.aguard),
            Cel.num(u.andam),
            Cel.num(u.conc),
            Cel.num(u.canc),
          ],
      ],
    ),
    Painel(
      id: 'ulucro',
      title: 'Lucros por unidade',
      subTexto: 'total utilizado, recebido e a receber',
      cols: const [
        Col('Unidade'),
        Col('Lavagens concluídas', true),
        Col('Receita concluída', true),
        Col('Recebido', true),
        Col('A receber', true),
        Col('Total (sem cancelados)', true),
      ],
      rows: [
        for (final u in x.un)
          [
            Cel(u.id, negrito: true),
            Cel.num(u.conc),
            Cel.money(u.receita, negrito: true),
            Cel.money(u.recebido),
            Cel.money(u.areceber),
            Cel.money(u.total),
          ],
      ],
      note: (_) => Text.rich(
        TextSpan(
          children: [
            const TextSpan(text: 'Total geral: receita concluída '),
            TextSpan(
              text: money(tR[0]),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const TextSpan(text: ' · recebido '),
            TextSpan(
              text: money(tR[1]),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const TextSpan(text: ' · a receber '),
            TextSpan(
              text: money(tR[2]),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const TextSpan(text: ' · total '),
            TextSpan(
              text: money(tR[3]),
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const TextSpan(text: '. Receita bruta, sem custos operacionais.'),
          ],
        ),
      ),
    ),
    Painel(
      id: 'pmes',
      title: 'Problemas por mês',
      subTexto: 'últimos 6 meses · % sobre os agendamentos',
      cols: const [
        Col('Mês'),
        Col('Agendamentos', true),
        Col('Com problema', true),
        Col('Porcentagem', true),
        Col('Unidades com problema'),
      ],
      rows: [
        for (final m in x.months)
          [Cel(m.label, negrito: true), Cel.num(m.n), Cel.num(m.p), Cel.pct(m.p, m.n, negrito: true), Cel(m.units, quebra: true)],
      ],
    ),
    Painel(
      id: 'puni',
      title: 'Problemas por unidade',
      subTexto: 'todos os períodos',
      cols: const [Col('Unidade'), Col('Agendamentos', true), Col('Com problema', true), Col('Porcentagem', true)],
      rows: [
        for (final u in x.un) [Cel(u.id, negrito: true), Cel.num(u.n), Cel.num(u.prob), Cel.pct(u.prob, u.n, negrito: true)],
      ],
    ),
    Painel(
      id: 'prob',
      title: 'Problemas registrados',
      subTexto: 'quais foram, em qual unidade e quem atendia',
      cols: const [Col('Data · Hora'), Col('Unidade'), Col('Código'), Col('Colaborador'), Col('Problema'), Col('Status')],
      empty: 'Nenhum problema registrado.',
      rows: [
        for (final b in x.probs.take(30))
          [
            Cel('${brDate(b.date)} · ${b.time}'),
            Cel(b.unit, quebra: true),
            _cwCel(b.code),
            Cel(b.staff ?? '—'),
            Cel(probText(b), quebra: true, largura: 240),
            Cel(b.status),
          ],
      ],
    ),
    Painel(
      id: 'cli',
      title: 'Maiores clientes',
      subTexto: 'por valor em serviços',
      cols: const [Col('#'), Col('Cliente'), Col('Lavagens', true), Col('Total', true), Col('Última visita')],
      empty: 'Sem clientes com agendamentos ainda.',
      rows: [
        for (var i = 0; i < a.clients.length; i++)
          [
            Cel.num(i + 1),
            Cel(
              '${a.clients[i].u.name} · ${a.clients[i].u.email}',
              w: (context) => _texto2(context, a.clients[i].u.name, a.clients[i].u.email),
            ),
            Cel.num(a.clients[i].n),
            Cel.money(a.clients[i].total, negrito: true),
            Cel(a.clients[i].last.isNotEmpty ? brDate(a.clients[i].last) : '—'),
          ],
      ],
    ),
    Painel(
      id: 'pixw',
      title: 'Pix aguardando confirmação',
      tag: '${pixWait.length}',
      cols: const [Col('Código'), Col('Cliente'), Col('Valor', true), Col('')],
      empty: 'Nenhum Pix pendente.',
      rows: [
        for (final b in pixWait.take(8))
          [
            _cwCel(b.code),
            Cel(userById(b.userId)?.name ?? '—'),
            Cel.money(b.price),
            Cel('', w: (_) => Botao.ghost('Confirmar', sm: true, full: false, onTap: () => confirmPix(b.id, 'Administrador'))),
          ],
      ],
      note: (_) => const Text('Confira o recebimento no app do seu banco e toque em Confirmar.'),
    ),
    Painel(
      id: 'cars',
      title: 'Veículos cadastrados · Carros',
      tag: '${cars.length}',
      cols: const [Col('Placa'), Col('Modelo'), Col('Tipo'), Col('Cor'), Col('Proprietário')],
      empty: 'Nenhum carro cadastrado.',
      rows: cars,
    ),
    Painel(
      id: 'motos',
      title: 'Veículos cadastrados · Motos',
      tag: '${motos.length}',
      cols: const [Col('Placa'), Col('Modelo'), Col('Tipo'), Col('Cor'), Col('Proprietário')],
      empty: 'Nenhuma moto cadastrada.',
      rows: motos,
    ),
    Painel(
      id: 'sem',
      title: 'Lucros semanais',
      subTexto: 'últimas 6 semanas',
      cols: const [Col('Semana'), Col('Lavagens', true), Col('Receita', true), Col('vs. anterior', true)],
      rows: [
        for (var i = 0; i < a.weeks.length; i++)
          () {
            final w = a.weeks[i], prev = i > 0 ? a.weeks[i - 1] : null;
            var vs = '—';
            int? p;
            if (prev != null && prev.rev > 0) {
              p = ((w.rev - prev.rev) / prev.rev * 100).round();
              vs = p >= 0 ? '▲ +$p%' : '▼ $p%';
            }
            final sem = '${brDate(w.a).substring(0, 5)} – ${brDate(w.z).substring(0, 5)}';
            return [
              Cel(
                i == 5 ? '$sem atual' : sem,
                w: (_) => Wrap(
                  spacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [Text(sem), if (i == 5) const Etiqueta('atual')],
                ),
              ),
              Cel.num(w.n),
              Cel.money(w.rev, negrito: true),
              Cel(
                vs,
                w: (context) => Text(
                  vs,
                  style: TextStyle(
                    color: p == null ? null : (p >= 0 ? context.c.ok : context.c.bad),
                    fontWeight: p == null ? null : FontWeight.w700,
                  ),
                ),
              ),
            ];
          }(),
      ],
      note: (_) => const Text('Receita bruta de serviços concluídos (sem custos operacionais).'),
    ),
    Painel(
      id: 'tipos',
      title: 'Lavagens mais solicitadas',
      subTexto: 'top 8 de ${servicos.length} serviços',
      cols: const [Col('#'), Col('Tipo de lavagem'), Col('Pedidos', true), Col('Porcentagem', true), Col('')],
      rows: [
        for (var i = 0; i < a.types.length && i < 8; i++)
          [
            Cel.num(i + 1),
            Cel(a.types[i].$1.name, negrito: true),
            Cel.num(a.types[i].$2),
            Cel.pct0(a.types[i].$2, a.total),
            Cel('', w: (_) => SizedBox(width: 110, child: Barra(a.types[i].$2 / maxT))),
          ],
      ],
    ),
    Painel(
      id: 'ocup',
      title: 'Ocupação por unidade · hoje',
      subTexto: '${slots.length} horários por unidade',
      cols: const [Col('Unidade'), Col('Agendados', true), Col('Livres', true), Col('Ocupação')],
      rows: [
        for (final u in a.units)
          () {
            final p = (u.n / slots.length * 100).round();
            return [
              Cel(u.id, negrito: true),
              Cel.num(u.n),
              Cel.num(u.free),
              Cel(
                '$p%',
                xls: XlsNum.pct(p / 100),
                w: (context) => SizedBox(
                  width: 150,
                  child: Row(
                    children: [
                      Expanded(child: Barra(p / 100)),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 34,
                        child: Text('$p%', textAlign: TextAlign.right, style: muted(context)),
                      ),
                    ],
                  ),
                ),
              ),
            ];
          }(),
      ],
    ),
    Painel(
      id: 'pag',
      title: 'Formas de pagamento',
      subTexto: 'Pix e Pagar no local',
      cols: const [Col('Forma'), Col('Pedidos', true), Col('Valor', true), Col('Porcentagem', true)],
      rows: [
        for (final p in a.pays) [Cel(p.name, negrito: true), Cel.num(p.n), Cel.money(p.rev), Cel.pct0(p.n, totPay)],
      ],
    ),
  ];
}

/// Planilha completa dos agendamentos (todos os filtrados, não só os visíveis).
List<List<Object?>> bookingsRows() => [
  [
    'Código',
    'Data',
    'Hora',
    'Cliente (nome civil)',
    'Nome social',
    'Celular',
    'E-mail',
    'Veículo',
    'Placa',
    'Serviço',
    'Unidade',
    'Colaborador de preferência',
    'Colaborador que atendeu',
    'Pagamento',
    'Situação do pagamento',
    'Valor',
    'Status',
    'Observações do cliente',
    'Problema registrado',
  ],
  for (final b in allList())
    () {
      final v = vehById(b.vehicleId), u = userById(b.userId), sv = svcById(b.serviceId);
      return <Object?>[
        b.code,
        brDate(b.date),
        b.time,
        u?.name ?? '',
        u?.socialName ?? '',
        u?.phone ?? '',
        u?.email ?? '',
        v?.model ?? '',
        v?.plate ?? '',
        sv?.name ?? '',
        b.unit,
        b.pref.isNotEmpty ? b.pref : 'Sem preferência',
        b.staff ?? '',
        payFull(b),
        b.paid ? 'Pago' : 'A receber',
        XlsNum.money(b.price),
        b.status,
        b.obs,
        hadProblem(b) ? probText(b) : '',
      ];
    }(),
];

/* ============ indicadores (KPIs) ============ */
List<(String, String, Object?, String)> _kpis() {
  final a = adminStats(), x = adminExtra(), k = a.kpi;
  return [
    ('Faturamento Hoje', money(k.rev), XlsNum.money(k.rev), 'serviços concluídos hoje'),
    ('Veículos Atendidos', '${k.served}', k.served, 'em lavagem ou concluídos'),
    ('Concluídos', '${k.done}', k.done, 'de ${a.today.length} agendados hoje'),
    ('Eficiência', '${k.eff}%', XlsNum.pct(k.eff / 100), 'concluídos ÷ agendados'),
    ('Agendados Hoje', '${a.nHoje}', a.nHoje, 'todas as unidades'),
    ('A Receber (hoje)', money(a.recv), XlsNum.money(a.recv), 'Pix a confirmar + pagar no local'),
    ('Colaborador destaque', x.top?.n ?? '—', x.top?.n ?? '—', x.top != null ? '${x.top!.conc} lavagens concluídas' : 'ainda sem lavagens'),
    ('Agendados Amanhã', '${a.tom}', a.tom, 'para planejar a equipe'),
  ];
}

Future<void> xlsPanel(Painel p) async {
  await salvarArquivo(
    xlsxBytes([Planilha(p.id == 'all' ? 'Agendamentos' : p.title, p.planilha())]),
    'carwash-${p.id}-${todayKey()}.xlsx',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  );
  toast('Planilha Excel gerada');
}

Future<void> xlsAll() async {
  final sheets = [
    Planilha('Indicadores', [
      ['Indicador', 'Valor', 'Detalhe'],
      for (final k in _kpis()) [k.$1, k.$3, k.$4],
    ]),
    for (final p in paineis()) Planilha(p.id == 'all' ? 'Agendamentos' : p.title, p.planilha()),
  ];
  await salvarArquivo(
    xlsxBytes(sheets),
    'carwash-relatorio-completo-${todayKey()}.xlsx',
    'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
  );
  toast('Relatório completo em Excel gerado');
}

/* ============ tela ============ */
const _nav = [
  ('yard', 'Pátio'),
  ('all', 'Agendamentos'),
  ('cad', 'Clientes'),
  ('staff', 'Colaboradores'),
  ('req', 'Solicitações'),
  ('uagd', 'Por unidade'),
  ('ulucro', 'Lucros'),
  ('pmes', 'Problemas'),
  ('pag', 'Pagamentos'),
];

class TelaAdmin extends StatelessWidget {
  const TelaAdmin({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c, largo = MediaQuery.sizeOf(context).width > 900;
    final dm = D.users.any((u) => u.demo) || D.bookings.any((b) => b.demo);
    final ps = {for (final p in paineis()) p.id: p};
    final k = _kpis();
    Widget kpis(List<(String, String, Object?, String)> l, {bool k2 = false}) {
      final cols = largo ? 4 : 2;
      return LayoutBuilder(
        builder: (context, box) {
          final w = (box.maxWidth - 14 * (cols - 1)) / cols;
          return Wrap(
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final x in l)
                SizedBox(
                  width: w,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: c.surface,
                      border: Border.all(color: c.border),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: c.shadow,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          x.$1,
                          style: TextStyle(color: c.muted, fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              x.$2,
                              style: TextStyle(
                                fontSize: k2 ? 24 : 30,
                                fontWeight: FontWeight.w700,
                                letterSpacing: -.02 * (k2 ? 24 : 30),
                                color: c.text,
                                fontFeatures: const [FontFeature.tabularFigures()],
                              ),
                            ),
                          ),
                        ),
                        Text(x.$4, style: TextStyle(color: c.muted, fontSize: 11.5)),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      );
    }

    Widget grid2(List<String> ids) {
      if (!largo) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [for (final id in ids) Padding(padding: const EdgeInsets.only(top: 18), child: PainelWidget(ps[id]!))],
        );
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < ids.length; i += 2)
            Padding(
              padding: const EdgeInsets.only(top: 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: PainelWidget(ps[ids[i]]!)),
                  const SizedBox(width: 18),
                  Expanded(child: i + 1 < ids.length ? PainelWidget(ps[ids[i + 1]]!) : const SizedBox.shrink()),
                ],
              ),
            ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 18),
          child: _CabecalhoAdmin(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Voltar(onTap: exitAdmin),
                  const Eyebrow('Painel administrativo'),
                  H1('Pátio de hoje · ${brDate(todayKey())}', bottom: 0),
                  const SizedBox(height: 6),
                  const AoVivo(_Relogio()),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  Botao('Exportar tudo (Excel)', icone: 'doc', sm: true, full: false, onTap: xlsAll),
                  Botao.ghost(
                    dm ? 'Remover dados de demonstração' : 'Carregar dados de demonstração',
                    sm: true,
                    full: false,
                    onTap: () {
                      if (dm) {
                        clearDemo();
                        toast('Dados de demonstração removidos');
                      } else if (seedDemo()) {
                        toast('Dados de demonstração carregados');
                      }
                      render();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.only(bottom: 4),
          child: Row(
            children: [
              for (final n in _nav) ...[
                Pilula(
                  n.$2,
                  sel: false,
                  fontSize: 13,
                  minHeight: 36,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  onTap: () {
                    final ctx = _chave(n.$1).currentContext;
                    if (ctx != null) Scrollable.ensureVisible(ctx, duration: const Duration(milliseconds: 350), curve: Curves.easeOut);
                  },
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 18),
        Semantics(label: 'Indicadores de hoje', container: true, child: kpis(k.sublist(0, 4))),
        const SizedBox(height: 14),
        Semantics(label: 'Mais indicadores', container: true, child: kpis(k.sublist(4), k2: true)),
        const SizedBox(height: 18),
        PainelWidget(ps['yard']!),
        for (final id in ['all', 'cad', 'staff', 'req', 'uagd', 'ulucro'])
          Padding(padding: const EdgeInsets.only(top: 18), child: PainelWidget(ps[id]!)),
        grid2(['pmes', 'puni']),
        Padding(padding: const EdgeInsets.only(top: 18), child: PainelWidget(ps['prob']!)),
        grid2(['cli', 'pixw', 'cars', 'motos', 'sem', 'tipos', 'ocup', 'pag']),
        if (SB.on && SB.err != null)
          const Aviso(
            'Não foi possível falar com o servidor agora. O painel mostra os últimos dados recebidos.',
            margin: EdgeInsets.only(top: 18),
          ),
      ],
    );
  }
}

/// "atualizado às 10:42:07" — muda a cada 3 segundos.
class _Relogio extends StatefulWidget {
  const _Relogio();
  @override
  State<_Relogio> createState() => _RelogioState();
}

class _RelogioState extends State<_Relogio> {
  late final Timer _t = Timer.periodic(const Duration(seconds: 3), (_) => setState(() {}));
  @override
  void dispose() {
    _t.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final n = DateTime.now();
    return Text('Tempo real · atualizado às ${pad(n.hour)}:${pad(n.minute)}:${pad(n.second)}');
  }
}

/// Busca e filtros do painel de agendamentos.
class FiltrosAdmin extends StatefulWidget {
  const FiltrosAdmin({super.key});
  @override
  State<FiltrosAdmin> createState() => _FiltrosAdminState();
}

class _FiltrosAdminState extends State<FiltrosAdmin> {
  late final _q = TextEditingController(text: S.adm.q);
  @override
  void dispose() {
    _q.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.c;
    OutlineInputBorder borda(Color cor) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: cor, width: 1.5),
    );
    InputDecoration deco(String? hint) => InputDecoration(
      isDense: true,
      hintText: hint,
      hintStyle: TextStyle(color: c.muted),
      filled: true,
      fillColor: c.surface,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      border: borda(c.borderStrong),
      enabledBorder: borda(c.borderStrong),
      focusedBorder: borda(c.primary),
    );
    Widget sel(String valor, String todos, List<String> ops, String rotulo, ValueChanged<String> on) => Semantics(
      label: rotulo,
      child: SizedBox(
        width: double.infinity,
        child: DropdownButtonFormField<String>(
          initialValue: valor,
          isExpanded: true,
          isDense: true,
          dropdownColor: c.surface,
          borderRadius: BorderRadius.circular(10),
          style: TextStyle(color: c.text, fontSize: 14),
          decoration: deco(null),
          items: [
            DropdownMenuItem(value: '', child: Text(todos)),
            for (final o in ops)
              DropdownMenuItem(
                value: o,
                child: Text(o, overflow: TextOverflow.ellipsis),
              ),
          ],
          onChanged: (v) => on(v ?? ''),
        ),
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: c.border)),
      ),
      child: LayoutBuilder(
        builder: (context, k) {
          final busca = Semantics(
            label: 'Buscar agendamentos',
            child: TextField(
              controller: _q,
              style: TextStyle(color: c.text, fontSize: 14),
              decoration: deco('Buscar por código, cliente ou placa'),
              onChanged: (t) {
                S.adm
                  ..q = t
                  ..limit = 12;
                render();
              },
            ),
          );
          final largo = k.maxWidth >= 640;
          final filtros = [
            sel(S.adm.unit, 'Todas as unidades', [for (final u in unidades) u.id], 'Filtrar por unidade', (v) {
              S.adm
                ..unit = v
                ..limit = 12;
              render();
            }),
            sel(S.adm.status, 'Todos os status', statusesAll, 'Filtrar por status', (v) {
              S.adm
                ..status = v
                ..limit = 12;
              render();
            }),
          ];
          if (!largo) {
            return Column(children: [busca, const SizedBox(height: 10), filtros[0], const SizedBox(height: 10), filtros[1]]);
          }
          return Row(
            children: [
              Expanded(child: busca),
              const SizedBox(width: 10),
              SizedBox(width: 210, child: filtros[0]),
              const SizedBox(width: 10),
              SizedBox(width: 190, child: filtros[1]),
            ],
          );
        },
      ),
    );
  }
}

/// Seletor de status colorido (.stsel) com o problema registrado embaixo.
class SeletorStatus extends StatelessWidget {
  final Agendamento b;
  final List<String> opcoes;
  const SeletorStatus(this.b, this.opcoes, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c, cor = c.st(stCls(b.status)), v = vehById(b.vehicleId);
    final ops = opcoes.contains(b.status) ? opcoes : [...opcoes, b.status];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          label: 'Status de ${b.code}${v != null ? ' (${v.plate})' : ''}',
          child: Container(
            height: 36,
            padding: const EdgeInsets.only(left: 8, right: 4),
            decoration: BoxDecoration(
              color: c.surface,
              border: Border.all(color: cor, width: 1.5),
              borderRadius: BorderRadius.circular(10),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: b.status,
                isDense: true,
                dropdownColor: c.surface,
                borderRadius: BorderRadius.circular(10),
                iconEnabledColor: cor,
                style: TextStyle(color: cor, fontWeight: FontWeight.w700, fontSize: 13),
                selectedItemBuilder: (_) => [
                  for (final o in ops)
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(o, style: TextStyle(color: cor)),
                    ),
                ],
                items: [
                  for (final o in ops)
                    DropdownMenuItem(
                      value: o,
                      child: Text(o, style: TextStyle(color: c.text)),
                    ),
                ],
                onChanged: (novo) {
                  if (novo == null || novo == b.status) return;
                  setStatus(b, novo, '', 'Administrador');
                  save();
                  render();
                },
              ),
            ),
          ),
        ),
        if (b.status == 'Com Problema' && (b.problem ?? '').isNotEmpty)
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 220),
            child: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                '⚠ ${b.problem}',
                style: TextStyle(color: c.bad, fontWeight: FontWeight.w600, fontSize: 13),
              ),
            ),
          ),
      ],
    );
  }
}

/// Um painel do admin (.panel): cabeçalho com título e "Exportar Excel", tabela e nota.
class PainelWidget extends StatelessWidget {
  final Painel p;
  const PainelWidget(this.p, {super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    return Container(
      key: _chave(p.id),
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
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: c.border)),
            ),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 10,
              runSpacing: 8,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    p.title,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, letterSpacing: -.16, color: c.text),
                  ),
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    if (p.subTexto != null) Text(p.subTexto!, style: muted(context)),
                    if (p.tag != null) Etiqueta(p.tag!),
                    Tooltip(
                      message: 'Exportar ${p.title} para Excel',
                      child: Botao.ghost('Exportar Excel', icone: 'doc', sm: true, full: false, onTap: () => xlsPanel(p)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (p.topo != null) p.topo!(context),
          _Tabela(p),
          if (p.note != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: c.border)),
              ),
              child: DefaultTextStyle.merge(
                style: TextStyle(fontSize: 12, color: c.muted),
                child: p.note!(context),
              ),
            ),
        ],
      ),
    );
  }
}

class _Tabela extends StatelessWidget {
  final Painel p;
  const _Tabela(this.p);
  @override
  Widget build(BuildContext context) {
    final c = context.c, n = p.cols.length;
    EdgeInsets pad(int i, {bool th = false}) => EdgeInsets.fromLTRB(i == 0 ? 16 : 10, th ? 10 : 11, i == n - 1 ? 16 : 10, th ? 10 : 11);
    final cabecalho = TableRow(
      decoration: BoxDecoration(color: c.surface2),
      children: [
        for (var i = 0; i < n; i++)
          Padding(
            padding: pad(i, th: true),
            child: Text(
              p.cols[i].t.toUpperCase(),
              softWrap: false,
              textAlign: p.cols[i].n ? TextAlign.right : TextAlign.left,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: .55, color: c.muted),
            ),
          ),
      ],
    );
    final linhas = <TableRow>[
      cabecalho,
      for (final r in p.rows)
        TableRow(
          decoration: BoxDecoration(
            border: Border(top: BorderSide(color: c.border)),
          ),
          children: [
            for (var i = 0; i < n; i++)
              Padding(
                padding: pad(i),
                child: DefaultTextStyle.merge(
                  style: TextStyle(fontSize: 13.5, color: c.text, fontWeight: i < r.length && r[i].negrito ? FontWeight.w700 : null),
                  child: Align(
                    alignment: p.cols[i].n ? Alignment.centerRight : Alignment.centerLeft,
                    child: i >= r.length
                        ? const SizedBox.shrink()
                        : ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: r[i].quebra ? (r[i].largura ?? 120) : 600,
                              minWidth: r[i].quebra ? 96 : 0,
                            ),
                            child: r[i].w != null
                                ? r[i].w!(context)
                                : Text(r[i].texto, softWrap: r[i].quebra, textAlign: p.cols[i].n ? TextAlign.right : TextAlign.left),
                          ),
                  ),
                ),
              ),
          ],
        ),
    ];
    return LayoutBuilder(
      builder: (context, k) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: ConstrainedBox(
                constraints: BoxConstraints(minWidth: k.maxWidth),
                child: Table(
                  defaultColumnWidth: const IntrinsicColumnWidth(flex: 1),
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  children: linhas,
                ),
              ),
            ),
            if (p.rows.isEmpty && p.empty.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 28),
                decoration: BoxDecoration(
                  border: Border(top: BorderSide(color: c.border)),
                ),
                child: Text(
                  p.empty,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.muted, fontSize: 13.5),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Cabeçalho do painel: título e "Tempo real" à esquerda, botões à direita (um embaixo do outro no celular).
class _CabecalhoAdmin extends StatelessWidget {
  final List<Widget> children;
  const _CabecalhoAdmin({required this.children});
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, k) => k.maxWidth >= 760
        ? Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(child: children[0]),
              const SizedBox(width: 12),
              children[1],
            ],
          )
        : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [children[0], const SizedBox(height: 12), children[1]]),
  );
}
