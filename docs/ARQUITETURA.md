# Arquitetura do Carwash

Este documento descreve **como o Carwash é feito** na versão Flutter. A primeira versão (HTML, CSS e JavaScript puro) está no histórico do Git; a versão Flutter mantém as mesmas telas, o mesmo visual (cores, fontes, ícones, logotipos) e as mesmas regras, com os mesmos nomes de dados.

## Resumo das tecnologias

| Item | O que usamos | Situação |
|---|---|---|
| Linguagem | Dart 3.14 | Em uso |
| Framework | Flutter 3.50 (Material UI só como base; o visual é próprio) | Em uso |
| Tipo de app | App Android nativo + site (PWA instalável) a partir do mesmo código | Em uso |
| Banco de dados (aparelho) | `shared_preferences` (chave `carwash.v1`, ou `carwash.sb1` com a nuvem ligada) | Em uso |
| Banco de dados (nuvem) | Supabase (PostgreSQL gerenciado, plano gratuito), via `lib/banco_supabase.dart` | **Ligado** ao projeto "Carwash" |
| Servidor próprio (back-end) | Não existe. As regras rodam no app; o Supabase guarda os dados e aplica as regras de acesso (RLS) | Em uso |
| Hospedagem do site | GitHub Pages, publicado pelo GitHub Actions | Em uso |
| Offline (site) | Service worker próprio (`web/sw.js`), "rede primeiro, cache como reserva" | Em uso |
| Mapas | `flutter_map` + OpenStreetMap | Em uso |
| Tour 360° | Google Street View (ou foto 360° no Pannellum), em iframe (web) ou WebView (Android) | Em uso |
| Fotos da região | APIs abertas da Wikipédia e do Wikimedia Commons | Em uso |
| Pix | Código "Copia e Cola" no padrão BR Code do Banco Central, com CRC16 | Em uso (modo demonstração) |
| QR Code | `qr_flutter` | Em uso |
| PDF e Excel | Gerados no próprio app, sem bibliotecas | Em uso |
| Fontes | Inter e JetBrains Mono, incluídas no app (licença SIL OFL) | Em uso |
| Testes | `flutter test`: regras, Pix, PDF, Excel, sincronização com Supabase simulado e telas | Em uso |
| Integração contínua | GitHub Actions: análise, testes, APK e site | Em uso |

## Visão geral

```
┌──────────────────────────── App Android  ou  site (PWA) ─────────────────────────────┐
│                                                                                     │
│  main.dart ── Raiz: Cabecalho + tela atual (S.screen) + Rodape                       │
│                                                                                     │
│   Telas (lib/telas/)        Regras de negócio            Dados                      │
│   ─────────────────         ─────────────────            ─────                      │
│   tela_login, cadastro      regras_de_negocio            banco_local.dart ─► aparelho│
│   tela_inicio, veiculos     validacoes                   (D e S)          (shared_  │
│   tela_servicos, unidades   pix, comprovante_pdf                           prefs)   │
│   tela_horario, pagamento   exportar_excel               banco_supabase ─► Supabase  │
│   tela_confirmacao          painel_admin                 modelos.dart                │
│   tela_colaborador, admin   config.dart (serviços, unidades, senhas, Pix)            │
│                                                                                     │
│   navegacao.dart (go, render, toast)  ◄──  eventos.dart / janelas.dart (toques)       │
│                                                                                     │
│   web/sw.js (só no site) ──► cache dos arquivos para abrir sem internet              │
└─────────────────────────────────────────────────────────────────────────────────────┘
        │ só quando a tela precisa
        ▼
  Internet: Supabase, OpenStreetMap, Wikipédia/Commons, Street View
```

## Como o app funciona por dentro

O modelo é o mesmo da versão web, para facilitar a comparação:

1. **Uma tela de cada vez.** `S.screen` diz qual tela está aberta (`login`, `home`, `garage`, `services`, `unit`, `time`, `checkout`, `pix`, `confirm`, `mybookings`, `staff`, `admin`...). `main.dart` escolhe o widget da tela e desenha cabeçalho, tela e rodapé, centralizados com a mesma largura do site (460 px no celular, 700 px no computador, 1240 px no painel admin).
2. **Estado.** Dois objetos globais mandam em tudo:
   - `D` (`lib/banco_local.dart`): os dados que persistem (`users`, `vehicles`, `bookings`, `holds`, `requests`), com as classes de `lib/modelos.dart`.
   - `S` (mesmo arquivo): o estado da tela (tela aberta, usuário logado, rascunho do agendamento). Não é salvo.
3. **Fluxo de uma ação:** toque → a ação altera `D` e/ou `S` → `save()` grava no aparelho (e agenda o envio ao Supabase) → `render()` (em `navegacao.dart`) avisa o Flutter, que redesenha a tela. `go('tela')` troca de tela e volta ao topo.
4. **Voltar do Android:** cada tela sabe para onde volta (`destinoVoltar()`), igual ao botão "Voltar" do topo.
5. **Papéis de acesso.** Cliente, colaborador e administrador. Com o Supabase ligado, todos entram com e-mail e senha do Supabase e o papel vem de `profiles.role`; no modo só local, a equipe usa as senhas de `lib/config.dart`.
6. **Conflito de horário.** Ao escolher o horário, o app cria uma reserva temporária (`holds`) de 15 minutos. `createBooking` confere de novo antes de gravar e, na nuvem, o índice único do banco recusa horário duplicado.
7. **Ciclo de status da lavagem:** `Aguardando → Iniciando → Em Lavagem → Concluído`, com `Com Problema` e `Cancelado` como desvios. Cada mudança entra no histórico (`log`) do agendamento.
8. **Atualização automática:** a cada 10 s o app envia o que mudou e traz as novidades do Supabase (status ao vivo, pátio do admin, horários ocupados). No site, a cada 3 s ele percebe mudanças feitas em outra aba.

## Organização das pastas

```
lib/                  o app (um arquivo por assunto; lista completa no LEIA-ME.txt)
lib/telas/            uma tela por arquivo
test/                 testes automáticos
assets/               imagens e fontes
android/              projeto Android (nome, ícone, permissões, tela de abertura)
web/                  index.html, manifest.json, sw.js e flutter_bootstrap.js do site
docs/                 documentação, SQL do Supabase e apresentação em PDF
.github/workflows/    GitHub Actions
```

## Segurança: o que existe e o que falta

| Tema | Modo só local | Modo nuvem (Supabase, padrão) |
|---|---|---|
| Senha do cliente | Hash SHA-256 (e-mail + texto fixo + senha), sem sal por usuário | Supabase Auth (hash seguro, limite de tentativas) |
| Colaborador e admin | Senhas escritas em `lib/config.dart`, visíveis a quem abrir o código | Usuários do Supabase, com papel em `profiles.role` |
| Sessão da equipe | Some ao fechar o app | Some ao fechar o app (só fica na memória) |
| Quem vê o quê | Tudo no aparelho | Regras de acesso por linha (RLS) no banco |
| Cartão | Só bandeira e final | Só bandeira e final |
| Chave no código | Não há | Só a chave pública (*publishable*). A `service_role` nunca entra no repositório |
| Pix | Simulado | O cliente ainda marca o pagamento; com Pix real, confirmar por webhook |

## Próximos passos

1. **Pix real**, trocando a chave fictícia em `lib/config.dart` e confirmando o pagamento no servidor.
2. **Notificações** no celular quando o status da lavagem mudar (hoje o cliente vê ao abrir ou em até 10 segundos).
3. **Assinatura própria do APK** (hoje o APK do GitHub Actions é assinado com a chave de depuração) e publicação na Play Store.
4. **iPhone:** o código já é compatível; falta criar a pasta `ios/` (`flutter create --platforms ios .`) e compilar num Mac.
