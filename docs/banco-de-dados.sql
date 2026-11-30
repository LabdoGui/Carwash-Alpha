-- Carwash: esquema PROPOSTO para o Supabase (PostgreSQL).
-- Ainda não está em uso: o app atual guarda tudo no localStorage. Ver docs/BANCO-DE-DADOS.md.
-- Como usar: Supabase > SQL Editor > cole este arquivo e execute.

-- ============ tabelas de apoio ============
create table public.units (
  id        text primary key,            -- ex.: 'FMU Liberdade'
  address   text,
  lat       double precision,
  lng       double precision,
  approx    boolean not null default false  -- localização ainda aproximada
);

create table public.services (
  id     text primary key,               -- ex.: 'express'
  grp    text not null,                  -- 'Lavagens' ou 'Estética e cuidados'
  name   text not null,
  price  numeric(10,2) not null check (price >= 0),
  descr  text,
  only_category text check (only_category in ('Carro','Moto'))
);

-- ============ pessoas ============
-- O login (e-mail e senha) fica em auth.users, gerenciado pelo Supabase Auth.
create table public.profiles (
  id          uuid primary key references auth.users(id) on delete cascade,
  role        text not null default 'cliente' check (role in ('cliente','colaborador','admin')),
  name        text not null,
  social_name text,
  use_social  boolean not null default false,
  phone       text,
  terms_at    timestamptz,
  terms_v     text,
  created_at  timestamptz not null default now()
);

create table public.vehicles (
  id        uuid primary key default gen_random_uuid(),
  user_id   uuid not null references public.profiles(id) on delete cascade,
  category  text not null check (category in ('Carro','Moto')),
  subtype   text not null,               -- Sedan, Hatch, SUV, Custom, Esportiva
  model     text not null,
  color     text not null,
  plate     text not null unique check (plate ~ '^[A-Z]{3}[0-9][A-Z0-9][0-9]{2}$')  -- Mercosul
);

-- ============ agendamentos ============
create table public.bookings (
  id          uuid primary key default gen_random_uuid(),
  code        text not null unique,      -- 'CW-XXXXX'
  user_id     uuid not null references public.profiles(id),
  vehicle_id  uuid not null references public.vehicles(id),
  service_id  text not null references public.services(id),
  unit_id     text not null references public.units(id),
  price       numeric(10,2) not null,    -- preço no momento da contratação
  date        date not null,
  time        time not null,
  note        text,
  preferred_staff text,
  status      text not null default 'Aguardando'
              check (status in ('Aguardando','Iniciando','Em Lavagem','Com Problema','Concluído','Cancelado')),
  staff       text,
  problem     text,
  arrived_at  timestamptz,
  pay         text not null check (pay in ('pix','cartao','local')),
  paid        boolean not null default false,
  paid_at     timestamptz,
  card_brand  text,
  card_last4  text check (card_last4 ~ '^[0-9]{4}$'),   -- nunca guardar número completo nem CVV
  created_at  timestamptz not null default now()
);

-- Um horário por unidade, exceto agendamentos cancelados
create unique index bookings_slot_unico
  on public.bookings (unit_id, date, time) where status <> 'Cancelado';

create table public.booking_log (
  id          bigint generated always as identity primary key,
  booking_id  uuid not null references public.bookings(id) on delete cascade,
  status      text not null,
  at          timestamptz not null default now(),
  by          text not null,             -- 'Sistema', 'Cliente', 'Administrador' ou nome do colaborador
  note        text
);

-- Reserva temporária (15 minutos) enquanto o cliente paga
create table public.holds (
  id        uuid primary key default gen_random_uuid(),
  user_id   uuid not null references public.profiles(id) on delete cascade,
  unit_id   text not null references public.units(id),
  date      date not null,
  time      time not null,
  expires_at timestamptz not null
);
create unique index holds_slot_unico on public.holds (unit_id, date, time);

-- Reclamações, estornos, reagendamentos e Fale conosco
create table public.requests (
  id          uuid primary key default gen_random_uuid(),
  booking_id  uuid references public.bookings(id) on delete set null,
  user_id     uuid not null references public.profiles(id),
  type        text not null,
  text        text,
  status      text not null default 'Em análise',
  created_at  timestamptz not null default now()
);

-- ============ segurança por linha (RLS) ============
alter table public.profiles    enable row level security;
alter table public.vehicles    enable row level security;
alter table public.bookings    enable row level security;
alter table public.booking_log enable row level security;
alter table public.holds       enable row level security;
alter table public.requests    enable row level security;
alter table public.units       enable row level security;
alter table public.services    enable row level security;

create or replace function public.is_staff() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role in ('colaborador','admin'));
$$;

create or replace function public.is_admin() returns boolean
language sql stable security definer set search_path = public as $$
  select exists (select 1 from public.profiles where id = auth.uid() and role = 'admin');
$$;

-- Catálogo: todos leem
create policy "units_leitura"    on public.units    for select using (true);
create policy "services_leitura" on public.services for select using (true);

-- Perfil: cada um vê e edita o seu (sem poder mudar o próprio papel); equipe vê todos
create policy "profiles_proprio" on public.profiles for select using (id = auth.uid() or public.is_staff());
create policy "profiles_cria"    on public.profiles for insert with check (id = auth.uid() and role = 'cliente');
create policy "profiles_edita"   on public.profiles for update using (id = auth.uid())
  with check (id = auth.uid() and role = (select role from public.profiles where id = auth.uid()));

-- Veículos: dono e equipe
create policy "vehicles_leitura" on public.vehicles for select using (user_id = auth.uid() or public.is_staff());
create policy "vehicles_dono"    on public.vehicles for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Agendamentos: cliente vê e cria os seus; equipe vê e atualiza todos
create policy "bookings_leitura"   on public.bookings for select using (user_id = auth.uid() or public.is_staff());
create policy "bookings_cria"      on public.bookings for insert with check (user_id = auth.uid());
create policy "bookings_equipe"    on public.bookings for update using (public.is_staff());
-- O cliente NÃO atualiza agendamentos direto (poderia marcar "paid = true" sozinho).
-- Cancelar, reagendar e confirmar Pix devem passar por funções (RPC) com security definer que validem cada caso.

create policy "log_leitura" on public.booking_log for select
  using (public.is_staff() or exists (select 1 from public.bookings b where b.id = booking_id and b.user_id = auth.uid()));
create policy "log_insere"  on public.booking_log for insert
  with check (public.is_staff() or exists (select 1 from public.bookings b where b.id = booking_id and b.user_id = auth.uid()));

-- Reservas: o cliente vê e gerencia as suas. Para mostrar horários ocupados a todos,
-- use uma função (RPC) que devolva só unidade, dia e hora, sem expor quem reservou.
create policy "holds_dono" on public.holds for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Solicitações: dono e equipe
create policy "requests_leitura" on public.requests for select using (user_id = auth.uid() or public.is_staff());
create policy "requests_cria"    on public.requests for insert with check (user_id = auth.uid());
create policy "requests_equipe"  on public.requests for update using (public.is_staff());
