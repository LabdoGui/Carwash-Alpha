# Arquitetura do Carwash

Este documento descreve **como o Carwash é feito** (versão beta). O banco na nuvem (Supabase) já está no código, mas só liga quando as chaves são preenchidas.

## Resumo das tecnologias

| Item | O que usamos | Situação |
|---|---|---|
| Linguagens | HTML5, CSS3 e JavaScript (ES2015+) puro, sem TypeScript | Em uso |
| Frameworks e build | Nenhum. Sem npm, sem bundler, sem etapa de compilação | Em uso |
| Tipo de app | SPA (site de uma página) + PWA instalável no Android | Em uso |
| Banco de dados (modo local) | `localStorage` do navegador (chave `carwash.v1`) | Em uso (padrão) |
| Banco de dados (modo nuvem) | Supabase (PostgreSQL gerenciado, plano gratuito), via `js/banco-supabase.js` | Pronto, **desligado até preencher as chaves** em `js/config.js` |
| Servidor próprio (back-end) | Não existe. Todas as regras rodam no navegador | Em uso |
| Hospedagem | GitHub Pages (site estático) e cópia no Netlify | Em uso |
| Offline | Service worker (`sw.js`), estratégia "rede primeiro, cache como reserva" | Em uso |
| Mapas | Leaflet + OpenStreetMap, carregados da internet só na tela de locais | Em uso |
| Tour 360° | Pannellum, ou Google Street View incorporado | Em uso |
| Fotos da região | APIs abertas da Wikipédia e do Wikimedia Commons | Em uso |
| Pix | Código "Copia e Cola" no padrão BR Code do Banco Central, com CRC16 | Em uso (modo demonstração) |
| QR Code | Biblioteca de Kazuhiko Arase (MIT) em `js/qrcode.js` | Em uso |
| PDF e Excel | Gerados no próprio navegador, sem bibliotecas | Em uso |

## Visão geral

```
┌───────────────────────── Navegador / app instalado (PWA) ─────────────────────────┐
│                                                                                   │
│  index.html  ──►  css/estilo.css                                                  │
│       │                                                                           │
│       └──►  js/*.js  (carregados em ordem, app.js por último)                     │
│                                                                                   │
│   Telas          Regras de negócio        Dados                                   │
│   ─────          ─────────────────        ─────                                   │
│   telas-cliente  regras-de-negocio        banco-local.js ──► localStorage         │
│   telas-unidades validacoes               banco-supabase.js ─► Supabase (opcional)│
│   telas-unidades validacoes               (variável D)       "carwash.v1"         │
│   tela-colaborador pix, comprovante-pdf                                           │
│   painel-admin*  exportar-excel           config.js (serviços, unidades, senhas)  │
│                                                                                   │
│   navegacao.js (desenha a tela)  ◄──  eventos.js (toques e formulários)           │
│                                                                                   │
│   sw.js (service worker) ──► cache dos arquivos para abrir sem internet           │
└───────────────────────────────────────────────────────────────────────────────────┘
        │ só quando a tela precisa
        ▼
  Internet: OpenStreetMap, Leaflet/Pannellum (cdnjs), Wikipédia/Commons, Street View
```

No modo local, não há comunicação com servidor: **os dados nunca saem do aparelho**. Com o Supabase ligado, `banco-supabase.js` envia as mudanças e traz as novidades (ver [BANCO-DE-DADOS.md](BANCO-DE-DADOS.md)); o resto do app continua falando só com `D`.

## Como o app funciona por dentro

1. **SPA.** O `index.html` é fixo e só tem `<div id="app">`. O JavaScript desenha o conteúdo de cada tela dentro dele.
2. **Estado.** Dois objetos globais mandam em tudo:
   - `D` (em `js/banco-local.js`): os dados que persistem (`users`, `vehicles`, `bookings`, `cards`, `holds`, `requests`).
   - `S` (mesmo arquivo): o estado da tela atual (tela aberta, usuário logado, rascunho do agendamento). Não é salvo.
3. **Fluxo de uma ação:** toque ou formulário → `eventos.js` altera `D` e/ou `S` → `save()` grava no `localStorage` → `render()` em `navegacao.js` redesenha a tela.
4. **Papéis de acesso.** Cliente, colaborador e administrador, com senhas definidas em `js/config.js` (colaborador e admin) e cadastro com e-mail e senha (cliente).
5. **Conflito de horário.** Ao escolher o horário, o app cria uma reserva temporária (`holds`) de 15 minutos. O horário some para os outros clientes enquanto a pessoa paga. `createBooking` confere de novo antes de gravar.
6. **Ciclo de status da lavagem:** `Aguardando → Iniciando → Em Lavagem → Concluído`, com `Com Problema` e `Cancelado` como desvios. Cada mudança entra no histórico (`log`) do agendamento.

## App Flutter (segundo cliente do mesmo banco)

A pasta `flutter_app/` tem uma segunda versão do app, em Flutter/Dart. Ela **não tem back-end próprio**: fala direto com o
Supabase (PostgreSQL + Auth), como o site. As regras de segurança ficam no banco (RLS e gatilhos de
`docs/banco-de-dados.sql`), por isso o site e o app valem as mesmas regras. Camadas: `data/` (acesso ao Supabase, atrás de
uma interface que os testes trocam por um banco em memória), `state/` (login, dados, rascunho), `features/` (telas).
Detalhes em [flutter_app/README.md](../flutter_app/README.md).

## Organização das pastas

```
index.html            estrutura da página
codigo-fonte.html     visualizador do código (para apresentação)
manifest.webmanifest  PWA: nome, cores e ícones
sw.js                 service worker (cache offline)
css/estilo.css        visual completo, modo claro e escuro
js/                   um arquivo por assunto (ver LEIA-ME.txt, com a ordem de carregamento)
img/ icons/ logo/     imagens
docs/                 documentação e apresentação em PDF
```

A lista completa de arquivos de `js/`, com a função de cada um, está no [LEIA-ME.txt](../LEIA-ME.txt).

## Segurança: o que existe e o que falta

| Tema | Modo local | Modo nuvem (Supabase) |
|---|---|---|
| Senha do cliente | Hash SHA-256 (e-mail + texto fixo + senha), sem sal por usuário | Supabase Auth (hash seguro, limite de tentativas) |
| Colaborador e admin | Senhas escritas em `js/config.js`, visíveis a quem abrir o código | Usuários do Supabase, com papel em `profiles.role` |
| Quem vê o quê | Tudo no aparelho | Regras de acesso por linha (RLS) no banco |
| Cartão | Só bandeira e final | Só bandeira e final |
| Chave no código | Não há | Só a chave pública (*anon*). A `service_role` nunca entra no repositório |
| Pix | Simulado | O cliente ainda marca o pagamento; com Pix real, confirmar por webhook |

## Próximos passos

1. **Testar o Supabase com um projeto real** (passo a passo em [BANCO-DE-DADOS.md](BANCO-DE-DADOS.md)).
2. **Pix real**, trocando a chave fictícia em `js/config.js` e confirmando o pagamento no servidor.
3. **Notificações** quando o status da lavagem mudar (hoje o cliente vê ao abrir ou em até 10 segundos).
