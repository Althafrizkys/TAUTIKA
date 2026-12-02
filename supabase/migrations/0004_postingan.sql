-- 0004: postingan (tugas & kuis), like, komentar, simpan (bookmark)

create table public.posts (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  tipe text not null check (tipe in ('tugas', 'kuis')),
  judul text not null,
  deskripsi text not null default '',
  mata_kuliah text,
  visibilitas text not null default 'publik' check (visibilitas in ('publik', 'kelas')),
  class_id uuid references public.classes(id) on delete cascade,
  lampiran_url text,
  lampiran_nama text,
  created_at timestamptz not null default now(),
  constraint kelas_wajib_diisi check (visibilitas <> 'kelas' or class_id is not null)
);
create index posts_user_idx on public.posts (user_id, created_at desc);
create index posts_created_idx on public.posts (created_at desc);

create table public.likes (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

create table public.comments (
  id uuid primary key default gen_random_uuid(),
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  isi text not null check (char_length(trim(isi)) > 0),
  created_at timestamptz not null default now()
);
create index comments_post_idx on public.comments (post_id, created_at);

create table public.bookmarks (
  post_id uuid not null references public.posts(id) on delete cascade,
  user_id uuid not null references public.profiles(id) on delete cascade,
  created_at timestamptz not null default now(),
  primary key (post_id, user_id)
);

alter table public.posts enable row level security;
alter table public.likes enable row level security;
alter table public.comments enable row level security;
alter table public.bookmarks enable row level security;

-- posts: publik, milik sendiri, atau kelas yang diikuti
create policy "posts: lihat" on public.posts for select to authenticated
  using (visibilitas = 'publik' or user_id = auth.uid()
         or (visibilitas = 'kelas' and public.is_member(class_id)));
create policy "posts: buat sendiri" on public.posts for insert to authenticated
  with check (user_id = auth.uid()
              and (visibilitas = 'publik' or public.is_member(class_id)));
create policy "posts: ubah sendiri" on public.posts for update to authenticated
  using (user_id = auth.uid()) with check (user_id = auth.uid());
create policy "posts: hapus sendiri" on public.posts for delete to authenticated
  using (user_id = auth.uid());

-- likes & comments: hanya pada postingan yang bisa dilihat
create policy "likes: lihat" on public.likes for select to authenticated
  using (exists (select 1 from public.posts p where p.id = likes.post_id));
create policy "likes: tambah sendiri" on public.likes for insert to authenticated
  with check (user_id = auth.uid()
              and exists (select 1 from public.posts p where p.id = likes.post_id));
create policy "likes: hapus sendiri" on public.likes for delete to authenticated
  using (user_id = auth.uid());

create policy "comments: lihat" on public.comments for select to authenticated
  using (exists (select 1 from public.posts p where p.id = comments.post_id));
create policy "comments: tambah sendiri" on public.comments for insert to authenticated
  with check (user_id = auth.uid()
              and exists (select 1 from public.posts p where p.id = comments.post_id));
create policy "comments: hapus sendiri" on public.comments for delete to authenticated
  using (user_id = auth.uid());

-- bookmark bersifat pribadi
create policy "bookmarks: lihat sendiri" on public.bookmarks for select to authenticated
  using (user_id = auth.uid());
create policy "bookmarks: tambah sendiri" on public.bookmarks for insert to authenticated
  with check (user_id = auth.uid()
              and exists (select 1 from public.posts p where p.id = bookmarks.post_id));
create policy "bookmarks: hapus sendiri" on public.bookmarks for delete to authenticated
  using (user_id = auth.uid());

-- feed / pencarian / detail / profil / tersimpan dalam satu fungsi
create function public.feed_posts(
  p_tipe text default null,
  p_cari text default null,
  p_user uuid default null,
  p_simpan boolean default false,
  p_post uuid default null,
  p_limit int default 50
)
returns table (
  post_id uuid, user_id uuid, penulis_nama text, penulis_username text, penulis_avatar text,
  tipe text, judul text, deskripsi text, mata_kuliah text, visibilitas text,
  class_id uuid, kelas_nama text, lampiran_url text, lampiran_nama text,
  created_at timestamptz, jumlah_like bigint, jumlah_komentar bigint,
  sudah_like boolean, sudah_simpan boolean
)
language sql stable security invoker set search_path = public as $$
  select p.id, p.user_id, pr.nama, pr.username, pr.avatar_url,
         p.tipe, p.judul, p.deskripsi, p.mata_kuliah, p.visibilitas,
         p.class_id, (select c.nama from public.classes c where c.id = p.class_id),
         p.lampiran_url, p.lampiran_nama, p.created_at,
         (select count(*) from public.likes l where l.post_id = p.id),
         (select count(*) from public.comments k where k.post_id = p.id),
         exists (select 1 from public.likes l where l.post_id = p.id and l.user_id = auth.uid()),
         exists (select 1 from public.bookmarks b where b.post_id = p.id and b.user_id = auth.uid())
  from public.posts p
  join public.profiles pr on pr.id = p.user_id
  where (p_post is null or p.id = p_post)
    and (p_tipe is null or p.tipe = p_tipe)
    and (p_user is null or p.user_id = p_user)
    and (p_cari is null or p_cari = ''
         or p.judul ilike '%' || p_cari || '%'
         or p.deskripsi ilike '%' || p_cari || '%'
         or p.mata_kuliah ilike '%' || p_cari || '%'
         or pr.nama ilike '%' || p_cari || '%')
    and (not p_simpan or exists (
         select 1 from public.bookmarks b where b.post_id = p.id and b.user_id = auth.uid()))
  order by p.created_at desc
  limit p_limit
$$;

create function public.komentar_post(p_post uuid)
returns table (
  komentar_id uuid, user_id uuid, penulis_nama text, penulis_avatar text,
  isi text, created_at timestamptz
)
language sql stable security invoker set search_path = public as $$
  select k.id, k.user_id, pr.nama, pr.avatar_url, k.isi, k.created_at
  from public.comments k
  join public.profiles pr on pr.id = k.user_id
  where k.post_id = p_post
  order by k.created_at
$$;

revoke execute on function public.feed_posts(text, text, uuid, boolean, uuid, int) from public, anon;
revoke execute on function public.komentar_post(uuid) from public, anon;
grant execute on function public.feed_posts(text, text, uuid, boolean, uuid, int) to authenticated;
grant execute on function public.komentar_post(uuid) to authenticated;
