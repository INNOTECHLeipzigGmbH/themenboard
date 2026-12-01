-- Geschäftsführungs-Bereich im Themenboard (bereits angewendet am 01.12.2026 als Migration „gf_themenboard_tabellen“)
-- Eigene Tabellen gf_tb_*: per Datenbankregel (RLS) nur für angemeldete Nutzer (= die 5 GF-Konten) lesbar/schreibbar,
-- anon hat keinerlei Rechte. extern.html bzw. die RPC thema_ext_laden lesen nur public.themen und sehen GF-Themen daher nie.
-- Inhalte (Themen aus der Mindmap „Aufteilung“) stehen bewusst NICHT in diesem Skript.
create table public.gf_tb_themen (like public.themen including all);
alter table public.gf_tb_themen alter column projekt_id set default 'gf';
alter table public.gf_tb_themen add constraint gf_tb_themen_nie_extern check (extern_sichtbar = false);

create table public.gf_tb_beteiligte (like public.thema_beteiligte including all);
alter table public.gf_tb_beteiligte add constraint gf_tb_beteiligte_thema_fk foreign key (thema_id) references public.gf_tb_themen(id) on delete cascade;
create table public.gf_tb_ap (like public.thema_ap including all);
alter table public.gf_tb_ap add constraint gf_tb_ap_thema_fk foreign key (thema_id) references public.gf_tb_themen(id) on delete cascade;
create table public.gf_tb_verlauf (like public.thema_verlauf including all);
alter table public.gf_tb_verlauf add constraint gf_tb_verlauf_thema_fk foreign key (thema_id) references public.gf_tb_themen(id) on delete cascade;
create table public.gf_tb_zeitstrahl (
  id uuid primary key default gen_random_uuid(),
  thema_id uuid not null references public.gf_tb_themen(id) on delete cascade,
  datum date not null, datum_bis date, datum_text text, wer text, quelle text, wortlaut text, ms_label text,
  ms_unsicher boolean not null default false, ms_hervor boolean not null default false,
  pos integer not null default 0, created_at timestamptz not null default now(), updated_at timestamptz not null default now()
);
create index gf_tb_beteiligte_thema_idx on public.gf_tb_beteiligte(thema_id);
create index gf_tb_ap_thema_idx on public.gf_tb_ap(thema_id);
create index gf_tb_verlauf_thema_idx on public.gf_tb_verlauf(thema_id);
create index gf_tb_zeitstrahl_thema_idx on public.gf_tb_zeitstrahl(thema_id);

create or replace function public.gf_tb_touch() returns trigger language plpgsql set search_path = public as $$
begin
  new.updated_at := now();
  if tg_table_name = 'gf_tb_themen' and new.letzte_bewegung = old.letzte_bewegung then new.letzte_bewegung := now(); end if;
  return new;
end $$;
create or replace function public.gf_tb_bewegt() returns trigger language plpgsql set search_path = public as $$
begin
  update public.gf_tb_themen set letzte_bewegung = now() where id = new.thema_id and letzte_bewegung < now() - interval '1 second';
  return new;
end $$;
create trigger gf_tb_themen_touch before update on public.gf_tb_themen for each row execute function public.gf_tb_touch();
create trigger gf_tb_ap_touch before update on public.gf_tb_ap for each row execute function public.gf_tb_touch();
create trigger gf_tb_zeitstrahl_touch before update on public.gf_tb_zeitstrahl for each row execute function public.gf_tb_touch();
create trigger gf_tb_ap_bewegt after insert or update on public.gf_tb_ap for each row execute function public.gf_tb_bewegt();
create trigger gf_tb_verlauf_bewegt after insert on public.gf_tb_verlauf for each row execute function public.gf_tb_bewegt();

do $$ declare t text; begin
  foreach t in array array['gf_tb_themen','gf_tb_beteiligte','gf_tb_ap','gf_tb_verlauf','gf_tb_zeitstrahl'] loop
    execute format('alter table public.%I enable row level security', t);
    execute format('revoke all on public.%I from anon', t);
    execute format('grant select, insert, update, delete on public.%I to authenticated', t);
    execute format('create policy %I on public.%I for all to authenticated using (true) with check (true)', 'gf_only_' || t, t);
  end loop;
end $$;
revoke execute on function public.gf_tb_touch() from anon;
revoke execute on function public.gf_tb_bewegt() from anon;

-- Nachschärfung (01.12.2026, Migrationen „gf_tb_nur_gf_konten“ und „gf_tb_nur_gf_konten_volle_email“):
-- nicht jedes angemeldete Konto, sondern nur die 5 GF-Konten (per E-Mail) dürfen die gf_tb_* lesen/schreiben.
-- Kommt ein GF-Konto hinzu oder ändert sich eine Adresse, hier und in der Funktion anpassen.
create or replace function public.ist_gf_tb() returns boolean language sql stable security definer set search_path = public, auth as $$
  select exists (select 1 from auth.users u where u.id = auth.uid()
    and lower(u.email) in (/* die 5 GF-Adressen – stehen nur in der Datenbankfunktion, nicht im Repo */));
$$;
revoke all on function public.ist_gf_tb() from public, anon;
grant execute on function public.ist_gf_tb() to authenticated;
do $$ declare t text; begin
  foreach t in array array['gf_tb_themen','gf_tb_beteiligte','gf_tb_ap','gf_tb_verlauf','gf_tb_zeitstrahl'] loop
    execute format('drop policy if exists %I on public.%I', 'gf_only_' || t, t);
    execute format('create policy %I on public.%I for all to authenticated using (public.ist_gf_tb()) with check (public.ist_gf_tb())', 'gf_only_' || t, t);
  end loop;
end $$;
