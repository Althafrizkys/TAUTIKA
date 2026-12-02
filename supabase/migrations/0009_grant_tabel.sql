-- RLS tetap menjadi penjaga; GRANT hanya membuka hak dasar untuk role authenticated.
grant select, update on public.profiles to authenticated;
grant select on public.classes, public.class_members to authenticated;
grant select, insert, update, delete on public.posts to authenticated;
grant select, insert, delete on public.likes, public.bookmarks to authenticated;
grant select, insert, delete on public.comments to authenticated;
grant select, insert, delete on public.class_items to authenticated;
grant select on public.submissions, public.quiz_questions, public.quiz_attempts to authenticated;
grant select, insert, delete on public.follows to authenticated;
grant select, update, delete on public.notifications to authenticated;
