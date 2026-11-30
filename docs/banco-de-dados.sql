-- Carwash: esquema do banco no Supabase (PostgreSQL).
-- Em uso desde 30/11/2026 no projeto "Carwash" (pyrjayhjxfbicireohfp). Ver docs/BANCO-DE-DADOS.md.
-- Como usar num projeto novo: Supabase > SQL Editor > cole este arquivo e execute.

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
  email       text,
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
  id        text primary key,            -- gerado pelo app
  user_id   uuid not null references public.profiles(id) on delete cascade,
  category  text not null check (category in ('Carro','Moto')),
  subtype   text not null,               -- Sedan, Hatch, SUV, Custom, Esportiva
  model     text not null,
  color     text not null,
  plate     text not null unique check (plate ~ '^[A-Z]{3}[0-9][A-Z0-9][0-9]{2}$')  -- Mercosul
);

-- ============ agendamentos ============
create table public.bookings (
  id          text primary key,          -- gerado pelo app
  code        text not null unique,      -- 'CW-XXXXX'
  user_id     uuid not null references public.profiles(id),
  vehicle_id  text not null references public.vehicles(id),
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
  pix_txid    text,
  card_brand  text,
  card_last4  text check (card_last4 ~ '^[0-9]{4}$'),   -- nunca guardar número completo nem CVV
  created_at  timestamptz not null default now()
);

-- Um horário por unidade, exceto agendamentos cancelados
create unique index bookings_slot_unico
  on public.bookings (unit_id, date, time) where status <> 'Cancelado';

create table public.booking_log (
  id          text primary key,          -- 'idDoAgendamento-instante'
  booking_id  text not null references public.bookings(id) on delete cascade,
  status      text not null,
  at          timestamptz not null default now(),
  by          text not null,             -- 'Sistema', 'Cliente', 'Administrador' ou nome do colaborador
  note        text
);

-- Reserva temporária (15 minutos) enquanto o cliente paga
create table public.holds (
  id        text primary key,
  user_id   uuid not null references public.profiles(id) on delete cascade,
  unit_id   text not null references public.units(id),
  date      date not null,
  time      time not null,
  expires_at timestamptz not null
);
create index holds_slot on public.holds (unit_id, date, time);  -- não é único: quem decide é o índice de bookings

-- Reclamações, estornos, reagendamentos e Fale conosco
create table public.requests (
  id          text primary key,
  booking_id  text references public.bookings(id) on delete set null,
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

-- Cria o perfil quando alguém se cadastra (o app manda os dados em raw_user_meta_data).
-- O papel é sempre 'cliente': colaborador e admin são promovidos por você, no SQL Editor (ver docs/BANCO-DE-DADOS.md).
create or replace function public.handle_new_user() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, email, role, name, social_name, use_social, phone, terms_at, terms_v)
  values (
    new.id, new.email, 'cliente',
    coalesce(new.raw_user_meta_data->>'name', split_part(new.email, '@', 1)),
    new.raw_user_meta_data->>'social_name',
    coalesce((new.raw_user_meta_data->>'use_social')::boolean, false),
    new.raw_user_meta_data->>'phone',
    nullif(new.raw_user_meta_data->>'terms_at', '')::timestamptz,
    new.raw_user_meta_data->>'terms_v'
  );
  return new;
end $$;
create trigger on_auth_user_created after insert on auth.users
  for each row execute function public.handle_new_user();

-- Cliente só pode mudar o que faz sentido para ele; preço, código, dono e andamento são da equipe.
create or replace function public.bookings_guard() returns trigger
language plpgsql security definer set search_path = public as $$
begin
  if public.is_staff() then return new; end if;
  if new.user_id <> old.user_id or new.code <> old.code or new.service_id <> old.service_id
     or new.vehicle_id <> old.vehicle_id or new.price <> old.price
     or new.staff is distinct from old.staff or new.problem is distinct from old.problem
     or new.arrived_at is distinct from old.arrived_at then
    raise exception 'campo protegido';
  end if;
  if new.status is distinct from old.status and not (new.status = 'Cancelado' and old.status in ('Aguardando')) then
    raise exception 'status protegido';
  end if;
  return new;
end $$;
create trigger bookings_guard before update on public.bookings
  for each row execute function public.bookings_guard();

-- Horários ocupados (de todos os clientes) sem expor quem reservou
create or replace function public.taken_slots()
returns table (unit_id text, date date, "time" time)
language sql stable security definer set search_path = public as $$
  select b.unit_id, b.date, b.time from public.bookings b
   where b.status <> 'Cancelado' and b.date >= current_date
  union
  select h.unit_id, h.date, h.time from public.holds h
   where h.expires_at > now() and h.user_id is distinct from auth.uid() and h.date >= current_date;
$$;
revoke all on function public.taken_slots() from public;
grant execute on function public.taken_slots() to authenticated;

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
-- O cliente atualiza os próprios (cancelar, reagendar, pagamento), mas o gatilho bookings_guard limita o que muda.
-- ATENÇÃO: "paid" ainda é marcado pelo app. Com Pix real, a confirmação deve vir do servidor (webhook do banco).
create policy "bookings_cliente"   on public.bookings for update using (user_id = auth.uid()) with check (user_id = auth.uid());

create policy "log_leitura" on public.booking_log for select
  using (public.is_staff() or exists (select 1 from public.bookings b where b.id = booking_id and b.user_id = auth.uid()));
create policy "log_insere"  on public.booking_log for insert
  with check (public.is_staff() or exists (select 1 from public.bookings b where b.id = booking_id and b.user_id = auth.uid()));

-- Reservas: o cliente vê e gerencia as suas. Os horários ocupados de todos vêm da função taken_slots().
create policy "holds_dono" on public.holds for all using (user_id = auth.uid()) with check (user_id = auth.uid());

-- Solicitações: dono e equipe
create policy "requests_leitura" on public.requests for select using (user_id = auth.uid() or public.is_staff());
create policy "requests_cria"    on public.requests for insert with check (user_id = auth.uid());
create policy "requests_equipe"  on public.requests for update using (public.is_staff());

-- ============ funções internas fora da API pública ============
-- O Supabase libera EXECUTE para anon e authenticated por padrão. Gatilhos disparam sem precisar dessa permissão;
-- as funções usadas pelas regras de acesso e pelo app ficam só para quem está logado.
revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.bookings_guard()  from public, anon, authenticated;
revoke execute on function public.is_staff()    from public, anon;
revoke execute on function public.is_admin()    from public, anon;
revoke execute on function public.taken_slots() from public, anon;
grant  execute on function public.is_staff()    to authenticated;
grant  execute on function public.is_admin()    to authenticated;
grant  execute on function public.taken_slots() to authenticated;
