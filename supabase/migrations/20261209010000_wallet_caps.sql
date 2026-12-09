-- Cüzdan tavanları: Sezon Yolu (PR #112) kayda `wallet` alanı ekler
-- ({feathers, gems, level_points}). push_progress bu alanların artışını da
-- son yazmadan geçen süreye göre sınırlar. PLACEHOLDER sayılar; ekonomi
-- netleşince ayarlanacak. Mavi Elmas (gems) ileride tamamen sunucuda verilecek.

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
	v_key text;
	v_gain numeric;
	v_cap numeric;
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
		-- Cüzdan (Sezon Yolu, PR #112): Mavi Tüy, Mavi Elmas, Seviye Puanı.
		-- PLACEHOLDER tavanlar; Mavi Elmas premium olduğu için en sıkısı.
		foreach v_key in array array['feathers', 'gems', 'level_points'] loop
			v_gain := coalesce((p_data -> 'wallet' ->> v_key)::numeric, 0)
				- coalesce((v_row.data -> 'wallet' ->> v_key)::numeric, 0);
			v_cap := case v_key
				when 'gems' then 100 + 20 * v_minutes
				when 'feathers' then 300 + 60 * v_minutes
				else 600 + 120 * v_minutes
			end;
			if v_gain > v_cap then
				raise exception 'too_much';
			end if;
		end loop;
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
