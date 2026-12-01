-- Conta de cliente de demonstração no Supabase: demo@carwash.app / Demo@2026, já com um carro (Onix prata, placa DEM2A26).
-- Já foi criada no projeto "Carwash" em 01/12/2026. Este arquivo serve para recriar em outro projeto:
-- cole no SQL Editor e rode (pode rodar mais de uma vez). Rode DEPOIS de docs/banco-de-dados.sql e docs/supabase-dados-iniciais.sql.
-- O perfil (tabela profiles, papel "cliente") é criado sozinho pelo gatilho on_auth_user_created.
-- O app mostra essa conta no botão "Usar a conta de demonstração" (lib/config.dart: demoEmail e demoSenha).
do $$
declare
  uid uuid;
begin
  select id into uid from auth.users where email = 'demo@carwash.app';
  if uid is null then
    uid := gen_random_uuid();
    insert into auth.users (
      instance_id, id, aud, role, email, encrypted_password, email_confirmed_at,
      raw_app_meta_data, raw_user_meta_data, created_at, updated_at,
      confirmation_token, recovery_token, email_change_token_new, email_change,
      email_change_token_current, phone_change, phone_change_token, reauthentication_token
    ) values (
      '00000000-0000-0000-0000-000000000000', uid, 'authenticated', 'authenticated', 'demo@carwash.app',
      extensions.crypt('Demo@2026', extensions.gen_salt('bf')), now(),
      '{"provider":"email","providers":["email"]}'::jsonb,
      jsonb_build_object('name', 'Cliente Demonstração', 'social_name', '', 'use_social', false,
                         'phone', '(11) 99999-2026', 'terms_at', to_char(now() at time zone 'utc', 'YYYY-MM-DD"T"HH24:MI:SS"Z"'), 'terms_v', '1.0'),
      now(), now(), '', '', '', '', '', '', '', ''
    );
    insert into auth.identities (id, user_id, provider_id, identity_data, provider, last_sign_in_at, created_at, updated_at)
    values (gen_random_uuid(), uid, uid::text,
            jsonb_build_object('sub', uid::text, 'email', 'demo@carwash.app', 'email_verified', true, 'phone_verified', false),
            'email', now(), now(), now());
  end if;
  insert into public.vehicles (id, user_id, category, subtype, model, color, plate)
  values ('demo-carro', uid, 'Carro', 'Hatch', 'Onix', 'Prata', 'DEM2A26')
  on conflict (id) do nothing;
end $$;
