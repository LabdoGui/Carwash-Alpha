# Banco de dados do Carwash

## Modo local (padrão)

Sem as chaves do Supabase, o app **não tem banco de dados em servidor**. Tudo é guardado no `localStorage` do navegador, na chave `carwash.v1`, como um único objeto JSON (variável `D`, em `js/banco-local.js`):

```js
{ users: [], vehicles: [], bookings: [], cards: [], holds: [], requests: [] }
```

Consequências:

- cada aparelho tem o seu próprio "banco";
- limpar os dados do navegador apaga tudo;
- o administrador só vê o que foi feito no mesmo aparelho.

O botão "Carregar dados de demonstração" do painel admin preenche esse objeto com registros de exemplo (marcados com `demo`).

Esse é o **modo local**, o padrão. O modo nuvem (Supabase) está descrito mais abaixo.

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

## Banco na nuvem: Supabase (PostgreSQL)

O código já está no app (`js/banco-supabase.js`) e fica **desligado** até você preencher `SUPABASE_URL` e `SUPABASE_KEY` em `js/config.js`. Desligado, o app funciona só com o `localStorage`, como antes.

> **Situação do teste:** a lógica de envio e recebimento foi testada contra um servidor simulado, e o SQL foi testado num PostgreSQL local (regras de acesso, conflito de horário, gatilhos). **Ainda não foi testado contra um projeto Supabase real**, porque isso precisa das suas chaves. Ao ligar, teste os passos da seção "Conferindo" e me avise se algo falhar.

### Como ligar (uns 10 minutos)

1. Crie uma conta e um projeto grátis em https://supabase.com.
2. **SQL Editor** > cole todo o conteúdo de [banco-de-dados.sql](banco-de-dados.sql) > **Run**.
3. Preencha as tabelas de apoio, uma vez (os mesmos dados de `SERVICES` e `UNIT_INFO` do `config.js`):
   ```sql
   insert into public.units (id, address, lat, lng, approx) values
     ('FMU Liberdade', 'Av. da Liberdade, 899 — Liberdade', -23.56054, -46.63813, false);
     -- ... uma linha para cada unidade de UNIT_INFO
   insert into public.services (id, grp, name, price, descr, only_category) values
     ('express', 'Lavagens', 'Lavagem Externa Rápida', 80, 'Lavagem externa rápida com secagem', null);
     -- ... uma linha para cada serviço de SERVICES (couro e bancos: only_category = 'Carro')
   ```
4. **Authentication > Providers > Email**: desligue **Confirm email**. (Sem isso, o cadastro não devolve login na hora.)
5. **Authentication > Users > Add user**: crie os usuários da equipe, marcando "Auto Confirm User":
   - `admin@carwash.app`
   - `eziel@carwash.app`, `guilherme@carwash.app`, `murilo@carwash.app`, `eduarda@carwash.app`, `lucas@carwash.app`

   Use senhas fortes e **diferentes** das de demonstração. O domínio `carwash.app` é `STAFF_DOMAIN` em `config.js`; se mudar um, mude o outro.
6. Promova a equipe (SQL Editor). O cadastro sempre cria `cliente`; só você muda o papel:
   ```sql
   update public.profiles set role = 'admin' where email = 'admin@carwash.app';
   update public.profiles set role = 'colaborador'
    where email in ('eziel@carwash.app','guilherme@carwash.app','murilo@carwash.app','eduarda@carwash.app','lucas@carwash.app');
   ```
7. **Project Settings > API**: copie a **Project URL** e a chave **anon/publishable** para `SUPABASE_URL` e `SUPABASE_KEY` em `js/config.js`. **Nunca** use a `service_role`.
8. Publique de novo (commit + push). O service worker troca de versão sozinho (`carwash-v7`).

### Conferindo

- Cadastre um cliente, crie um veículo e um agendamento. Em **Table Editor**, confira `profiles`, `vehicles`, `bookings` e `booking_log`.
- Em outro aparelho (ou aba anônima), cadastre outro cliente: o horário do primeiro deve aparecer ocupado, e os dados dele não.
- Entre como administrador (senha criada no passo 5): o painel mostra os agendamentos dos dois. Mude um status como colaborador: o cliente recebe em até 10 segundos.

### Como a sincronização funciona

- O app continua lendo e gravando em `D` (cache no `localStorage`, chave `carwash.sb1`, separada da do modo local).
- A cada gravação, `sbPush` envia **só o que mudou** (compara com o último estado conhecido do servidor). Linhas novas viram `POST`; alteradas, `PATCH`; veículos e reservas apagados, `DELETE`.
- A cada 10 segundos, `sbPull` traz as novidades. O servidor vence, **menos** nas linhas que você mudou e ainda não enviou.
- Sem internet, tudo continua funcionando no cache e é enviado quando a rede volta.
- Horários ocupados por outros clientes vêm da função `taken_slots()` (só unidade, dia e hora, sem dados de pessoas).
- Se duas pessoas pegarem o mesmo horário ao mesmo tempo, o índice único do banco aceita uma só: a outra recebe o aviso "Esse horário acabou de ser ocupado" e volta para escolher outro.

### Modelo no PostgreSQL

```
auth.users (Supabase Auth)
     │ 1
     ▼ 1
  profiles ──────────< vehicles
     │ 1                  │ 1
     ▼ N                  ▼ N
  bookings >──────────────┘
     ├────────< booking_log      (histórico de status)
     └────────< requests         (reclamações, estornos, etc.)

  units, services  ── tabelas de apoio
  holds            ── reservas de 15 minutos
```

- **Horário nunca duplicado:** índice único parcial em `bookings (unit_id, date, time)` para agendamentos não cancelados.
- **Login:** o Supabase Auth guarda a senha (com hash seguro). O app não guarda mais o `hash` no modo nuvem.
- **Papéis:** `profiles.role` = `cliente`, `colaborador` ou `admin`. As senhas fixas de `config.js` (`ADMIN_PASS`, `staffPass`) **deixam de valer** com o Supabase ligado.
- **Regras de acesso (RLS):** o cliente só vê os próprios dados; a equipe vê todos os agendamentos.
- **Proteção dos agendamentos:** o gatilho `bookings_guard` impede o cliente de mudar preço, código, dono e andamento, e de concluir a própria lavagem.
- **Cartão:** só `card_brand` e `card_last4`. Nunca número completo nem CVV.

### Limitações conhecidas

- **Pix:** o cliente ainda marca o próprio pagamento (`paid`). Com Pix real, a confirmação precisa vir do banco por webhook.
- **Reservas de 15 minutos** (`holds`) são só uma cortesia: quem decide é o índice único dos agendamentos.
- **Dados de demonstração** só funcionam no modo local.
- Os dados do modo local **não são migrados** para a nuvem: são outra chave do navegador.
- O painel admin lê até 1.000 linhas por tabela (limite padrão do Supabase).
- Os 5 colaboradores precisam existir como usuários no Supabase (passo 5).
