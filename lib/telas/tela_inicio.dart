// Carwash — lib/telas/tela_inicio.dart
// TELA 02 — Início do cliente: Meus agendamentos, novo agendamento, veículos e unidades.
import 'package:material_ui/material_ui.dart';

import '../banco_local.dart';
import '../eventos.dart';
import '../interface.dart';
import '../navegacao.dart';
import '../regras_de_negocio.dart';
import '../tema.dart';
import '../utilidades.dart';

class TelaInicio extends StatelessWidget {
  const TelaInicio({super.key});
  @override
  Widget build(BuildContext context) {
    final c = context.c;
    final ativos = D.bookings.where((b) => b.userId == S.userId && !['Concluído', 'Cancelado'].contains(b.status)).length;
    Widget card(String ico, String titulo, String desc, VoidCallback onTap, [String? selo]) => Opcao(
      hub: true,
      chev: true,
      icone: ico,
      titulo: titulo,
      descricao: desc,
      onTap: onTap,
      margin: const EdgeInsets.only(top: 12),
      fim: [if (selo != null) Etiqueta(selo, cor: c.primaryInk, fundo: c.primary)],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        H1('Olá, ${firstName(dispName(S.user))}!'),
        const Sub('O que você quer fazer agora?', bottom: 6),
        card(
          'cal',
          'Meus agendamentos',
          'Acompanhe ao vivo, cancele, reagende ou fale conosco',
          () => go('mybookings'),
          ativos > 0 ? '$ativos ${ativos > 1 ? 'ativos' : 'ativo'}' : null,
        ),
        card('drop', 'Realizar um agendamento', 'Escolha veículo, serviço, unidade e horário', startBooking),
        card('car', 'Cadastro de veículos', 'Veja, adicione ou remova seus carros e motos', () => go('vehicles')),
        card('pin', 'Nossas unidades', 'Mapa, fotos e tour 360° de cada unidade', openUnits),
      ],
    );
  }
}
