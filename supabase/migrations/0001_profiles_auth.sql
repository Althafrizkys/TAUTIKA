-- 0001: profil pengguna + auto-buat profil saat register + login via NIM
create table public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  nama text not null,
  username text unique,
  nim text,
  jurusan text default 'Informatika',
  bio text default '',
  avatar_url text,
  role text not null default 'mahasiswa' check (role in ('mahasiswa','dosen')),
  created_at timestamptz default now()
);

alter table public.profiles enable row level security;

create policy "profil bisa dilihat semua user login"
  on public.profiles for select to authenticated using (true);

create policy "user hanya edit profil sendiri"
  on public.profiles for update to authenticated
  using (auth.uid() = id) with check (auth.uid() = id);

create function public.handle_new_user()
returns trigger language plpgsql security definer set search_path = public as $$
begin
  insert into public.profiles (id, nama, nim, role, username)
  values (
    new.id,
    coalesce(new.raw_user_meta_data->>'nama', 'Pengguna'),
    new.raw_user_meta_data->>'nim',
    coalesce(new.raw_user_meta_data->>'role', 'mahasiswa'),
    split_part(new.email, '@', 1)
  );
  return new;
end; $$;

create trigger on_auth_user_created
  after insert on auth.users
  for each row execute function public.handle_new_user();

create unique index profiles_nim_unik on public.profiles (nim) where nim is not null;

create function public.email_dari_nim(p_nim text)
returns text language sql security definer set search_path = public, auth as $$
  select u.email::text from auth.users u
  join public.profiles p on p.id = u.id
  where p.nim = p_nim limit 1
$$;

grant execute on function public.email_dari_nim(text) to anon, authenticated;
