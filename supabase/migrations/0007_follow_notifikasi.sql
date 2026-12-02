-- F7: Follow, notifikasi (trigger), statistik profil, pencarian pengguna, deadline mendatang
create table if not exists public.follows (
  follower_id uuid not null references auth.users(id) on delete cascade,
  following_id uuid not null references auth.users(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (follower_id, following_id),
  check (follower_id <> following_id)
);
create index if not exists follows_following_idx on public.follows(following_id);

create table if not exists public.notifications (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  tipe text not null,
  judul text not null,
  isi text not null default '',
  ref_id uuid,
  dibaca boolean not null default false,
  created_at timestamptz not null default now()
);
create index if not exists notif_user_idx on public.notifications(user_id, created_at desc);

alter table public.follows enable row level security;
alter table public.notifications enable row level security;

create policy "follows_select" on public.follows for select to authenticated using (true);
create policy "follows_insert" on public.follows for insert to authenticated with check (follower_id = auth.uid());
create policy "follows_delete" on public.follows for delete to authenticated using (follower_id = auth.uid());
create policy "notif_select" on public.notifications for select to authenticated using (user_id = auth.uid());
create policy "notif_update" on public.notifications for update to authenticated using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "notif_delete" on public.notifications for delete to authenticated using (user_id = auth.uid());

-- Trigger pembuat notifikasi (security definer; klien tidak punya policy insert)
create or replace function public.trg_notif_follow() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_nama text;
begin
  select nama into v_nama from public.profiles where id = new.follower_id;
  insert into public.notifications (user_id, tipe, judul, isi, ref_id)
  values (new.following_id, 'follow', 'Pengikut baru', coalesce(v_nama,'Seseorang') || ' mulai mengikuti kamu', new.follower_id);
  return new;
end $$;
create trigger notif_follow after insert on public.follows for each row execute function public.trg_notif_follow();

create or replace function public.trg_notif_komentar() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_owner uuid; v_judul text; v_nama text;
begin
  select user_id, judul into v_owner, v_judul from public.posts where id = new.post_id;
  if v_owner is null or v_owner = new.user_id then return new; end if;
  select nama into v_nama from public.profiles where id = new.user_id;
  insert into public.notifications (user_id, tipe, judul, isi, ref_id)
  values (v_owner, 'komentar', 'Komentar baru', coalesce(v_nama,'Seseorang') || ' mengomentari "' || v_judul || '"', new.post_id);
  return new;
end $$;
create trigger notif_komentar after insert on public.comments for each row execute function public.trg_notif_komentar();

create or replace function public.trg_notif_item_kelas() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_kelas text;
begin
  select nama into v_kelas from public.classes where id = new.class_id;
  insert into public.notifications (user_id, tipe, judul, isi, ref_id)
  select m.user_id, 'kelas', case when new.tipe='tugas' then 'Tugas baru' else 'Materi baru' end,
         new.judul || ' di kelas ' || coalesce(v_kelas,''), new.class_id
  from public.class_members m where m.class_id = new.class_id and m.user_id <> new.created_by;
  return new;
end $$;
create trigger notif_item_kelas after insert on public.class_items for each row execute function public.trg_notif_item_kelas();

create or replace function public.trg_notif_nilai() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_judul text;
begin
  if new.nilai is not null and (old.nilai is distinct from new.nilai) then
    select judul into v_judul from public.class_items where id = new.item_id;
    insert into public.notifications (user_id, tipe, judul, isi, ref_id)
    values (new.user_id, 'nilai', 'Tugas dinilai', 'Nilai ' || new.nilai || ' untuk "' || coalesce(v_judul,'') || '"', new.item_id);
  end if;
  return new;
end $$;
create trigger notif_nilai after update on public.submissions for each row execute function public.trg_notif_nilai();

revoke execute on function public.trg_notif_follow(), public.trg_notif_komentar(), public.trg_notif_item_kelas(), public.trg_notif_nilai() from anon, authenticated, public;

create or replace function public.profil_statistik(p_user uuid)
returns table (id uuid, nama text, username text, jurusan text, bio text, avatar_url text, role text,
  pengikut bigint, mengikuti bigint, postingan bigint, saya_mengikuti boolean)
language sql stable security definer set search_path = public as $$
  select pr.id, pr.nama, pr.username, pr.jurusan, pr.bio, pr.avatar_url, pr.role,
    (select count(*) from public.follows f where f.following_id = pr.id),
    (select count(*) from public.follows f where f.follower_id = pr.id),
    (select count(*) from public.posts p where p.user_id = pr.id and public.bisa_lihat_post(p.id)),
    exists (select 1 from public.follows f where f.follower_id = auth.uid() and f.following_id = pr.id)
  from public.profiles pr where pr.id = p_user;
$$;

create or replace function public.daftar_follow(p_user uuid, p_jenis text)
returns table (user_id uuid, nama text, username text, jurusan text, avatar_url text, saya_mengikuti boolean)
language sql stable security definer set search_path = public as $$
  select pr.id, pr.nama, pr.username, pr.jurusan, pr.avatar_url,
    exists (select 1 from public.follows x where x.follower_id = auth.uid() and x.following_id = pr.id)
  from public.follows f
  join public.profiles pr on pr.id = case when p_jenis = 'pengikut' then f.follower_id else f.following_id end
  where (p_jenis = 'pengikut' and f.following_id = p_user) or (p_jenis <> 'pengikut' and f.follower_id = p_user)
  order by f.created_at desc;
$$;

create or replace function public.cari_pengguna(p_cari text)
returns table (user_id uuid, nama text, username text, jurusan text, avatar_url text, saya_mengikuti boolean)
language sql stable security definer set search_path = public as $$
  select pr.id, pr.nama, pr.username, pr.jurusan, pr.avatar_url,
    exists (select 1 from public.follows x where x.follower_id = auth.uid() and x.following_id = pr.id)
  from public.profiles pr
  where pr.id <> auth.uid()
    and (coalesce(p_cari,'') = '' or pr.nama ilike '%' || p_cari || '%' or pr.username ilike '%' || p_cari || '%')
  order by pr.nama limit 50;
$$;

create or replace function public.deadline_mendatang()
returns table (item_id uuid, class_id uuid, judul text, kelas_nama text, deadline timestamptz)
language sql stable security definer set search_path = public as $$
  select i.id, i.class_id, i.judul, c.nama, i.deadline
  from public.class_items i
  join public.classes c on c.id = i.class_id
  join public.class_members m on m.class_id = i.class_id and m.user_id = auth.uid()
  where i.tipe = 'tugas' and i.deadline between now() and now() + interval '7 days'
    and c.dosen_id <> auth.uid()
    and not exists (select 1 from public.submissions s where s.item_id = i.id and s.user_id = auth.uid())
  order by i.deadline;
$$;

revoke execute on function public.profil_statistik(uuid), public.daftar_follow(uuid,text), public.cari_pengguna(text),
  public.deadline_mendatang() from anon, public;
grant execute on function public.profil_statistik(uuid), public.daftar_follow(uuid,text), public.cari_pengguna(text),
  public.deadline_mendatang() to authenticated;
