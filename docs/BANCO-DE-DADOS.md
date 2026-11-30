# Banco de dados do Carwash

## Situação atual

O app **não tem banco de dados em servidor**. Tudo é guardado no `localStorage` do navegador, na chave `carwash.v1`, como um único objeto JSON (variável `D`, em `js/banco-local.js`):

```js
{ users: [], vehicles: [], bookings: [], cards: [], holds: [], requests: [] }
```

Consequências:

- cada aparelho tem o seu próprio "banco";
- limpar os dados do navegador apaga tudo;
- o administrador só vê o que foi feito no mesmo aparelho.

O botão "Carregar dados de demonstração" do painel admin preenche esse objeto com registros de exemplo (marcados com `demo`).

## Modelo de dados atual

Os campos abaixo foram lidos do código (`eventos.js`, `regras-de-negocio.js`, `dados-demonstracao.js`).

### `users` (clientes)

| Campo | Tipo | Descrição |
|---|---|---|
| `id` | texto | Identificador gerado no app |
| `name`, `socialName`, `useSocial` | texto, texto, booleano | Nome, nome social e se ele deve ser usado |
| `email` | texto | E-mail de login |
| `phone` | texto | Celular com máscara |
| `hash` | texto | SHA-256 da senha |
| `termsAt`, `termsV` | número, texto | Quando e qual versão das regras de uso foi aceita |
| `createdAt` | número | Data de criação (milissegundos) |

### `vehicles`

| Campo | Tipo | Descrição |
|---|---|---|
| `id`, `userId` | texto | Identificador e dono |
| `cat`, `sub` | texto | Categoria (Carro ou Moto) e subtipo (Sedan, Hatch, SUV, Custom, Esportiva) |
| `model`, `color`, `plate` | texto | Modelo, cor e placa Mercosul (única) |

### `bookings` (agendamentos)

| Campo | Tipo | Descrição |
|---|---|---|
| `id`, `code` | texto | Identificador e código curto `CW-XXXXX` (único) |
| `userId`, `vehicleId`, `serviceId` | texto | Cliente, veículo e serviço (os serviços ficam em `SERVICES`, em `config.js`) |
| `price` | número | Preço no momento da contratação |
| `unit`, `date`, `time` | texto | Unidade FMU, dia (`AAAA-MM-DD`) e hora (`HH:00`) |
| `obs`, `pref` | texto | Observação do cliente e colaborador preferido |
| `status` | texto | Aguardando, Iniciando, Em Lavagem, Com Problema, Concluído ou Cancelado |
| `log` | lista | Histórico: `{ st, at, by, note }` |
| `staff`, `problem`, `arrivedAt` | texto, texto, número | Colaborador responsável, descrição do problema, hora de chegada |
| `pay`, `paid`, `paidAt` | texto, booleano, número | Forma (`pix`, `cartao`, `local`), se pagou e quando |
| `cardBrand`, `cardLast4` | texto | Só bandeira e final do cartão |
| `createdAt` | número | Data de criação |

### `holds` (reserva temporária de horário)

`{ id, unit, date, time, userId, exp }`: vale 15 minutos (`exp` é o fim, em milissegundos).

### `requests` (reclamações, estornos, reagendamentos e Fale conosco)

`{ id, bookingId, userId, code, type, text, at, status, unit }`, com `status` inicial "Em análise".

### `cards`

Lista reservada para cartões de demonstração. Não guarda número completo.

## Banco planejado: Supabase (PostgreSQL)

**Ainda não implementado.** É a próxima etapa, como já dizia o README. O Supabase tem plano gratuito e entrega PostgreSQL, login (Auth) e regras de acesso por linha (RLS), sem servidor próprio.

O esquema proposto está em [banco-de-dados.sql](banco-de-dados.sql), pronto para colar no *SQL Editor* do Supabase. Resumo:

```
auth.users (Supabase Auth)
     │ 1
     │
     ▼ 1
  profiles ──────────< vehicles
     │ 1                  │ 1
     │                    │
     ▼ N                  ▼ N
  bookings >──────────────┘
     │ 1            │ N  (serviços e unidades são tabelas de apoio)
     ├────────< booking_log      (histórico de status)
     └────────< requests         (reclamações, estornos, etc.)

  units, services  ── tabelas de apoio (hoje ficam em config.js)
  holds            ── reservas de 15 minutos
```

Decisões do desenho:

- **Horário nunca duplicado:** índice único parcial em `bookings (unit_id, date, time)` para agendamentos não cancelados, e em `holds (unit_id, date, time)`. Isso resolve no banco a disputa que hoje o app resolve só no navegador.
- **Login:** a senha deixa de ser guardada pelo app (`hash`). Quem cuida disso passa a ser o Supabase Auth.
- **Papéis:** `profiles.role` com `cliente`, `colaborador` ou `admin`. As senhas fixas de `config.js` deixam de existir.
- **RLS:** o cliente só enxerga os próprios dados; colaborador e admin enxergam os agendamentos das unidades.
- **Cartão:** só `card_brand` e `card_last4`, como hoje. Nunca número completo nem CVV.

## Plano de migração (resumo)

1. Criar o projeto no Supabase e rodar `docs/banco-de-dados.sql`.
2. Criar uma camada de acesso aos dados no app (`js/banco-supabase.js`) com as mesmas funções que `banco-local.js` expõe hoje.
3. Trocar o login por Supabase Auth e remover as senhas de `config.js`.
4. Manter o `localStorage` como cache offline e para os dados de demonstração.
5. Publicar só a chave pública (*anon key*) no código. A chave de serviço (*service role*) nunca vai para o repositório.
