-- 0003: bucket publik untuk foto profil dan lampiran (tugas, kuis, materi)
insert into storage.buckets (id, name, public)
values ('avatars', 'avatars', true), ('lampiran', 'lampiran', true)
on conflict (id) do nothing;

-- user hanya boleh mengelola file di folder miliknya (nama folder = id user)
create policy "avatars: upload ke folder sendiri" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "avatars: ubah file sendiri" on storage.objects
  for update to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "avatars: hapus file sendiri" on storage.objects
  for delete to authenticated
  using (bucket_id = 'avatars' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "lampiran: upload ke folder sendiri" on storage.objects
  for insert to authenticated
  with check (bucket_id = 'lampiran' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "lampiran: ubah file sendiri" on storage.objects
  for update to authenticated
  using (bucket_id = 'lampiran' and (storage.foldername(name))[1] = auth.uid()::text);

create policy "lampiran: hapus file sendiri" on storage.objects
  for delete to authenticated
  using (bucket_id = 'lampiran' and (storage.foldername(name))[1] = auth.uid()::text);
