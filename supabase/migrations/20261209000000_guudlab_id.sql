-- GUUDLAB ID: Cawdom'un (ve ileride stüdyonun diğer oyunlarının) hesap ve
-- ilerleme kaydı. Supabase Postgres'te çalışır; kurulum: docs/supabase.md.
--
-- Kurallar:
--   * Oyuncu yalnızca KENDİ satırlarını OKUYABİLİR (RLS).
--   * Kimse tablolara doğrudan YAZAMAZ: yazma yalnızca aşağıdaki fonksiyonlarla
--     olur ve bu fonksiyonlar girdiyi denetler.
--   * PLACEHOLDER: av hâlâ telefonda simüle edildiği için ilerlemeyi telefon
--     bildiriyor. push_progress kaba hileyi sınırlar (tavanlar), tam koruma
--     Godot sunucusu barındırılınca gelir.

-- ---------------------------------------------------------------- tablolar

create table public.profiles (
	user_id uuid primary key references auth.users (id) on delete cascade,
	-- Oyunda görünen ad. Benzersiz değildir.
	nickname text not null check (char_length(nickname) between 3 and 12),
	-- Büyük/küçük harf farkı gözetmeyen karşılaştırma için.
	nickname_key text generated always as (lower(nickname)) stored,
	-- Gizli etiket: Kaan#3447. Ad + etiket ikilisi benzersizdir.
	tag smallint not null check (tag between 1000 and 9999),
	-- Kaç kez ad değiştirildi (ilk değişiklik ücretsiz).
	nickname_changes integer not null default 0,
	created_at timestamptz not null default now(),
	updated_at timestamptz not null default now(),
	unique (nickname_key, tag)
);

create table public.progress (
	user_id uuid not null references auth.users (id) on delete cascade,
	-- Aynı GUUDLAB ID ile birden çok oyun: her oyunun kendi kaydı.
	game text not null default 'cawdom',
	-- Oyunun kayıt biçimi (Cawdom: TestSave.data).
	data jsonb not null default '{}'::jsonb,
	-- Her yazmada bir artar; eski kopyanın yenisini ezmesini önler.
	rev integer not null default 0,
	updated_at timestamptz not null default now(),
	primary key (user_id, game)
);

-- Supabase public şemasındaki tablolara varsayılan olarak her yetkiyi verir;
-- burada yalnızca okuma bırakılır (RLS de yazmaya izin veren kural içermez).
revoke all on public.profiles, public.progress from anon, authenticated;
grant select on public.profiles, public.progress to authenticated;

alter table public.profiles enable row level security;
alter table public.progress enable row level security;

create policy "kendi profilini okur" on public.profiles
	for select to authenticated using (user_id = (select auth.uid()));
create policy "kendi ilerlemesini okur" on public.progress
	for select to authenticated using (user_id = (select auth.uid()));

-- ---------------------------------------------------------------- takma ad

-- PLACEHOLDER: kısa bir yasaklı kelime listesi. Gerçek süzgeç (daha geniş liste,
-- harf oyunları) mağazaya çıkmadan önce gelmeli.
create or replace function public._nickname_blocked(p_key text)
returns boolean
language sql
immutable
set search_path = ''
as $$
	select exists (
		select 1 from unnest(array[
			'amk', 'aq', 'orospu', 'piç', 'pic', 'sik', 'yarak', 'göt', 'got', 'ibne',
			'pezevenk', 'kahpe', 'fuck', 'shit', 'bitch', 'nigger', 'nigga', 'cunt',
			'admin', 'guudlab', 'moderator'
		]) as w
		where position(w in replace(p_key, ' ', '')) > 0
	);
$$;

-- Adı temizler, denetler ve oyuncuya (ad, etiket) verir. İlk çağrı profili
-- açar; sonrakiler adı değiştirir (ilki ücretsiz, sonra 'name_change_used').
-- Hata kodları: not_signed_in, bad_length, bad_chars, blocked, name_change_used,
-- no_free_tag.
create or replace function public.claim_nickname(p_name text)
returns table (nickname text, tag smallint)
language plpgsql
security definer
set search_path = ''
as $$
declare
	v_uid uuid := auth.uid();
	v_name text := btrim(regexp_replace(coalesce(p_name, ''), '\s+', ' ', 'g'));
	v_key text := lower(v_name);
	v_old public.profiles%rowtype;
	v_tag smallint;
	v_try integer := 0;
begin
	if v_uid is null then
		raise exception 'not_signed_in';
	end if;
	if char_length(v_name) < 3 or char_length(v_name) > 12 then
		raise exception 'bad_length';
	end if;
	-- Harf, rakam, boşluk, alt çizgi, tire ve nokta; # etiket için ayrılmıştır.
	if v_name !~ '^[[:alnum:] _.\-]+$' then
		raise exception 'bad_chars';
	end if;
	if public._nickname_blocked(v_key) then
		raise exception 'blocked';
	end if;

	select * into v_old from public.profiles p where p.user_id = v_uid for update;
	if found then
		if v_old.nickname = v_name then
			return query select v_old.nickname, v_old.tag;
			return;
		end if;
		if v_old.nickname_changes >= 1 then
			raise exception 'name_change_used';
		end if;
	end if;

	-- Etiketi korumaya çalış; o ad+etiket doluysa yenisini seç.
	v_tag := v_old.tag;
	while v_tag is null or exists (
		select 1 from public.profiles p
		where p.nickname_key = v_key and p.tag = v_tag and p.user_id <> v_uid
	) loop
		v_try := v_try + 1;
		if v_try > 40 then
			raise exception 'no_free_tag';
		end if;
		v_tag := (1000 + floor(random() * 9000))::smallint;
	end loop;

	if v_old.user_id is null then
		insert into public.profiles (user_id, nickname, tag) values (v_uid, v_name, v_tag);
	else
		update public.profiles p
		set nickname = v_name, tag = v_tag, nickname_changes = p.nickname_changes + 1, updated_at = now()
		where p.user_id = v_uid;
	end if;
	return query select v_name, v_tag;
end;
$$;

-- ---------------------------------------------------------------- ilerleme

-- Oyuncunun profili ve bu oyundaki kaydı tek seferde.
create or replace function public.get_my_account(p_game text default 'cawdom')
returns jsonb
language sql
stable
security definer
set search_path = ''
as $$
	select jsonb_build_object(
		'nickname', (select p.nickname from public.profiles p where p.user_id = auth.uid()),
		'tag', (select p.tag from public.profiles p where p.user_id = auth.uid()),
		'progress', (select g.data from public.progress g where g.user_id = auth.uid() and g.game = p_game),
		'rev', coalesce((select g.rev from public.progress g where g.user_id = auth.uid() and g.game = p_game), 0)
	);
$$;

-- Cihazdaki kaydı buluta yazar. `p_base_rev`, cihazın en son gördüğü rev'dir;
-- bulut ondan ileriyse 'stale' (cihaz önce buluttakini almalı).
-- PLACEHOLDER tavanlar: son yazmadan bu yana geçen dakikaya göre altın ve kupa
-- en çok şu kadar artabilir. Ekonomi netleşince ayarlanacak.
create or replace function public.push_progress(p_data jsonb, p_base_rev integer, p_game text default 'cawdom')
returns integer
language plpgsql
security definer
set search_path = ''
as $$
declare
	v_uid uuid := auth.uid();
	v_row public.progress%rowtype;
	v_minutes numeric;
	v_gold_gain bigint;
	v_trophy_gain bigint;
begin
	if v_uid is null then
		raise exception 'not_signed_in';
	end if;
	if jsonb_typeof(p_data) <> 'object' or octet_length(p_data::text) > 262144 then
		raise exception 'bad_data';
	end if;
	if coalesce((p_data ->> 'chapters_cleared')::numeric, 0) > 50 then
		raise exception 'too_much';
	end if;

	select * into v_row from public.progress g where g.user_id = v_uid and g.game = p_game for update;
	if found then
		if p_base_rev <> v_row.rev then
			raise exception 'stale';
		end if;
		v_minutes := greatest(extract(epoch from (now() - v_row.updated_at)) / 60.0, 0);
		v_gold_gain := coalesce((p_data ->> 'gold')::numeric, 0) - coalesce((v_row.data ->> 'gold')::numeric, 0);
		v_trophy_gain := coalesce((p_data ->> 'trophies')::numeric, 0) - coalesce((v_row.data ->> 'trophies')::numeric, 0);
		if v_gold_gain > 3000 + 400 * v_minutes or v_trophy_gain > 100 + 40 * v_minutes then
			raise exception 'too_much';
		end if;
		update public.progress g
		set data = p_data, rev = g.rev + 1, updated_at = now()
		where g.user_id = v_uid and g.game = p_game;
		return v_row.rev + 1;
	end if;

	-- İlk yazma: cihazdaki eski test kaydı buluta taşınır (bir kez, tavansız).
	insert into public.progress (user_id, game, data, rev) values (v_uid, p_game, p_data, 1);
	return 1;
end;
$$;

-- ---------------------------------------------------------------- hesap silme

-- App Store kuralı: hesap açtıran uygulama hesabı silmeyi de sunmalı.
-- auth.users satırı silinince profil ve ilerleme de silinir (cascade).
create or replace function public.delete_my_account()
returns void
language plpgsql
security definer
set search_path = ''
as $$
begin
	if auth.uid() is null then
		raise exception 'not_signed_in';
	end if;
	delete from auth.users where id = auth.uid();
end;
$$;

-- ---------------------------------------------------------------- yetkiler

revoke all on function public._nickname_blocked(text) from public, anon, authenticated;
revoke all on function public.claim_nickname(text) from public, anon;
revoke all on function public.get_my_account(text) from public, anon;
revoke all on function public.push_progress(jsonb, integer, text) from public, anon;
revoke all on function public.delete_my_account() from public, anon;
grant execute on function public.claim_nickname(text) to authenticated;
grant execute on function public.get_my_account(text) to authenticated;
grant execute on function public.push_progress(jsonb, integer, text) to authenticated;
grant execute on function public.delete_my_account() to authenticated;
