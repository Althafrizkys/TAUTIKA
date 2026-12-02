-- F5: Kuis lengkap (multi soal, timer, penilaian otomatis, leaderboard)

alter table public.posts add column if not exists kuis_durasi int; -- menit, null = tanpa batas

create table if not exists public.quiz_questions (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  urutan int not null,
  pertanyaan text not null,
  opsi jsonb not null,
  jawaban_benar int not null,
  unique (post_id, urutan)
);

create table if not exists public.quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  benar int not null,
  total int not null,
  skor int not null,
  durasi_detik int,
  created_at timestamptz not null default now()
);
create index if not exists quiz_attempts_post_idx on public.quiz_attempts(post_id, skor desc);

alter table public.quiz_questions enable row level security;
alter table public.quiz_attempts enable row level security;

-- Soal (beserta kunci) hanya bisa dibaca langsung oleh pembuat kuis.
create policy "soal_owner_select" on public.quiz_questions for select to authenticated
  using (exists (select 1 from public.posts p where p.id = post_id and p.user_id = auth.uid()));
-- Riwayat percobaan: milik sendiri atau pembuat kuis.
create policy "attempt_select" on public.quiz_attempts for select to authenticated
  using (user_id = auth.uid()
         or exists (select 1 from public.posts p where p.id = post_id and p.user_id = auth.uid()));
-- insert/update/delete tidak diizinkan langsung; lewat RPC security definer.

create or replace function public.bisa_lihat_post(p_post uuid)
returns boolean language sql stable security definer set search_path = public as $$
  select exists (
    select 1 from public.posts p
    where p.id = p_post
      and (p.visibilitas = 'publik'
           or p.user_id = auth.uid()
           or (p.class_id is not null and public.is_member(p.class_id)))
  );
$$;

