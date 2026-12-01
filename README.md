# Carwash

**Qualidade e Brilho Impecável para o seu Veículo**

Aplicativo Android e site para agendar lavagem de carros e motos nas unidades FMU de São Paulo.
Trabalho escolar feito em **Flutter** (linguagem Dart): o mesmo código gera o app Android e o site.
O visual, as telas e as regras são os mesmos da primeira versão (HTML, CSS e JavaScript), que continua no histórico do Git.

## Ver o app

- **Site (GitHub Pages):** https://labdogui.github.io/Carwash-Alpha/ (publicado sozinho pelo GitHub Actions a cada envio no branch `main`)
- **APK do Android:** aba **Actions** do GitHub > última execução do *Flutter* > arquivo **carwash-android** (baixe, descompacte e instale o `app-release.apk`)
- **Código-fonte:** este repositório (há um link no rodapé da tela de login)
- **Apresentação com todas as telas:** [docs/Carwash_Prototipo_Site_e_App.pdf](docs/Carwash_Prototipo_Site_e_App.pdf)

### Instalar no Android

- **App nativo:** baixe o APK (acima) no celular e abra. O Android pede para permitir "instalar apps desta fonte".
- **Pelo site:** abra o site no Chrome do celular e toque em **Instalar aplicativo no celular** (ou nos três pontinhos > **Instalar app**). Depois de aberto uma vez, funciona também sem internet, exceto mapa, fotos e tour 360°.

## Rodar no computador

1. Instale o Flutter (versão 3.50 ou mais nova): https://docs.flutter.dev/get-started/install
2. No terminal, dentro da pasta do projeto:

```bash
flutter pub get
```

```bash
flutter run -d chrome
```

Para rodar no celular Android ligado no USB (com a depuração USB ativada), use `flutter run`. Para gerar o APK:

```bash
flutter build apk --release
```

Para usar só os dados do aparelho, sem o banco na nuvem (bom para testar e apresentar sem internet):

```bash
flutter run -d chrome --dart-define=SUPABASE_URL=
```

Testes automáticos (regras, Pix, PDF, Excel, sincronização com o Supabase e telas):

```bash
flutter test
```

## O que o app faz

| Área | Funções |
|---|---|
| Cliente | Cadastro com nome social e aceite das regras de uso, veículos com placa Mercosul, agendamento (serviço, unidade no mapa ou na lista, dia e horário), "Nossas unidades" com mapa, fotos da região, tour 360° e "Como chegar", preferência de colaborador, pagamento por Pix ou no local, comprovante em PDF, "Meus agendamentos" com status ao vivo, cancelar, reagendar, estorno, reclamação e Fale conosco |
| Colaborador | Entra escolhendo o nome, busca a lavagem pelo código e atualiza o andamento (Iniciando, Em Lavagem, Com Problema, Concluído) |
| Administrador | Indicadores do dia, pátio em tempo real, agendamentos, clientes, colaboradores, solicitações, lucros e agendamentos por unidade, problemas por mês e por unidade, formas de pagamento e exportação para Excel (.xlsx) |

## Tecnologias e arquitetura

| Item | O que usamos |
|---|---|
| Linguagem e framework | Dart + Flutter 3.50 (um código só para Android e web) |
| Tipo de app | App Android nativo + site (PWA instalável, funciona sem internet) |
| Banco de dados (aparelho) | `shared_preferences` (no site, fica no navegador) |
| Banco de dados (nuvem) | Supabase (PostgreSQL gratuito), **ligado** ao projeto "Carwash" pelas chaves em `lib/config.dart` |
| Servidor próprio | Não há: as regras rodam no app; o Supabase guarda os dados e confere as permissões |
| Hospedagem | GitHub Pages, publicado pelo GitHub Actions |
| Mapas e tour | flutter_map + OpenStreetMap, Google Street View e Pannellum |
| PDF, Excel e Pix | Gerados pelo próprio app, sem bibliotecas (o QR Code usa o `qr_flutter`) |

Detalhes em [docs/ARQUITETURA.md](docs/ARQUITETURA.md) e [docs/BANCO-DE-DADOS.md](docs/BANCO-DE-DADOS.md). O esquema SQL do Supabase está em [docs/banco-de-dados.sql](docs/banco-de-dados.sql).

## Senhas de demonstração

Valem no modo só local (`--dart-define=SUPABASE_URL=`). Com o Supabase ligado, a equipe entra com as senhas criadas no Supabase (ver [docs/BANCO-DE-DADOS.md](docs/BANCO-DE-DADOS.md)).

| Acesso | Senha |
|---|---|
| Administrador | `Admin@2026` |
| Colaboradores | nome + `@2026` (ex.: `Eziel@2026`, `Guilherme@2026`, `Murilo@2026`, `Eduarda@2026`, `Lucas@2026`) |

No painel admin, o botão "Carregar dados de demonstração" preenche o sistema com clientes e agendamentos de exemplo (só no modo local).

## Estrutura

```
pubspec.yaml            nome do app, versão, bibliotecas, imagens e fontes
lib/                    o app (um arquivo por assunto — veja o LEIA-ME.txt)
  main.dart             inicia o app e desenha a página (cabeçalho, tela, rodapé)
  config.dart           serviços, preços, unidades (endereço, mapa, fotos, 360°), horários, colaboradores, senhas, Supabase e Pix
  telas/                uma tela por arquivo: login, cadastro, início, veículos, serviços, unidades, horário,
                        pagamento, confirmação, meus agendamentos, colaborador e painel admin
test/                   testes automáticos
assets/                 logotipos, ícones e fontes (Inter e JetBrains Mono, licença em assets/fonts/OFL.txt)
android/                projeto Android (nome, ícone, permissões)
web/                    página do site, manifesto do PWA e service worker (sw.js)
docs/                   apresentação em PDF, arquitetura e banco de dados
.github/workflows/      GitHub Actions: testes, APK e publicação do site
LEIA-ME.txt             explicação completa da estrutura
```

## Observações

- **Banco na nuvem ligado:** com as chaves do Supabase em `lib/config.dart`, todos os aparelhos compartilham os dados. Sem elas (ou com `--dart-define=SUPABASE_URL=`), os dados ficam só no aparelho.
- O Pix está em modo demonstração (chave fictícia). Para usar uma chave real, edite `pixKey`, `pixName` e `pixCity` em `lib/config.dart`.
- **Unidades:** endereço, posição no mapa, fotos e foto 360° de cada unidade ficam em `unidades`, em `lib/config.dart`. Sem fotos próprias, o app mostra fotos de lugares conhecidos perto da unidade (Wikipédia/Wikimedia Commons); sem foto 360°, o tour usa o Google Street View do endereço. O mapa, as fotos e o tour precisam de internet; sem conexão, o app mostra um aviso e o resto continua funcionando.
- Mapa: OpenStreetMap (© colaboradores do OpenStreetMap). QR Code: `qr_flutter`. Fontes: Inter e JetBrains Mono (SIL Open Font License).
