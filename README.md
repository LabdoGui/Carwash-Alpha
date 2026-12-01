# Carwash

**Qualidade e Brilho Impecável para o seu Veículo**

Aplicativo Android e site para agendar lavagem de carros e motos nas unidades FMU de São Paulo.
Trabalho escolar feito em **Flutter** (linguagem Dart): o mesmo código gera o app Android e o site.
O visual, as telas e as regras são os mesmos da primeira versão (HTML, CSS e JavaScript), que continua no histórico do Git.

> O código atual fica no branch **`main`** (o que o GitHub abre por padrão). Se a página mostrar pastas como `js/`, `css/` ou `icons/`, você está olhando um branch antigo: troque para `main` no seletor de branches.

## Ver o app

- **Site (GitHub Pages):** https://labdogui.github.io/Carwash-Alpha/ (publicado sozinho pelo GitHub Actions a cada envio no branch `main`)
- **APK do Android:** aba **Actions** do GitHub > última execução do *Flutter* que terminou com ✓ > no fim da página, em *Artifacts*, arquivo **carwash-android** (baixe, descompacte e instale o `app-release.apk`). É preciso estar logado no GitHub, e cada arquivo fica disponível por 90 dias (cada envio no `main` gera um novo)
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

## Contas e senhas de demonstração

O app tem três tipos de acesso. O **cliente** entra pelos campos E-mail e Senha da tela de login. O **administrador** e os **colaboradores** entram pelos botões com cadeado no fim da tela de login (**Admin** e **Colaborador**).

O site publicado e o APK usam o **banco na nuvem (Supabase)**. O **modo só local** guarda tudo no próprio aparelho: é o app rodado com `--dart-define=SUPABASE_URL=`, bom para apresentar sem internet.

### Cliente de demonstração (pronto para usar)

| | |
|---|---|
| **Onde entrar** | Tela de login: toque em **Usar a conta de demonstração** (preenche e entra sozinho) ou digite os dados abaixo |
| **E-mail** | `demo@carwash.app` |
| **Senha** | `Demo@2026` |
| **Nome no app** | Cliente Demonstração · celular (11) 99999-2026 |
| **Já vem com** | Um carro cadastrado: **Onix** prata, hatch, placa **DEM2A26** |
| **O que dá para fazer** | Agendar uma lavagem (serviço, unidade, dia e horário), pagar por Pix (simulado) ou no local, baixar o comprovante em PDF, acompanhar em "Meus agendamentos", reagendar, cancelar, pedir estorno, reclamar e usar o Fale conosco |
| **Onde funciona** | Site publicado, APK e modo só local |

Para testar com outro cliente, toque em **Criar Conta** e use um e-mail `@gmail.com` ou `@outlook.com` (pode ser inventado: não é preciso confirmar o e-mail) e uma senha forte (8 caracteres, com maiúscula, minúscula, número e símbolo, ex.: `Teste@2026`). A conta já entra na hora.

### Administrador

| | |
|---|---|
| **Onde entrar** | Botão **Admin** (cadeado) na tela de login |
| **Senha no modo só local** | `Admin@2026` |
| **Na nuvem (site publicado e APK)** | Conta `admin@carwash.app` no Supabase (o app usa esse e-mail sozinho; você só digita a senha). A senha **não fica no repositório**, para ninguém de fora entrar no painel e ver os dados dos clientes: peça ao responsável pelo projeto |
| **O que dá para fazer** | Ver os indicadores do dia, o pátio em tempo real e todos os agendamentos; mudar o status de qualquer lavagem; confirmar Pix; responder solicitações; ver clientes, colaboradores, lucros e problemas por unidade e por mês; exportar tudo para Excel; carregar/remover dados de demonstração (só no modo local) |

### Colaboradores

Entram pelo botão **Colaborador** (cadeado): escolhem o próprio nome na lista e digitam a senha. No site publicado e no APK, a senha é a da conta no Supabase, que fica com o responsável pelo projeto (não está no repositório).

| Colaborador | Senha no modo só local | Conta na nuvem (Supabase) |
|---|---|---|
| Eziel | `Eziel@2026` | `eziel@carwash.app` (criada; senha com o responsável) |
| Guilherme | `Guilherme@2026` | `guilherme@carwash.app` (criada; senha com o responsável) |
| Murilo | `Murilo@2026` | `murilo@carwash.app` (criada; senha com o responsável) |
| Eduarda | `Eduarda@2026` | `eduarda@carwash.app` (criada; senha com o responsável) |
| Lucas | `Lucas@2026` | `lucas@carwash.app` (criada; senha com o responsável) |

**O que dá para fazer:** digitar o código da lavagem (ex.: `CW-AB12C`, que o cliente recebe na confirmação), ver o pedido e os contatos do cliente, ligar ou abrir o WhatsApp dele, mudar o andamento (Iniciando → Em Lavagem → Concluído, ou Com Problema com a descrição), confirmar o Pix e baixar o comprovante.

### Clientes de exemplo (só no modo só local)

No painel do administrador, o botão **Carregar dados de demonstração** cria 10 clientes com veículos, cerca de 40 dias de agendamentos, problemas e solicitações. Todos entram com a senha **`Demo@2026`**:

| Cliente | E-mail |
|---|---|
| Ana Lima | `ana.lima.demo@gmail.com` |
| Bruno Carvalho (nome social: Bruna Carvalho) | `bruno.carvalho.demo@gmail.com` |
| Camila Rocha | `camila.rocha.demo@outlook.com` |
| Diego Martins | `diego.martins.demo@gmail.com` |
| Eduarda Nunes | `eduarda.nunes.demo@gmail.com` |
| Felipe Araújo | `felipe.araujo.demo@outlook.com` |
| Gabriela Souza (nome social: Gabriel Souza) | `gabriela.souza.demo@gmail.com` |
| Henrique Faria | `henrique.faria.demo@gmail.com` |
| Isabela Duarte | `isabela.duarte.demo@outlook.com` |
| João Pedro Alves | `joao.pedro.alves.demo@gmail.com` |

Os códigos dessas lavagens começam com `CW-D` (ex.: `CW-D0001`) e servem para testar a área do colaborador. O botão **Remover dados de demonstração** apaga só esses dados de exemplo.

## Estrutura

```
pubspec.yaml            nome do app, versão, bibliotecas, imagens e fontes
lib/                    o app (um arquivo por assunto — veja o LEIA-ME.txt)
  main.dart             inicia o app e desenha a página (cabeçalho, tela, rodapé)
  config.dart           serviços, preços, unidades (endereço, mapa, fotos, 360°), horários, colaboradores, senhas, Supabase e Pix
  telas/                uma tela por arquivo: login, cadastro, início, veículos, serviços, unidades, horário,
                        pagamento, confirmação, meus agendamentos, colaborador e painel admin
test/                   testes automáticos
assets/img/             logotipos usados no app (claro/escuro) e no comprovante em PDF
assets/fonts/           fontes Inter e JetBrains Mono (licença em assets/fonts/OFL.txt)
assets/logo/            logotipo em PNG, para slides e documentos
android/                projeto Android (nome, ícone, tela de abertura, permissões)
web/                    página do site, ícones, manifesto do PWA e service worker (sw.js)
docs/                   apresentação em PDF, arquitetura, banco de dados e os SQL do Supabase
.github/workflows/      GitHub Actions: testes, APK e publicação do site
LEIA-ME.txt             explicação completa da estrutura
```

## Observações

- **Banco na nuvem ligado:** com as chaves do Supabase em `lib/config.dart`, todos os aparelhos compartilham os dados. Sem elas (ou com `--dart-define=SUPABASE_URL=`), os dados ficam só no aparelho.
- O Pix está em modo demonstração (chave fictícia). Para usar uma chave real, edite `pixKey`, `pixName` e `pixCity` em `lib/config.dart`.
- **Unidades:** endereço, posição no mapa, fotos e foto 360° de cada unidade ficam em `unidades`, em `lib/config.dart`. Sem fotos próprias, o app mostra fotos de lugares conhecidos perto da unidade (Wikipédia/Wikimedia Commons); sem foto 360°, o tour usa o Google Street View do endereço. O mapa, as fotos e o tour precisam de internet; sem conexão, o app mostra um aviso e o resto continua funcionando.
- Mapa: OpenStreetMap (© colaboradores do OpenStreetMap). QR Code: `qr_flutter`. Fontes: Inter e JetBrains Mono (SIL Open Font License).
