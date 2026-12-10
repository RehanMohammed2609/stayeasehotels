-- StayEase COMPLETE RESET + INSTALL
-- WARNING: This deletes ALL objects and data in the public schema, including profiles,
-- hotels, room types, bookings, reviews, messages, rewards, and public-schema functions/views.
-- It does NOT delete Supabase Auth users in auth.users. Back up your project before running.
drop schema if exists public cascade;
create schema public authorization pg_database_owner;
grant usage on schema public to postgres, anon, authenticated, service_role;
grant all on schema public to postgres, service_role;

create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  role text not null default 'customer' check (role in ('customer','hotel_owner','admin')),
  staycoins integer not null default 0 check (staycoins >= 0),
  eligible_message_count integer not null default 0 check (eligible_message_count >= 0),
  community_suspended_until timestamptz,
  community_banned boolean not null default false,
  created_at timestamptz not null default now()
);
alter table public.profiles add column if not exists role text not null default 'customer';
alter table public.profiles add column if not exists staycoins integer not null default 0;
alter table public.profiles add column if not exists eligible_message_count integer not null default 0;
alter table public.profiles add column if not exists community_suspended_until timestamptz;
alter table public.profiles add column if not exists community_banned boolean not null default false;
alter table public.profiles add column if not exists requested_role text not null default 'customer' check (requested_role in ('customer','hotel_owner'));
do $$ begin if not exists(select 1 from pg_constraint where conname='profiles_role_check') then alter table public.profiles add constraint profiles_role_check check(role in ('customer','hotel_owner','admin')); end if; end $$;

create table if not exists public.hotels (
  id uuid primary key default gen_random_uuid(),
  owner_id uuid references public.profiles(id) on delete set null,
  name text not null,
  location text not null,
  category text not null,
  description text,
  image_url text,
  rating numeric(2,1) default 0,
  published boolean not null default true,
  created_at timestamptz not null default now()
);
alter table public.hotels add column if not exists owner_id uuid references public.profiles(id) on delete set null;
alter table public.hotels add column if not exists published boolean not null default true;

create table if not exists public.room_types (
  id uuid primary key default gen_random_uuid(),
  hotel_id uuid not null references public.hotels(id) on delete cascade,
  name text not null,
  bedrooms integer not null default 1 check (bedrooms between 1 and 4),
  price_per_night numeric(10,2) not null check (price_per_night >= 0)
);
create table if not exists public.bookings (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references auth.users(id) on delete cascade,
  hotel_id uuid not null references public.hotels(id),
  room_type_id uuid not null references public.room_types(id),
  room_count integer not null check (room_count between 1 and 10),
  check_in date not null,
  check_out date not null,
  total_price numeric(12,2) not null check (total_price >= 0),
  status text not null default 'upcoming' check (status in ('upcoming','completed','cancelled')),
  created_at timestamptz not null default now(), check (check_out > check_in)
);
create table if not exists public.reviews (
  id uuid primary key default gen_random_uuid(),
  booking_id uuid not null unique references public.bookings(id) on delete cascade,
  user_id uuid not null references auth.users(id) on delete cascade,
  hotel_id uuid not null references public.hotels(id) on delete cascade,
  rating integer not null check (rating between 1 and 5),
  review_text text not null,
  created_at timestamptz not null default now()
);

create or replace function public.validate_booking_transition() returns trigger language plpgsql set search_path=public as $$
begin
 if new.status='completed' and old.status<>'completed' and new.check_out>current_date then
   raise exception 'A booking can be marked completed only after its check-out date.';
 end if;
 return new;
end; $$;
drop trigger if exists validate_booking_transition_trigger on public.bookings;
create trigger validate_booking_transition_trigger before update of status on public.bookings for each row execute function public.validate_booking_transition();

-- Canonical amenity dictionary and per-hotel assignments.
create table if not exists public.amenity_catalog (
  id uuid primary key default gen_random_uuid(),
  name text not null unique,
  synonyms text[] not null default '{}'
);
create table if not exists public.hotel_amenities (
  hotel_id uuid not null references public.hotels(id) on delete cascade,
  amenity_id uuid not null references public.amenity_catalog(id) on delete cascade,
  primary key (hotel_id, amenity_id)
);
insert into public.amenity_catalog(name,synonyms) values
('Pets Allowed',array['pets','pet friendly','pet-friendly','dogs allowed','cats allowed','dog friendly']),
('Queen-Sized Bed',array['queen bed','queen mattress','queen sized bed']),
('King-Sized Bed',array['king bed','king mattress','king sized bed']),
('Swimming Pool',array['pool','swimming','swimming pools']),
('Spa',array['wellness centre','wellness center','massage facilities','wellness','massage']),
('Gym',array['fitness centre','fitness center','work out','workout','exercise']),
('Free Wi-Fi',array['wifi','wi-fi','internet','free internet','wireless internet']),
('Free Breakfast',array['breakfast included','complimentary breakfast']),
('Airport Shuttle',array['airport transfer','airport transport','airport pickup','shuttle']),
('Parking',array['car park','free parking']),
('Sea View',array['sea-facing','ocean view','beach view']),
('Mountain View',array['mountain views','hill view']),
('Family Friendly',array['family hotel','kids friendly']),
('Restaurant',array['dining']),('Room Service',array['in room dining']),
('Air Conditioning',array['ac','aircon']),('Wheelchair Accessible',array['accessible','wheelchair access'])
on conflict(name) do update set synonyms=excluded.synonyms;

create table if not exists public.community_messages (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  body text not null check (char_length(body) between 1 and 1500),
  reply_to_id uuid references public.community_messages(id) on delete set null,
  status text not null default 'visible' check (status in ('visible','flagged','deleted')),
  flagged_reason text,
  created_at timestamptz not null default now()
);
create index if not exists community_messages_created_idx on public.community_messages(created_at desc);
alter table public.community_messages add column if not exists reply_to_id uuid references public.community_messages(id) on delete set null;
create table if not exists public.community_reports (
  id uuid primary key default gen_random_uuid(),
  message_id uuid not null references public.community_messages(id) on delete cascade,
  reporter_id uuid not null references public.profiles(id) on delete cascade,
  reason text not null,
  status text not null default 'open' check (status in ('open','reviewed','dismissed','actioned')),
  created_at timestamptz not null default now(), unique(message_id,reporter_id)
);
create table if not exists public.community_blocked_terms (
  term text primary key,
  active boolean not null default true
);
insert into public.community_blocked_terms(term) values
('fuck'),('shit'),('bitch'),('asshole'),('bastard'),('cunt')
on conflict(term) do nothing;
create table if not exists public.community_rewards (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  message_milestone integer not null,
  coins_awarded integer not null default 1 check (coins_awarded=1),
  created_at timestamptz not null default now(), unique(user_id,message_milestone)
);

-- Profile creation is tied to the authenticated identity; public signups are customers.
create or replace function public.handle_new_user() returns trigger language plpgsql security definer set search_path=public as $$
begin
  insert into public.profiles(id,full_name,role,requested_role)
  values(new.id, coalesce(new.raw_user_meta_data->>'full_name',''), 'customer', case when new.raw_user_meta_data->>'requested_role'='hotel_owner' then 'hotel_owner' else 'customer' end)
  on conflict(id) do nothing;
  return new;
end; $$;
drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created after insert on auth.users for each row execute procedure public.handle_new_user();

-- Restore profile rows for Auth users who existed before this reset.
insert into public.profiles(id, full_name)
select id, coalesce(raw_user_meta_data->>'full_name','')
from auth.users
on conflict(id) do nothing;

create or replace function public.is_admin() returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.profiles where id=auth.uid() and role='admin'); $$;
create or replace function public.can_manage_hotel(hid uuid) returns boolean language sql stable security definer set search_path=public as $$
 select exists(select 1 from public.hotels where id=hid and owner_id=auth.uid()) or public.is_admin(); $$;

-- Secure send endpoint: rate limits, duplicate detection, profanity warning enforcement,
-- server-side eligibility and milestone grants. Frontend cannot write reward balances.
create or replace function public.send_community_message(p_body text, p_confirm_language boolean default false, p_reply_to uuid default null)
returns public.community_messages language plpgsql security definer set search_path=public as $$
declare v_uid uuid:=auth.uid(); v_body text:=btrim(coalesce(p_body,'')); v_msg public.community_messages; v_prohibited boolean:=false;
begin
 if v_uid is null then raise exception 'Sign in to participate.'; end if;
 if char_length(v_body)<1 or char_length(v_body)>1500 then raise exception 'Message must be 1–1500 characters.'; end if;
 if exists(select 1 from public.profiles where id=v_uid and (community_banned or (community_suspended_until is not null and community_suspended_until>now()))) then raise exception 'Your community access is currently restricted.'; end if;
 if (select count(*) from public.community_messages where user_id=v_uid and created_at>now()-interval '60 seconds' and status<>'deleted')>=5 then raise exception 'Rate limit reached. Please wait before sending another message.'; end if;
 if exists(select 1 from public.community_messages where user_id=v_uid and lower(body)=lower(v_body) and created_at>now()-interval '24 hours' and status<>'deleted') then raise exception 'Repeated messages are not allowed.'; end if;
 select exists(select 1 from public.community_blocked_terms t where t.active and position(lower(t.term) in lower(v_body))>0) into v_prohibited;
 if p_reply_to is not null and not exists(select 1 from public.community_messages where id=p_reply_to and status='visible') then raise exception 'The message you are replying to is no longer available.'; end if;
 if v_prohibited and not p_confirm_language then raise exception 'LANGUAGE_WARNING: Please revise this message or confirm that you understand the community language rules.'; end if;
 insert into public.community_messages(user_id,body,reply_to_id,status,flagged_reason)
 values(v_uid,v_body,p_reply_to,case when v_prohibited then 'flagged' else 'visible' end,
 case when v_prohibited then 'Prohibited language review' else null end)
 returning * into v_msg;
 if v_msg.status='visible' then
   update public.profiles set eligible_message_count=eligible_message_count+1 where id=v_uid;
   insert into public.community_rewards(user_id,message_milestone)
   select v_uid, eligible_message_count from public.profiles where id=v_uid and eligible_message_count>0 and eligible_message_count%10=0
   on conflict(user_id,message_milestone) do nothing;
   update public.profiles p set staycoins=staycoins+1 where p.id=v_uid and exists(select 1 from public.community_rewards r where r.user_id=v_uid and r.message_milestone=p.eligible_message_count);
 end if;
 return v_msg;
end; $$;

create or replace function public.create_booking(p_hotel_id uuid,p_room_type_id uuid,p_room_count integer,p_check_in date,p_check_out date)
returns public.bookings language plpgsql security definer set search_path=public as $$
declare v_uid uuid:=auth.uid(); v_price numeric(10,2); v_booking public.bookings; v_nights integer;
begin
 if v_uid is null then raise exception 'Sign in to book a hotel.'; end if;
 if p_room_count not between 1 and 10 or p_check_in is null or p_check_out is null or p_check_out<=p_check_in or p_check_in<current_date then raise exception 'Please provide valid stay dates and room quantity.'; end if;
 if not exists(select 1 from public.hotels where id=p_hotel_id and published=true) then raise exception 'This hotel is not currently available for booking.'; end if;
 select price_per_night into v_price from public.room_types where id=p_room_type_id and hotel_id=p_hotel_id;
 if v_price is null then raise exception 'Selected room type does not belong to this hotel.'; end if;
 v_nights:=p_check_out-p_check_in;
 insert into public.bookings(user_id,hotel_id,room_type_id,room_count,check_in,check_out,total_price)
 values(v_uid,p_hotel_id,p_room_type_id,p_room_count,p_check_in,p_check_out,v_price*p_room_count*v_nights) returning * into v_booking;
 return v_booking;
end; $$;

create or replace function public.report_community_message(p_message_id uuid,p_reason text)
returns void language plpgsql security definer set search_path=public as $$
begin
 if auth.uid() is null then raise exception 'Sign in to report a message.'; end if;
 insert into public.community_reports(message_id,reporter_id,reason) values(p_message_id,auth.uid(),left(coalesce(p_reason,'Other'),500)) on conflict(message_id,reporter_id) do nothing;
 update public.community_messages set status='flagged',flagged_reason='Reported by community' where id=p_message_id and status='visible';
end; $$;

create or replace function public.moderate_community_message(p_message_id uuid,p_action text,p_user_id uuid default null,p_suspend_until timestamptz default null)
returns void language plpgsql security definer set search_path=public as $$
begin
 if not public.is_admin() then raise exception 'Admin permission required.'; end if;
 if p_action='delete' then update public.community_messages set status='deleted' where id=p_message_id; update public.community_reports set status='actioned' where message_id=p_message_id;
 elsif p_action='restore' then update public.community_messages set status='visible',flagged_reason=null where id=p_message_id; update public.community_reports set status='reviewed' where message_id=p_message_id;
 elsif p_action='suspend' and p_user_id is not null then update public.profiles set community_suspended_until=p_suspend_until where id=p_user_id; update public.community_reports set status='actioned' where message_id in(select id from public.community_messages where user_id=p_user_id);
 elsif p_action='ban' and p_user_id is not null then update public.profiles set community_banned=true where id=p_user_id; update public.community_reports set status='actioned' where message_id in(select id from public.community_messages where user_id=p_user_id);
 else raise exception 'Unsupported moderation action.'; end if;
end; $$;

-- Recalculate eligible-message totals and coin balance if a message is later flagged/deleted.
create or replace function public.reconcile_staycoins() returns trigger language plpgsql security definer set search_path=public as $$
declare v_count integer;
begin
 if old.status is distinct from new.status then
   select count(*) into v_count from public.community_messages where user_id=new.user_id and status='visible';
   update public.profiles set eligible_message_count=v_count,staycoins=floor(v_count/10.0)::integer where id=new.user_id;
   delete from public.community_rewards where user_id=new.user_id and message_milestone>v_count;
 end if;
 return new;
end; $$;
drop trigger if exists community_message_status_reconcile on public.community_messages;
create trigger community_message_status_reconcile after update of status on public.community_messages for each row execute function public.reconcile_staycoins();

-- Remove permissive starter policies before applying the stricter integrated policies.
drop policy if exists "Hotels are viewable by everyone" on public.hotels;
drop policy if exists "Room types are viewable by everyone" on public.room_types;
drop policy if exists "Users view own bookings" on public.bookings;
drop policy if exists "Users create own bookings" on public.bookings;
drop policy if exists "Users update own bookings" on public.bookings;
drop policy if exists "Public can read positive reviews" on public.reviews;
drop policy if exists "Users review own completed bookings" on public.reviews;
drop policy if exists "Users can update own reviews" on public.reviews;
drop policy if exists "Users can delete own reviews" on public.reviews;

-- RLS
alter table public.profiles enable row level security;
alter table public.hotels enable row level security;
alter table public.room_types enable row level security;
alter table public.bookings enable row level security;
alter table public.reviews enable row level security;
alter table public.amenity_catalog enable row level security;
alter table public.hotel_amenities enable row level security;
alter table public.community_messages enable row level security;
alter table public.community_reports enable row level security;
alter table public.community_rewards enable row level security;
alter table public.community_blocked_terms enable row level security;
drop policy if exists "Users view own profile" on public.profiles;
drop policy if exists "Users insert own profile" on public.profiles;
drop policy if exists "Users update own profile" on public.profiles;
create policy "Profiles visible to authenticated community" on public.profiles for select to authenticated using (true);
revoke select on public.profiles from anon, authenticated;
grant select(id,full_name,role,staycoins) on public.profiles to authenticated;
create policy "Users update own profile name only" on public.profiles for update to authenticated using(auth.uid()=id) with check(auth.uid()=id);
revoke update on public.profiles from anon, authenticated;
grant update(full_name) on public.profiles to authenticated;
create policy "Hotels published or owned visible" on public.hotels for select using(published=true or owner_id=auth.uid() or public.is_admin());
create policy "Owners create hotels" on public.hotels for insert to authenticated with check(owner_id=auth.uid() and exists(select 1 from public.profiles where id=auth.uid() and role in ('hotel_owner','admin')));
create policy "Owners update own hotels" on public.hotels for update to authenticated using(owner_id=auth.uid() or public.is_admin()) with check(owner_id=auth.uid() or public.is_admin());
create policy "Owners delete own hotels" on public.hotels for delete to authenticated using(owner_id=auth.uid() or public.is_admin());
create policy "Room types public read" on public.room_types for select using(exists(select 1 from public.hotels h where h.id=hotel_id and (h.published or h.owner_id=auth.uid() or public.is_admin())));
create policy "Owners manage room types" on public.room_types for all to authenticated using(public.can_manage_hotel(hotel_id)) with check(public.can_manage_hotel(hotel_id));
create policy "Bookings customer or hotel owner read" on public.bookings for select to authenticated using(user_id=auth.uid() or public.can_manage_hotel(hotel_id));
-- Booking creation is restricted to the server-side RPC below.
revoke insert on public.bookings from anon, authenticated;
create policy "Bookings owner/admin update" on public.bookings for update to authenticated using(public.can_manage_hotel(hotel_id)) with check(public.can_manage_hotel(hotel_id));
create policy "Reviews public read" on public.reviews for select using(true);
create policy "Customer review own completed stay" on public.reviews for insert to authenticated with check(auth.uid()=user_id and exists(select 1 from public.bookings b where b.id=booking_id and b.user_id=auth.uid() and b.hotel_id=reviews.hotel_id and b.status='completed'));
create policy "Review author update/delete" on public.reviews for update to authenticated using(auth.uid()=user_id) with check(auth.uid()=user_id);
create policy "Review author delete" on public.reviews for delete to authenticated using(auth.uid()=user_id);
create policy "Amenity catalog readable" on public.amenity_catalog for select using(true);
create policy "Hotel amenities readable" on public.hotel_amenities for select using(exists(select 1 from public.hotels h where h.id=hotel_id and h.published));
create policy "Owners manage hotel amenities" on public.hotel_amenities for all to authenticated using(public.can_manage_hotel(hotel_id)) with check(public.can_manage_hotel(hotel_id));
create policy "Community visible messages" on public.community_messages for select to authenticated using(status='visible' or user_id=auth.uid() or public.is_admin());
create policy "Community reports admin read" on public.community_reports for select to authenticated using(public.is_admin() or reporter_id=auth.uid());
create policy "Community blocked terms admin manage" on public.community_blocked_terms for all to authenticated using(public.is_admin()) with check(public.is_admin());
create policy "Community rewards owner read" on public.community_rewards for select to authenticated using(user_id=auth.uid() or public.is_admin());
-- Explicit API grants; RLS remains the authorization boundary.
grant select on public.hotels,public.room_types,public.amenity_catalog,public.hotel_amenities to anon,authenticated;
grant insert,update,delete on public.hotels,public.room_types,public.hotel_amenities to authenticated;
grant select on public.bookings,public.reviews,public.community_messages,public.community_reports,public.community_rewards to authenticated;
revoke update on public.bookings from authenticated;
grant update(status) on public.bookings to authenticated;
grant insert,update,delete on public.reviews to authenticated;
grant select,insert,update,delete on public.community_blocked_terms to authenticated;
-- No client insert/update/delete policies for messages, rewards, reports or protected profile counters.
revoke all on function public.send_community_message(text,boolean,uuid) from public;
grant execute on function public.send_community_message(text,boolean,uuid) to authenticated;
revoke all on function public.create_booking(uuid,uuid,integer,date,date) from public;
grant execute on function public.create_booking(uuid,uuid,integer,date,date) to authenticated;
revoke all on function public.report_community_message(uuid,text) from public;
grant execute on function public.report_community_message(uuid,text) to authenticated;
revoke all on function public.moderate_community_message(uuid,text,uuid,timestamptz) from public;
grant execute on function public.moderate_community_message(uuid,text,uuid,timestamptz) to authenticated;
revoke all on function public.can_manage_hotel(uuid) from public;
grant execute on function public.can_manage_hotel(uuid) to authenticated;
revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to authenticated;
-- Realtime publication for live chat. Ignore if already included.
do $$ begin alter publication supabase_realtime add table public.community_messages; exception when duplicate_object then null; when undefined_object then null; end $$;

-- Owner analytics use underlying bookings/reviews RLS; this view exposes aggregates by hotel.
create or replace view public.owner_hotel_analytics with (security_invoker=true) as
select h.id as hotel_id,h.owner_id,h.name,
 (select count(*) from public.bookings b where b.hotel_id=h.id) as booking_count,
 (select coalesce(sum(b.total_price),0) from public.bookings b where b.hotel_id=h.id and b.status<>'cancelled') as gross_revenue,
 (select coalesce(avg(r.rating),0)::numeric(3,2) from public.reviews r where r.hotel_id=h.id) as average_rating,
 (select count(*) from public.reviews r where r.hotel_id=h.id) as review_count
from public.hotels h;





-- ============================================================
-- STAYEASE FOLLOW-UP FIXES: OWNER NAME MATCH, SHOWCASE ADMIN,
-- CHAT REALTIME, AND STAYCOIN BOOKING DISCOUNTS
-- ============================================================

ALTER TABLE public.hotels ADD COLUMN IF NOT EXISTS owner_name TEXT;
ALTER TABLE public.bookings ADD COLUMN IF NOT EXISTS price_before_discount NUMERIC(12,2) NOT NULL DEFAULT 0;
ALTER TABLE public.bookings ADD COLUMN IF NOT EXISTS discount_amount NUMERIC(12,2) NOT NULL DEFAULT 0;
ALTER TABLE public.bookings ADD COLUMN IF NOT EXISTS staycoins_used INTEGER NOT NULL DEFAULT 0;

-- Profile names are immutable from the browser, so name matching cannot be self-edited.
REVOKE UPDATE(full_name) ON public.profiles FROM authenticated;

CREATE OR REPLACE FUNCTION public.can_manage_hotel(hid UUID)
RETURNS BOOLEAN
LANGUAGE SQL STABLE SECURITY DEFINER
SET search_path = public
AS $$
    SELECT public.is_admin() OR EXISTS (
        SELECT 1 FROM public.hotels h
        JOIN public.profiles p ON p.id = auth.uid()
        WHERE h.id = hid AND p.role = 'hotel_owner'
          AND (h.owner_id = auth.uid() OR
               (NULLIF(BTRIM(h.owner_name), '') IS NOT NULL
                AND LOWER(BTRIM(h.owner_name)) = LOWER(BTRIM(p.full_name))))
    );
$$;

DROP POLICY IF EXISTS "Hotels published or owned visible" ON public.hotels;
CREATE POLICY "Hotels published or owned visible"
ON public.hotels FOR SELECT
USING (published = TRUE OR public.can_manage_hotel(id));

DROP POLICY IF EXISTS "Owners update own hotels" ON public.hotels;
CREATE POLICY "Owners update own hotels"
ON public.hotels FOR UPDATE TO authenticated
USING (public.can_manage_hotel(id)) WITH CHECK (public.can_manage_hotel(id));

DROP POLICY IF EXISTS "Owners delete own hotels" ON public.hotels;
CREATE POLICY "Owners delete own hotels"
ON public.hotels FOR DELETE TO authenticated
USING (public.can_manage_hotel(id));

DROP POLICY IF EXISTS "Owners manage room types" ON public.room_types;
CREATE POLICY "Owners manage room types"
ON public.room_types FOR ALL TO authenticated
USING (public.can_manage_hotel(hotel_id)) WITH CHECK (public.can_manage_hotel(hotel_id));

DROP POLICY IF EXISTS "Owners manage hotel amenities" ON public.hotel_amenities;
CREATE POLICY "Owners manage hotel amenities"
ON public.hotel_amenities FOR ALL TO authenticated
USING (public.can_manage_hotel(hotel_id)) WITH CHECK (public.can_manage_hotel(hotel_id));

-- Replace this placeholder with the exact email of the one existing account named admin.
UPDATE public.profiles p
SET role = 'admin'
FROM auth.users u
WHERE u.id = p.id
  AND LOWER(u.email) = LOWER('REPLACE_WITH_ADMIN_ACCOUNT_EMAIL');

-- Demote any other account previously marked admin; this account alone remains admin.
UPDATE public.profiles p
SET role = 'customer'
FROM auth.users u
WHERE u.id = p.id
  AND p.role = 'admin'
  AND LOWER(u.email) <> LOWER('REPLACE_WITH_ADMIN_ACCOUNT_EMAIL');

-- Only an administrator should approve owners by setting role='hotel_owner'.
-- The hotel's owner_name must match the approved profile full_name.

DROP FUNCTION IF EXISTS public.create_booking(UUID,UUID,INTEGER,DATE,DATE);
DROP FUNCTION IF EXISTS public.create_booking(UUID,UUID,INTEGER,DATE,DATE,BOOLEAN);

CREATE FUNCTION public.create_booking(
    p_hotel_id UUID,
    p_room_type_id UUID,
    p_room_count INTEGER,
    p_check_in DATE,
    p_check_out DATE,
    p_redeem_staycoins BOOLEAN DEFAULT FALSE
)
RETURNS public.bookings
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
    v_uid UUID := auth.uid();
    v_price NUMERIC(10,2);
    v_subtotal NUMERIC(12,2);
    v_discount NUMERIC(12,2) := 0;
    v_coins INTEGER := 0;
    v_balance INTEGER := 0;
    v_nights INTEGER;
    v_booking public.bookings;
BEGIN
    IF v_uid IS NULL THEN RAISE EXCEPTION 'Sign in to book a hotel.'; END IF;
    IF p_room_count NOT BETWEEN 1 AND 10 OR p_check_in IS NULL OR p_check_out IS NULL
       OR p_check_out <= p_check_in OR p_check_in < CURRENT_DATE THEN
        RAISE EXCEPTION 'Please provide valid stay dates and room quantity.';
    END IF;
    IF NOT EXISTS (SELECT 1 FROM public.hotels WHERE id=p_hotel_id AND published=TRUE) THEN
        RAISE EXCEPTION 'This hotel is not currently available for booking.';
    END IF;
    SELECT price_per_night INTO v_price FROM public.room_types
    WHERE id=p_room_type_id AND hotel_id=p_hotel_id;
    IF v_price IS NULL THEN RAISE EXCEPTION 'Selected room type does not belong to this hotel.'; END IF;

    v_nights := p_check_out-p_check_in;
    v_subtotal := v_price*p_room_count*v_nights;
    SELECT staycoins INTO v_balance FROM public.profiles WHERE id=v_uid FOR UPDATE;

    IF COALESCE(p_redeem_staycoins,FALSE) AND v_balance >= 500 THEN
        -- 500 StayCoins = ₹500 discount, in 500-coin blocks, capped at 20% of subtotal.
        v_coins := LEAST((v_balance/500)*500, FLOOR((v_subtotal*0.20)/500)::INTEGER*500);
        v_discount := v_coins::NUMERIC;
    END IF;

    INSERT INTO public.bookings(
        user_id,hotel_id,room_type_id,room_count,check_in,check_out,
        total_price,price_before_discount,discount_amount,staycoins_used
    ) VALUES (
        v_uid,p_hotel_id,p_room_type_id,p_room_count,p_check_in,p_check_out,
        v_subtotal-v_discount,v_subtotal,v_discount,v_coins
    ) RETURNING * INTO v_booking;

    IF v_coins > 0 THEN
        UPDATE public.profiles SET staycoins=staycoins-v_coins WHERE id=v_uid;
    END IF;
    RETURN v_booking;
END;
$$;

REVOKE ALL ON FUNCTION public.create_booking(UUID,UUID,INTEGER,DATE,DATE,BOOLEAN) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.create_booking(UUID,UUID,INTEGER,DATE,DATE,BOOLEAN) TO authenticated;

-- Enable Supabase Realtime publication for chat messages.
DO $$
BEGIN
    ALTER PUBLICATION supabase_realtime ADD TABLE public.community_messages;
EXCEPTION WHEN duplicate_object THEN NULL;
WHEN undefined_object THEN NULL;
END;
$$;

-- Make owner analytics return only the owner's matched/assigned hotel rows.
CREATE OR REPLACE VIEW public.owner_hotel_analytics
WITH (security_invoker=TRUE) AS
SELECT h.id AS hotel_id,h.owner_id,h.name,
 (SELECT COUNT(*) FROM public.bookings b WHERE b.hotel_id=h.id) AS booking_count,
 (SELECT COALESCE(SUM(b.total_price),0) FROM public.bookings b WHERE b.hotel_id=h.id AND b.status<>'cancelled') AS gross_revenue,
 (SELECT COALESCE(AVG(r.rating),0)::NUMERIC(3,2) FROM public.reviews r WHERE r.hotel_id=h.id) AS average_rating,
 (SELECT COUNT(*) FROM public.reviews r WHERE r.hotel_id=h.id) AS review_count
FROM public.hotels h
WHERE public.is_admin() OR public.can_manage_hotel(h.id);

GRANT SELECT ON public.owner_hotel_analytics TO authenticated;
ALTER TABLE public.community_messages REPLICA IDENTITY FULL;
