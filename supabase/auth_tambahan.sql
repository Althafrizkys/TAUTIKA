-- Jalankan di Supabase: SQL Editor -> New query -> Run

create unique index profiles_nim_unik on public.profiles (nim) where nim is not null;

create function public.email_dari_nim(p_nim text)
returns text language sql security definer set search_path = public, auth as $$
  select u.email::text from auth.users u
  join public.profiles p on p.id = u.id
  where p.nim = p_nim limit 1
$$;

grant execute on function public.email_dari_nim(text) to anon, authenticated;
