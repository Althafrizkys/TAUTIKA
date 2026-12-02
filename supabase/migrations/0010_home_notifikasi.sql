-- F10: beranda menampilkan materi/tugas kelas, hitungan notifikasi, notifikasi kuis & pengumpulan
create or replace function public.item_kelas_saya(p_item uuid default null, p_limit int default 50)
returns table (item_id uuid, class_id uuid, kelas_nama text, tipe text, judul text, deskripsi text,
  deadline timestamptz, lampiran_url text, lampiran_nama text, created_at timestamptz,
  sudah_kumpul boolean, nilai int, jumlah_kumpul bigint, saya_dosen boolean)
language sql stable security definer set search_path = public as $$
  select i.id, i.class_id, c.nama, i.tipe, i.judul, i.deskripsi, i.deadline, i.lampiran_url, i.lampiran_nama, i.created_at,
    exists (select 1 from public.submissions s where s.item_id = i.id and s.user_id = auth.uid()),
    (select s.nilai from public.submissions s where s.item_id = i.id and s.user_id = auth.uid()),
    (select count(*) from public.submissions s where s.item_id = i.id),
    c.dosen_id = auth.uid()
  from public.class_items i
  join public.classes c on c.id = i.class_id
  where (public.is_member(i.class_id) or c.dosen_id = auth.uid())
    and (p_item is null or i.id = p_item)
  order by i.created_at desc
  limit p_limit;
$$;

create or replace function public.jumlah_notif_baru()
returns int language sql stable security invoker set search_path = public as $$
  select count(*)::int from public.notifications where user_id = auth.uid() and not dibaca;
$$;

create or replace function public.trg_notif_item_kelas() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_kelas text;
begin
  select nama into v_kelas from public.classes where id = new.class_id;
  insert into public.notifications (user_id, tipe, judul, isi, ref_id)
  select m.user_id, 'kelas', case when new.tipe='tugas' then 'Tugas baru' else 'Materi baru' end,
         new.judul || ' di kelas ' || coalesce(v_kelas,''), new.id
  from public.class_members m where m.class_id = new.class_id and m.user_id <> new.created_by;
  return new;
end $$;

update public.notifications n set ref_id = i.id
from public.class_items i
where n.tipe = 'kelas' and n.ref_id = i.class_id and n.isi like i.judul || ' di kelas %';

create or replace function public.trg_notif_post_kelas() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_kelas text; v_nama text;
begin
  if new.visibilitas <> 'kelas' or new.class_id is null then return new; end if;
  select nama into v_kelas from public.classes where id = new.class_id;
  select nama into v_nama from public.profiles where id = new.user_id;
  insert into public.notifications (user_id, tipe, judul, isi, ref_id)
  select m.user_id, 'post', case when new.tipe='kuis' then 'Kuis baru' else 'Postingan kelas baru' end,
         coalesce(v_nama,'Seseorang') || ' membagikan "' || new.judul || '" di kelas ' || coalesce(v_kelas,''), new.id
  from public.class_members m where m.class_id = new.class_id and m.user_id <> new.user_id;
  return new;
end $$;
drop trigger if exists notif_post_kelas on public.posts;
create trigger notif_post_kelas after insert on public.posts for each row execute function public.trg_notif_post_kelas();

create or replace function public.trg_notif_kumpul() returns trigger
language plpgsql security definer set search_path = public as $$
declare v_judul text; v_dosen uuid; v_nama text;
begin
  select i.judul, c.dosen_id into v_judul, v_dosen
  from public.class_items i join public.classes c on c.id = i.class_id where i.id = new.item_id;
  select nama into v_nama from public.profiles where id = new.user_id;
  if v_dosen is not null and v_dosen <> new.user_id then
    insert into public.notifications (user_id, tipe, judul, isi, ref_id)
    values (v_dosen, 'kumpul', 'Pengumpulan tugas',
            coalesce(v_nama,'Mahasiswa') || ' mengumpulkan "' || coalesce(v_judul,'') || '"'
            || case when new.terlambat then ' (terlambat)' else '' end, new.item_id);
  end if;
  return new;
end $$;
drop trigger if exists notif_kumpul on public.submissions;
create trigger notif_kumpul after insert on public.submissions for each row execute function public.trg_notif_kumpul();

revoke execute on function public.trg_notif_post_kelas(), public.trg_notif_kumpul(), public.trg_notif_item_kelas() from anon, authenticated, public;
revoke execute on function public.item_kelas_saya(uuid,int), public.jumlah_notif_baru() from anon, public;
grant execute on function public.item_kelas_saya(uuid,int), public.jumlah_notif_baru() to authenticated;
