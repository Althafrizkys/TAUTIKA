-- F8: perketat keamanan setelah audit (get_advisors)
-- handle_new_user hanya dipakai trigger auth, tidak perlu bisa dipanggil via REST/RPC.
revoke execute on function public.handle_new_user() from anon, authenticated, public;
