# Arquitetura do Carwash

Este documento descreve **como o Carwash é feito hoje** (versão beta) e o que está planejado para os próximos passos.
Tudo o que está marcado como *planejado* ainda **não está implementado**.

## Resumo das tecnologias

| Item | O que usamos | Situação |
|---|---|---|
| Linguagens | HTML5, CSS3 e JavaScript (ES2015+) puro, sem TypeScript | Em uso |
| Frameworks e build | Nenhum. Sem npm, sem bundler, sem etapa de compilação | Em uso |
| Tipo de app | SPA (site de uma página) + PWA instalável no Android | Em uso |
| Banco de dados | `localStorage` do navegador (chave `carwash.v1`) | Em uso |
| Banco de dados na nuvem | Supabase (PostgreSQL gerenciado, plano gratuito) | **Planejado** |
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

Não há comunicação com servidor próprio: **os dados nunca saem do aparelho**.

## Como o app funciona por dentro

1. **SPA.** O `index.html` é fixo e só tem `<div id="app">`. O JavaScript desenha o conteúdo de cada tela dentro dele.
2. **Estado.** Dois objetos globais mandam em tudo:
   - `D` (em `js/banco-local.js`): os dados que persistem (`users`, `vehicles`, `bookings`, `cards`, `holds`, `requests`).
   - `S` (mesmo arquivo): o estado da tela atual (tela aberta, usuário logado, rascunho do agendamento). Não é salvo.
3. **Fluxo de uma ação:** toque ou formulário → `eventos.js` altera `D` e/ou `S` → `save()` grava no `localStorage` → `render()` em `navegacao.js` redesenha a tela.
4. **Papéis de acesso.** Cliente, colaborador e administrador, com senhas definidas em `js/config.js` (colaborador e admin) e cadastro com e-mail e senha (cliente).
5. **Conflito de horário.** Ao escolher o horário, o app cria uma reserva temporária (`holds`) de 15 minutos. O horário some para os outros clientes enquanto a pessoa paga. `createBooking` confere de novo antes de gravar.
6. **Ciclo de status da lavagem:** `Aguardando → Iniciando → Em Lavagem → Concluído`, com `Com Problema` e `Cancelado` como desvios. Cada mudança entra no histórico (`log`) do agendamento.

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

| Tema | Hoje | Limitação |
|---|---|---|
| Senha do cliente | Guardada como hash SHA-256 (e-mail + texto fixo + senha) | Sem sal aleatório por usuário e sem limite de tentativas |
| Senhas de colaborador e admin | Escritas em `js/config.js` | Qualquer pessoa que abra o código as vê. Aceitável em protótipo, **não em produção** |
| Cartão | Só bandeira e final (`cardBrand`, `cardLast4`) | O app não deve guardar número completo nem CVV |
| Dados | Ficam só no aparelho | O admin só enxerga o que foi feito no mesmo aparelho |

## Próximos passos planejados

1. **Banco na nuvem com Supabase** (PostgreSQL), para o admin, os colaboradores e os clientes compartilharem os mesmos dados. O desenho das tabelas está em [BANCO-DE-DADOS.md](BANCO-DE-DADOS.md).
2. **Login de verdade** com Supabase Auth, tirando as senhas de colaborador e admin de `config.js`, com regras de acesso por linha (RLS).
3. **Pix real**, trocando a chave fictícia em `js/config.js` e confirmando o pagamento no servidor.

Enquanto o item 1 não existir, o app continua funcionando só com `localStorage`.
