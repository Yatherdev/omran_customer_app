-- ---------------------------------------------------------------------------
-- دوال مش المفروض تتاح لـanon.
--
-- delete_my_account وensure_general_conversation وget_auth_flags كانت
-- بتتنفذ لـanon (PUBLIC execute). الدوال نفسها بتتحقق من auth.uid() وبترفض،
-- لكن السطح ما يستاهلش يبقى مفتوح: أي حد معاه الـanon key يقدر يناديها.
-- ---------------------------------------------------------------------------

begin;

revoke execute on function public.delete_my_account() from anon, public;
revoke execute on function public.ensure_general_conversation() from anon, public;
revoke execute on function public.get_auth_flags() from anon, public;

grant execute on function public.delete_my_account() to authenticated;
grant execute on function public.ensure_general_conversation() to authenticated;
grant execute on function public.get_auth_flags() to authenticated;

commit;
