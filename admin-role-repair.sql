-- DEPRECATED: Admin role assignment is included in supabase-consolidated-migration.sql.
-- This older standalone script is retained for historical reference only.
-- STAYEASE ADMIN ROLE REPAIR
-- Run after the base schema. This grants admin only to the specified account.
DO $$
DECLARE v_id uuid;
BEGIN
 SELECT id INTO v_id FROM auth.users WHERE lower(email)=lower('rishit11105@gmail.com');
 IF v_id IS NULL THEN
   RAISE EXCEPTION 'No Supabase Auth user found for rishit11105@gmail.com. Create the account first.';
 END IF;
 UPDATE public.profiles SET role='customer' WHERE role='admin' AND id<>v_id;
 INSERT INTO public.profiles(id,full_name,role,requested_role)
 SELECT u.id,coalesce(u.raw_user_meta_data->>'full_name','admin'),'admin','customer'
 FROM auth.users u WHERE u.id=v_id
 ON CONFLICT(id) DO UPDATE SET role='admin';
END $$;
