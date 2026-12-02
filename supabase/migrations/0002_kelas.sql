-- 0002: kelas & anggota kelas

create table public.classes (
  id uuid primary key default gen_random_uuid(),
  nama text not null,
  kode text not null unique,
  deskripsi text not null default '',
  dosen_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now()
);

create table public.class_members (
  class_id uuid not null references public.classes(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  joined_at timestamptz not null default now(),
  primary key (class_id, user_id)
);

alter table public.classes enable row level security;
alter table public.class_members enable row level security;

-- cek apakah user login adalah anggota kelas (dipakai di policy)
create function public.is_member(p_class uuid)
returns boolean language sql security definer stable set search_path = public as $$
  select exists (
    select 1 from public.class_members
    where class_id = p_class and user_id = auth.uid()
  )
$$;

create function public.is_dosen_kelas(p_class uuid)
returns boolean language sql security definer stable set search_path = public as $$
  select exists (
    select 1 from public.classes
    where id = p_class and dosen_id = auth.uid()
  )
$$;

create policy "lihat kelas yang diikuti" on public.classes
  for select to authenticated using (public.is_member(id));

create policy "lihat keanggotaan sendiri" on public.class_members
  for select to authenticated using (user_id = auth.uid());

create policy "keluar dari kelas" on public.class_members
  for delete to authenticated using (user_id = auth.uid());

-- dosen membuat kelas (kode dibuat otomatis)
create function public.buat_kelas(p_nama text, p_deskripsi text default '')
returns public.classes
language plpgsql security definer set search_path = public as $$
declare
  v_role text;
  v_kode text;
  v_kelas public.classes;
begin
  select role into v_role from public.profiles where id = auth.uid();
  if v_role is distinct from 'dosen' then
    raise exception 'Hanya dosen yang bisa membuat kelas';
  end if;

  loop
    v_kode := upper(substr(md5(random()::text || clock_timestamp()::text), 1, 6));
    exit when not exists (select 1 from public.classes where kode = v_kode);
  end loop;

  insert into public.classes (nama, kode, deskripsi, dosen_id)
  values (trim(p_nama), v_kode, coalesce(p_deskripsi, ''), auth.uid())
  returning * into v_kelas;

  insert into public.class_members (class_id, user_id) values (v_kelas.id, auth.uid());
  return v_kelas;
end;
$$;

-- gabung kelas pakai kode
create function public.gabung_kelas(p_kode text)
returns uuid
language plpgsql security definer set search_path = public as $$
declare v_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Belum login';
  end if;

  select id into v_id from public.classes where kode = upper(trim(p_kode));
  if v_id is null then
    raise exception 'Kode kelas tidak ditemukan';
  end if;

  insert into public.class_members (class_id, user_id)
  values (v_id, auth.uid())
  on conflict do nothing;

  return v_id;
end;
$$;

-- daftar kelas milik user login
create function public.kelas_saya()
returns table (
  kelas_id uuid, kelas_nama text, kelas_kode text, kelas_deskripsi text,
  dosen_nama text, jumlah_anggota bigint, saya_dosen boolean
)
language sql security definer stable set search_path = public as $$
  select c.id, c.nama, c.kode, c.deskripsi, p.nama,
         (select count(*) from public.class_members x where x.class_id = c.id),
         (c.dosen_id = auth.uid())
  from public.class_members m
  join public.classes c on c.id = m.class_id
  join public.profiles p on p.id = c.dosen_id
  where m.user_id = auth.uid()
  order by c.created_at desc
$$;

-- daftar anggota satu kelas (hanya kalau user anggota kelas itu)
create function public.anggota_kelas(p_class uuid)
returns table (anggota_id uuid, anggota_nama text, anggota_nim text, anggota_role text)
language sql security definer stable set search_path = public as $$
  select p.id, p.nama, p.nim, p.role
  from public.class_members m
  join public.profiles p on p.id = m.user_id
  where m.class_id = p_class
    and public.is_member(p_class)
  order by (p.role = 'dosen') desc, p.nama
$$;

-- hanya user login yang boleh memanggil fungsi
revoke execute on function public.is_member(uuid) from public, anon;
revoke execute on function public.is_dosen_kelas(uuid) from public, anon;
revoke execute on function public.buat_kelas(text, text) from public, anon;
revoke execute on function public.gabung_kelas(text) from public, anon;
revoke execute on function public.kelas_saya() from public, anon;
revoke execute on function public.anggota_kelas(uuid) from public, anon;
grant execute on function public.is_member(uuid) to authenticated;
grant execute on function public.is_dosen_kelas(uuid) to authenticated;
grant execute on function public.buat_kelas(text, text) to authenticated;
grant execute on function public.gabung_kelas(text) to authenticated;
grant execute on function public.kelas_saya() to authenticated;
grant execute on function public.anggota_kelas(uuid) to authenticated;
