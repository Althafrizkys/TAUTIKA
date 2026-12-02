-- F6: Materi & tugas kelas, pengumpulan, penilaian dosen
create table if not exists public.class_items (
  id uuid primary key default gen_random_uuid(),
  class_id uuid not null references public.classes(id) on delete cascade,
  tipe text not null check (tipe in ('materi','tugas')),
  judul text not null,
  deskripsi text not null default '',
  deadline timestamptz,
  lampiran_url text,
  lampiran_nama text,
  created_by uuid not null references auth.users(id),
  created_at timestamptz not null default now()
);
create index if not exists class_items_class_idx on public.class_items(class_id, created_at desc);

create table if not exists public.submissions (
  id uuid primary key default gen_random_uuid(),
  item_id uuid not null references public.class_items(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  catatan text not null default '',
  lampiran_url text,
  lampiran_nama text,
  terlambat boolean not null default false,
  nilai int check (nilai between 0 and 100),
  feedback text,
  dinilai_at timestamptz,
  created_at timestamptz not null default now(),
  unique (item_id, user_id)
);

alter table public.class_items enable row level security;
alter table public.submissions enable row level security;

create policy "item_select_member" on public.class_items for select to authenticated
  using (public.is_member(class_id));
create policy "item_insert_dosen" on public.class_items for insert to authenticated
  with check (public.is_dosen_kelas(class_id) and created_by = auth.uid());
create policy "item_delete_dosen" on public.class_items for delete to authenticated
  using (public.is_dosen_kelas(class_id));
create policy "sub_select" on public.submissions for select to authenticated
  using (user_id = auth.uid()
         or exists (select 1 from public.class_items i where i.id = item_id and public.is_dosen_kelas(i.class_id)));

create or replace function public.kumpul_tugas(p_item uuid, p_catatan text, p_url text, p_nama text)
returns void language plpgsql security definer set search_path = public as $$
declare v record;
begin
  select * into v from public.class_items where id = p_item;
  if not found or v.tipe <> 'tugas' then raise exception 'Tugas tidak ditemukan'; end if;
  if not public.is_member(v.class_id) then raise exception 'Kamu bukan anggota kelas ini'; end if;
  if public.is_dosen_kelas(v.class_id) then raise exception 'Dosen tidak perlu mengumpulkan tugas'; end if;
  if exists (select 1 from public.submissions where item_id = p_item and user_id = auth.uid() and nilai is not null) then
    raise exception 'Tugas sudah dinilai, tidak dapat diubah';
  end if;
  insert into public.submissions (item_id, user_id, catatan, lampiran_url, lampiran_nama, terlambat)
  values (p_item, auth.uid(), coalesce(p_catatan,''), p_url, p_nama,
          v.deadline is not null and now() > v.deadline)
  on conflict (item_id, user_id) do update
    set catatan = excluded.catatan, lampiran_url = excluded.lampiran_url,
        lampiran_nama = excluded.lampiran_nama, terlambat = excluded.terlambat, created_at = now();
end $$;

create or replace function public.beri_nilai(p_sub uuid, p_nilai int, p_feedback text)
returns void language plpgsql security definer set search_path = public as $$
declare v_class uuid;
begin
  select i.class_id into v_class from public.submissions s join public.class_items i on i.id = s.item_id where s.id = p_sub;
  if v_class is null or not public.is_dosen_kelas(v_class) then raise exception 'Hanya dosen kelas yang dapat menilai'; end if;
  if p_nilai < 0 or p_nilai > 100 then raise exception 'Nilai harus 0 - 100'; end if;
  update public.submissions set nilai = p_nilai, feedback = nullif(trim(coalesce(p_feedback,'')),''), dinilai_at = now() where id = p_sub;
end $$;

create or replace function public.item_kelas(p_class uuid)
returns table (item_id uuid, tipe text, judul text, deskripsi text, deadline timestamptz, lampiran_url text,
  lampiran_nama text, created_at timestamptz, sudah_kumpul boolean, nilai int, jumlah_kumpul bigint)
language sql stable security definer set search_path = public as $$
  select i.id, i.tipe, i.judul, i.deskripsi, i.deadline, i.lampiran_url, i.lampiran_nama, i.created_at,
         exists (select 1 from public.submissions s where s.item_id = i.id and s.user_id = auth.uid()),
         (select s.nilai from public.submissions s where s.item_id = i.id and s.user_id = auth.uid()),
         (select count(*) from public.submissions s where s.item_id = i.id)
  from public.class_items i
  where i.class_id = p_class and public.is_member(p_class)
  order by i.created_at desc;
$$;

create or replace function public.kumpulan_tugas(p_item uuid)
returns table (sub_id uuid, user_id uuid, nama text, nim text, catatan text, lampiran_url text, lampiran_nama text,
  terlambat boolean, nilai int, feedback text, created_at timestamptz)
language plpgsql stable security definer set search_path = public as $$
declare v_class uuid;
begin
  select class_id into v_class from public.class_items where id = p_item;
  if v_class is null or not public.is_dosen_kelas(v_class) then raise exception 'Hanya dosen kelas'; end if;
  return query
    select s.id, s.user_id, pr.nama, pr.nim, s.catatan, s.lampiran_url, s.lampiran_nama, s.terlambat, s.nilai, s.feedback, s.created_at
    from public.submissions s join public.profiles pr on pr.id = s.user_id
    where s.item_id = p_item order by s.created_at;
end $$;

create or replace function public.pengumpulan_saya(p_item uuid)
returns table (catatan text, lampiran_url text, lampiran_nama text, terlambat boolean, nilai int, feedback text, created_at timestamptz)
language sql stable security definer set search_path = public as $$
  select s.catatan, s.lampiran_url, s.lampiran_nama, s.terlambat, s.nilai, s.feedback, s.created_at
  from public.submissions s where s.item_id = p_item and s.user_id = auth.uid();
$$;

revoke execute on function public.kumpul_tugas(uuid,text,text,text), public.beri_nilai(uuid,int,text),
  public.item_kelas(uuid), public.kumpulan_tugas(uuid), public.pengumpulan_saya(uuid) from anon, public;
grant execute on function public.kumpul_tugas(uuid,text,text,text), public.beri_nilai(uuid,int,text),
  public.item_kelas(uuid), public.kumpulan_tugas(uuid), public.pengumpulan_saya(uuid) to authenticated;
