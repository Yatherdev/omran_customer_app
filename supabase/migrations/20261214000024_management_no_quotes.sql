-- The manager does not issue quotes.
--
-- management was granted issue_quote by 20261208000033 to support a manager
-- quote screen that was never wired into the app (and has since been deleted).
-- Quoting belongs to the employee area: owner, expert, customer_service.
--
-- Nothing else changes: the functions, their guards and the other roles stay
-- exactly as they are.

delete from public.role_permissions
 where role = 'management'
   and permission = 'issue_quote';
