create or replace function public.buat_kuis(
  p_judul text, p_deskripsi text, p_mk text, p_visibilitas text,
  p_class uuid, p_durasi int, p_soal jsonb)
returns uuid language plpgsql security definer set search_path = public as $$
declare
  v_id uuid;
  v_item jsonb;
  v_i int := 0;
begin
  if auth.uid() is null then raise exception 'Belum login'; end if;
  if coalesce(trim(p_judul),'') = '' then raise exception 'Judul wajib diisi'; end if;
  if jsonb_typeof(p_soal) <> 'array' or jsonb_array_length(p_soal) = 0 then
    raise exception 'Kuis minimal punya 1 soal';
  end if;
  if p_visibilitas not in ('publik','kelas') then raise exception 'Visibilitas tidak valid'; end if;
  if p_visibilitas = 'kelas' and (p_class is null or not public.is_member(p_class)) then
    raise exception 'Kamu bukan anggota kelas tujuan';
  end if;

  insert into public.posts (user_id, tipe, judul, deskripsi, mata_kuliah, visibilitas, class_id, kuis_durasi)
  values (auth.uid(), 'kuis', trim(p_judul), coalesce(p_deskripsi,''), nullif(trim(coalesce(p_mk,'')),''),
          p_visibilitas, case when p_visibilitas='kelas' then p_class end, nullif(p_durasi,0))
  returning id into v_id;

  for v_item in select * from jsonb_array_elements(p_soal) loop
    v_i := v_i + 1;
    if jsonb_array_length(v_item->'opsi') < 2 then raise exception 'Soal % butuh minimal 2 opsi', v_i; end if;
    insert into public.quiz_questions (post_id, urutan, pertanyaan, opsi, jawaban_benar)
    values (v_id, v_i, v_item->>'pertanyaan', v_item->'opsi', (v_item->>'benar')::int);
  end loop;
  return v_id;
end $$;

-- Soal untuk dikerjakan: TANPA kunci jawaban.
create or replace function public.soal_kuis(p_post uuid)
returns table (durasi int, urutan int, pertanyaan text, opsi jsonb)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.bisa_lihat_post(p_post) then raise exception 'Kuis tidak dapat diakses'; end if;
  return query
    select p.kuis_durasi, q.urutan, q.pertanyaan, q.opsi
    from public.quiz_questions q join public.posts p on p.id = q.post_id
    where q.post_id = p_post order by q.urutan;
end $$;

-- Kirim jawaban: p_jawaban = array indeks pilihan (-1 jika kosong), urut sesuai soal.
create or replace function public.kirim_kuis(p_post uuid, p_jawaban jsonb, p_durasi int)
returns jsonb language plpgsql security definer set search_path = public as $$
declare
  v_total int; v_benar int := 0; v_skor int; v_review jsonb := '[]'::jsonb; r record; v_pilih int;
begin
  if auth.uid() is null then raise exception 'Belum login'; end if;
  if not public.bisa_lihat_post(p_post) then raise exception 'Kuis tidak dapat diakses'; end if;
  select count(*) into v_total from public.quiz_questions where post_id = p_post;
  if v_total = 0 then raise exception 'Kuis belum punya soal'; end if;

  for r in select * from public.quiz_questions where post_id = p_post order by urutan loop
    v_pilih := coalesce((p_jawaban->>(r.urutan-1))::int, -1);
    if v_pilih = r.jawaban_benar then v_benar := v_benar + 1; end if;
    v_review := v_review || jsonb_build_object(
      'urutan', r.urutan, 'pertanyaan', r.pertanyaan, 'opsi', r.opsi,
      'pilihan', v_pilih, 'benar', r.jawaban_benar);
  end loop;
  v_skor := round(v_benar * 100.0 / v_total);

  insert into public.quiz_attempts (post_id, user_id, benar, total, skor, durasi_detik)
  values (p_post, auth.uid(), v_benar, v_total, v_skor, p_durasi);

  return jsonb_build_object('benar', v_benar, 'total', v_total, 'skor', v_skor, 'review', v_review);
end $$;

-- Skor terbaik tiap peserta, urut skor tertinggi lalu tercepat.
create or replace function public.leaderboard_kuis(p_post uuid)
returns table (user_id uuid, nama text, avatar_url text, skor int, durasi_detik int, jumlah_coba bigint)
language plpgsql stable security definer set search_path = public as $$
begin
  if not public.bisa_lihat_post(p_post) then raise exception 'Kuis tidak dapat diakses'; end if;
  return query
    select distinct on (a.user_id) a.user_id, pr.nama, pr.avatar_url, a.skor, a.durasi_detik,
           (select count(*) from public.quiz_attempts x where x.post_id = p_post and x.user_id = a.user_id)
    from public.quiz_attempts a join public.profiles pr on pr.id = a.user_id
    where a.post_id = p_post
    order by a.user_id, a.skor desc, a.durasi_detik asc nulls last;
end $$;

create or replace function public.riwayat_kuis_saya()
returns table (attempt_id uuid, post_id uuid, judul text, skor int, benar int, total int, durasi_detik int, created_at timestamptz)
language sql stable security definer set search_path = public as $$
  select a.id, a.post_id, p.judul, a.skor, a.benar, a.total, a.durasi_detik, a.created_at
  from public.quiz_attempts a join public.posts p on p.id = a.post_id
  where a.user_id = auth.uid() order by a.created_at desc limit 50;
$$;

grant execute on function public.bisa_lihat_post(uuid), public.buat_kuis(text,text,text,text,uuid,int,jsonb),
  public.soal_kuis(uuid), public.kirim_kuis(uuid,jsonb,int), public.leaderboard_kuis(uuid),
  public.riwayat_kuis_saya() to authenticated;
revoke execute on function public.bisa_lihat_post(uuid), public.buat_kuis(text,text,text,text,uuid,int,jsonb),
  public.soal_kuis(uuid), public.kirim_kuis(uuid,jsonb,int), public.leaderboard_kuis(uuid),
  public.riwayat_kuis_saya() from anon, public;
