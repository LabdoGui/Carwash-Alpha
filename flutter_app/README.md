# Carwash — app Flutter

Versão em Flutter do Carwash (agendamento de lavagem de carros e motos nas unidades FMU de São Paulo).
Usa o **mesmo banco do site** (Supabase: PostgreSQL + login), então clientes, agendamentos e equipe são compartilhados
entre o site e o app. O esquema do banco está em [`../docs/banco-de-dados.sql`](../docs/banco-de-dados.sql).

## O que já tem

| Área | Funções |
|---|---|
| Cliente | Cadastro com nome social e aceite das regras, login, veículos (placa Mercosul), agendar em 5 passos (veículo, serviço, unidade, dia e horário, pagamento), horário reservado por 15 minutos, Pix Copia e Cola com QR Code (modo demonstração) ou pagar no local, código com QR, andamento ao vivo, cancelar, reagendar, estorno do Pix pago, reclamação, unidades com "Como chegar" |
| Colaborador | Entra escolhendo o nome, busca a lavagem pelo código ou pela lista de hoje, atualiza o andamento (Iniciando, Em Lavagem, Com Problema, Concluído), confirma Pix |
| Administrador | Indicadores (hoje, em andamento, problemas, recebido no mês, a receber), agendamentos por unidade e status, busca por código/cliente/placa, clientes, solicitações |
| Geral | Tema claro e escuro, mesmas regras de validação e mesmo Pix do site |

**Ainda não tem (o site tem):** mapa dentro do app, fotos e tour 360° das unidades, comprovante em PDF, planilha Excel do admin, pagamento com cartão (visual).

## Como rodar

Precisa do [Flutter](https://docs.flutter.dev/get-started/install) (testado com a 3.50.1).

```bash
cd flutter_app
flutter pub get
flutter run -d chrome        # no navegador
flutter run                  # no celular ou emulador Android
flutter test                 # 32 testes
flutter build apk --release  # gera build/app/outputs/flutter-apk/app-release.apk
```

Para usar outro projeto do Supabase sem editar o código:

```bash
flutter run --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_KEY=sb_publishable_...
```

A chave é a **pública** (publishable). Nunca coloque a `service_role` no app.

## APK pelo GitHub

O arquivo `.github/workflows/flutter.yml` roda análise e testes a cada envio e gera o APK. Baixe em
**Actions → última execução → Artifacts → carwash-android-apk**. O APK sai assinado com a chave de depuração:
serve para instalar no seu celular (ative "instalar apps desconhecidos"), mas **não** para a Play Store.
Para publicar na loja é preciso criar uma chave própria ([guia](https://docs.flutter.dev/deployment/android#sign-the-app)).

## Estrutura

```
lib/
  main.dart, app.dart        início, rotas e acesso por papel (cliente, colaborador, admin)
  core/                      configuração, tema, validações, Pix, formatação, regras de uso
  data/                      modelos, acesso ao banco (Supabase), login, regras de status
  state/                     login, dados em memória, rascunho do agendamento, tema
  features/                  telas: auth, home, vehicles, booking, bookings, units, staff, admin
  widgets/                   peças reutilizadas
test/                        testes de unidade e de tela (com um banco em memória)
```

## Segurança

As regras de acesso ficam no **banco** (RLS), não no app: um cliente não consegue ver dados de outro nem mudar o
preço ou concluir a própria lavagem, mesmo com um app alterado. O app só guarda a chave pública.
