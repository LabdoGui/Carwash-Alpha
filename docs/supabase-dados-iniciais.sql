-- Dados iniciais do Carwash no Supabase: unidades, serviços e promoção da equipe.
-- Gerado a partir de lib/config.dart (unidades e servicos). Rode DEPOIS de docs/banco-de-dados.sql.
-- Se mudar unidades ou serviços no lib/config.dart, atualize aqui também.

insert into public.units (id, address, lat, lng, approx) values
  ('FMU Liberdade', 'Av. da Liberdade, 899 — Liberdade', -23.56054, -46.63813, false),
  ('FMU Brigadeiro/Liberdade', 'Av. Brigadeiro Luís Antônio, 1089 — Bela Vista', -23.55946, -46.64211, false),
  ('FMU Santo Amaro', 'Av. Santo Amaro, 1239 — Vila Nova Conceição', -23.59513, -46.67291, false),
  ('FMU Vila Mariana', 'Av. Lins de Vasconcelos, 3406 — Vila Mariana', -23.5889, -46.6338, true),
  ('FMU Vila Mariana II', null, -23.5837, -46.63274, true),
  ('FMU Vergueiro', 'Rua Vergueiro, 107 — Liberdade', -23.56304, -46.63876, true),
  ('FMU Itaim Bibi', 'Rua Iguatemi, 306 — Itaim Bibi', -23.584, -46.68255, false),
  ('FMU Morumbi', 'Av. Morumbi, 501 — Morumbi', -23.57952, -46.70598, false),
  ('FMU Centro', null, -23.5503, -46.63395, true)
on conflict (id) do update set address=excluded.address, lat=excluded.lat, lng=excluded.lng, approx=excluded.approx;

insert into public.services (id, grp, name, price, descr, only_category) values
  ('express', 'Lavagens', 'Lavagem Externa Rápida', 80, 'Lavagem externa rápida com secagem', null),
  ('ecologica', 'Lavagens', 'Lavagem Ecológica (a seco)', 100, 'Limpeza a seco, sem uso de água', null),
  ('ducha', 'Lavagens', 'Ducha Proteção', 120, 'Lavagem externa com ducha de proteção', null),
  ('simples', 'Lavagens', 'Simples c/ Cera', 170, 'Lavagem externa com aplicação de cera', null),
  ('completa', 'Lavagens', 'Completa c/ Cera', 220, 'Lavagem externa e interna com cera', null),
  ('motor', 'Estética e cuidados', 'Lavagem de Motor', 90, 'Limpeza e proteção do compartimento do motor', null),
  ('farois', 'Estética e cuidados', 'Polimento de Faróis', 140, 'Recupera a transparência dos faróis', null),
  ('couro', 'Estética e cuidados', 'Hidratação de Couro', 180, 'Limpeza e hidratação dos bancos de couro', 'Carro'),
  ('bancos', 'Estética e cuidados', 'Higienização de Bancos', 240, 'Limpeza e higienização de estofados', 'Carro'),
  ('higien', 'Estética e cuidados', 'Higienização Profunda', 310, 'Limpeza profunda e higienização do veículo', null),
  ('polimento', 'Estética e cuidados', 'Polimento Técnico', 380, 'Correção de riscos leves e brilho na pintura', null),
  ('cristal', 'Estética e cuidados', 'Cristalização de Pintura', 450, 'Proteção e brilho duradouro da pintura', null)
on conflict (id) do update set grp=excluded.grp, name=excluded.name, price=excluded.price, descr=excluded.descr, only_category=excluded.only_category;

-- Equipe: rode SÓ depois de criar os usuários em Authentication > Users (ver docs/BANCO-DE-DADOS.md).
update public.profiles set role = 'admin' where email = 'admin@carwash.app';
update public.profiles set role = 'colaborador'
 where email in ('eziel@carwash.app', 'guilherme@carwash.app', 'murilo@carwash.app', 'eduarda@carwash.app', 'lucas@carwash.app');
