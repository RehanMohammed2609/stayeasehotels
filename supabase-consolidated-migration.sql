-- StayEase consolidated, NON-DESTRUCTIVE production repair migration
-- Run in Supabase SQL Editor after backing up the project.
-- Does not drop tables, users, bookings, reviews, hotels, or existing data.
-- Requires the existing tables from the supplied StayEase schema.

begin;

-- 1. Extend existing records without replacing existing data.
alter table public.hotels add column if not exists owner_name text;
alter table public.bookings add column if not exists price_before_discount numeric(12,2) not null default 0;
alter table public.bookings add column if not exists discount_amount numeric(12,2) not null default 0;
alter table public.bookings add column if not exists staycoins_used integer not null default 0;
alter table public.bookings add column if not exists nights integer generated always as (check_out - check_in) stored;

update public.bookings
set price_before_discount = total_price
where price_before_discount = 0 and total_price > 0 and discount_amount = 0;

create index if not exists bookings_user_created_idx on public.bookings(user_id, created_at desc);
create index if not exists bookings_hotel_created_idx on public.bookings(hotel_id, created_at desc);
create index if not exists reviews_hotel_created_idx on public.reviews(hotel_id, created_at desc);
create index if not exists reviews_booking_idx on public.reviews(booking_id);

-- A ledger records rewards and redemptions separately. Existing balances are preserved.
create table if not exists public.staycoin_transactions (
  id uuid primary key default gen_random_uuid(),
  user_id uuid not null references public.profiles(id) on delete cascade,
  amount integer not null check (amount <> 0),
  transaction_type text not null check (transaction_type in ('community_reward','booking_redemption','adjustment')),
  reference_id uuid,
  description text,
  created_at timestamptz not null default now()
);
create unique index if not exists staycoin_reward_once_idx
  on public.staycoin_transactions(user_id, reference_id, transaction_type)
  where transaction_type='community_reward' and reference_id is not null;
create index if not exists staycoin_transactions_user_idx
  on public.staycoin_transactions(user_id, created_at desc);

-- 2. Trust only the authenticated database identity and an approved profile role.
create or replace function public.is_admin()
returns boolean language sql stable security definer set search_path=public,auth as $$
  select exists(select 1 from public.profiles p where p.id=auth.uid() and p.role='admin');
$$;

create or replace function public.can_manage_hotel(hid uuid)
returns boolean language sql stable security definer set search_path=public,auth as $$
  select public.is_admin() or exists (
    select 1 from public.hotels h
    join public.profiles p on p.id=auth.uid()
    where h.id=hid and p.role='hotel_owner'
      and (h.owner_id=auth.uid()
        or (nullif(btrim(h.owner_name),'') is not null
            and lower(btrim(h.owner_name))=lower(btrim(p.full_name))))
  );
$$;

-- Prevent users from changing protected profile data or reading other customers' balances.
revoke all on public.profiles from anon,authenticated;
grant select(id,full_name,role,staycoins,eligible_message_count,community_suspended_until,community_banned,created_at)
  on public.profiles to authenticated;

-- Assign the showcase admin using the real Supabase Auth email.
do $$
declare v_admin_id uuid;
begin
  select id into v_admin_id from auth.users where lower(email)=lower('rishit11105@gmail.com');
  if v_admin_id is null then
    raise exception 'Create/sign up rishit11105@gmail.com in Supabase Auth before running this migration.';
  end if;
  insert into public.profiles(id,full_name,role,requested_role)
  select u.id,coalesce(u.raw_user_meta_data->>'full_name','StayEase Administrator'),'admin','customer'
  from auth.users u where u.id=v_admin_id
  on conflict(id) do update set role='admin';

  update public.profiles p set role='customer'
  from auth.users u
  where u.id=p.id and p.role='admin' and u.id<>v_admin_id;
end $$;

-- 3. Secure booking creation. Prices, ownership, discounts and user IDs are database-derived.
create or replace function public.create_booking(
  p_hotel_id uuid,
  p_room_type_id uuid,
  p_room_count integer,
  p_check_in date,
  p_check_out date,
  p_redeem_staycoins boolean default false
)
returns public.bookings
language plpgsql security definer set search_path=public,auth as $$
declare
  v_uid uuid := auth.uid();
  v_price numeric(10,2);
  v_subtotal numeric(12,2);
  v_discount numeric(12,2) := 0;
  v_coins integer := 0;
  v_balance integer := 0;
  v_booking public.bookings;
  v_nights integer;
begin
  if v_uid is null then raise exception 'Sign in to book a hotel.'; end if;
  if p_room_count not between 1 and 10 or p_check_in is null or p_check_out is null
     or p_check_out<=p_check_in or p_check_in<current_date then
    raise exception 'Please provide valid stay dates and room quantity.';
  end if;
  if not exists(select 1 from public.hotels where id=p_hotel_id and published=true) then
    raise exception 'This hotel is not currently available for booking.';
  end if;
  select price_per_night into v_price from public.room_types
    where id=p_room_type_id and hotel_id=p_hotel_id;
  if v_price is null then raise exception 'Selected room type does not belong to this hotel.'; end if;

  v_nights := p_check_out-p_check_in;
  v_subtotal := v_price*p_room_count*v_nights;
  select staycoins into v_balance from public.profiles where id=v_uid for update;
  if not found then raise exception 'Your StayEase profile could not be found.'; end if;

  if coalesce(p_redeem_staycoins,false) then
    v_coins := least((v_balance/500)*500, floor((v_subtotal*0.20)/500)::integer*500);
    v_discount := v_coins::numeric;
  end if;

  insert into public.bookings(
    user_id,hotel_id,room_type_id,room_count,check_in,check_out,
    total_price,price_before_discount,discount_amount,staycoins_used,status
  ) values (
    v_uid,p_hotel_id,p_room_type_id,p_room_count,p_check_in,p_check_out,
    greatest(0,v_subtotal-v_discount),v_subtotal,v_discount,v_coins,'upcoming'
  ) returning * into v_booking;

  if v_coins>0 then
    update public.profiles set staycoins=staycoins-v_coins where id=v_uid;
    insert into public.staycoin_transactions(user_id,amount,transaction_type,reference_id,description)
    values(v_uid,-v_coins,'booking_redemption',v_booking.id,'StayCoins redeemed for booking');
  end if;
  return v_booking;
end $$;

revoke all on function public.create_booking(uuid,uuid,integer,date,date,boolean) from public,anon;
grant execute on function public.create_booking(uuid,uuid,integer,date,date,boolean) to authenticated;

-- Remove legacy overload so the browser cannot call the old non-discount booking function.
drop function if exists public.create_booking(uuid,uuid,integer,date,date);

-- 4. Booking status changes are date-driven, not customer/owner buttons.
create or replace function public.refresh_booking_statuses()
returns integer language plpgsql security definer set search_path=public as $$
declare v_count integer;
begin
  update public.bookings
  set status='completed'
  where status='upcoming' and check_out<=current_date;
  get diagnostics v_count = row_count;
  return v_count;
end $$;
revoke all on function public.refresh_booking_statuses() from public,anon;
grant execute on function public.refresh_booking_statuses() to authenticated,service_role;

-- Keep date-based status current when the application requests its booking list.
create or replace function public.my_bookings()
returns setof public.bookings language plpgsql security definer set search_path=public,auth as $$
begin
  if auth.uid() is null then raise exception 'Sign in to view bookings.'; end if;
  perform public.refresh_booking_statuses();
  return query select b.* from public.bookings b where b.user_id=auth.uid() order by b.created_at desc;
end $$;
revoke all on function public.my_bookings() from public,anon;
grant execute on function public.my_bookings() to authenticated;

-- Optional automatic daily scheduler. If pg_cron is unavailable, my_bookings() still refreshes statuses.
do $$
begin
  if exists(select 1 from pg_extension where extname='pg_cron') then
    if not exists(select 1 from cron.job where jobname='stayease-refresh-booking-statuses') then
      perform cron.schedule('stayease-refresh-booking-statuses','15 0 * * *',
        'select public.refresh_booking_statuses();');
    end if;
  end if;
exception when undefined_table or undefined_function or insufficient_privilege then
  raise notice 'pg_cron is not available; booking statuses will refresh when My Bookings is opened.';
end $$;

-- 5. Review integrity and public visibility.
alter table public.reviews drop constraint if exists reviews_rating_check;
alter table public.reviews add constraint reviews_rating_check check(rating between 1 and 5);
alter table public.reviews drop constraint if exists reviews_review_text_length_check;
alter table public.reviews add constraint reviews_review_text_length_check check(char_length(btrim(review_text)) between 1 and 3000);

create or replace function public.validate_review_insert()
returns trigger language plpgsql security definer set search_path=public,auth as $$
declare v_booking public.bookings;
begin
  if auth.uid() is null or new.user_id<>auth.uid() then
    raise exception 'You may only submit a review for your own account.';
  end if;
  select * into v_booking from public.bookings
    where id=new.booking_id and user_id=auth.uid() for update;
  if not found then raise exception 'Booking not found for this customer.'; end if;
  if v_booking.hotel_id<>new.hotel_id then raise exception 'Review hotel does not match the booking.'; end if;
  if v_booking.status<>'completed' or v_booking.check_out>current_date then
    raise exception 'Only completed stays can be reviewed.';
  end if;
  return new;
end $$;
drop trigger if exists validate_review_insert_trigger on public.reviews;
create trigger validate_review_insert_trigger before insert on public.reviews
for each row execute function public.validate_review_insert();

-- No customer can rewrite a review after insertion or change its ownership.
revoke update,delete on public.reviews from anon,authenticated;
grant insert on public.reviews to authenticated;

-- Public view only exposes qualifying (3-5 star) feedback and safe display fields.
create or replace view public.public_hotel_reviews
with (security_barrier=true) as
select r.id,r.hotel_id,r.rating,r.review_text,r.created_at,
       coalesce(nullif(btrim(p.full_name),''),'Verified guest') as customer_name
from public.reviews r
left join public.profiles p on p.id=r.user_id
where r.rating>=3;
grant select on public.public_hotel_reviews to anon,authenticated;


-- Keep the stored public hotel rating synchronized with every real review.
create or replace function public.refresh_hotel_rating()
returns trigger language plpgsql security definer set search_path=public as $$
declare v_hotel_id uuid;
begin
  if tg_op='DELETE' then v_hotel_id:=old.hotel_id; else v_hotel_id:=new.hotel_id; end if;
  update public.hotels h
  set rating=coalesce((select round(avg(r.rating)::numeric,1) from public.reviews r where r.hotel_id=v_hotel_id),0)
  where h.id=v_hotel_id;
  if tg_op='DELETE' then return old; else return new; end if;
end $$;
drop trigger if exists refresh_hotel_rating_after_review on public.reviews;
create trigger refresh_hotel_rating_after_review
after insert or delete on public.reviews
for each row execute function public.refresh_hotel_rating();

update public.hotels h
set rating=coalesce((select round(avg(r.rating)::numeric,1) from public.reviews r where r.hotel_id=h.id),0);


-- Replace the older owner analytics view so its revenue column is gross booking value,
-- not the discounted amount. Keep its original columns and append explicit discount/net fields.
create or replace view public.owner_hotel_analytics
with (security_invoker=true) as
select h.id as hotel_id,h.owner_id,h.name,
  (select count(*) from public.bookings b where b.hotel_id=h.id) as booking_count,
  (select coalesce(sum(b.price_before_discount),0) from public.bookings b where b.hotel_id=h.id and b.status<>'cancelled') as gross_revenue,
  (select coalesce(avg(r.rating),0)::numeric(3,2) from public.reviews r where r.hotel_id=h.id) as average_rating,
  (select count(*) from public.reviews r where r.hotel_id=h.id) as review_count,
  (select coalesce(sum(b.discount_amount),0) from public.bookings b where b.hotel_id=h.id and b.status<>'cancelled') as total_discounts,
  (select coalesce(sum(b.total_price),0) from public.bookings b where b.hotel_id=h.id and b.status<>'cancelled') as net_booking_value
from public.hotels h
where public.is_admin() or public.can_manage_hotel(h.id);
grant select on public.owner_hotel_analytics to authenticated;

-- 6. Revenue/analytics: booking value is not represented as collected payment.
create or replace view public.hotel_admin_analytics
with (security_invoker=true) as
select h.id as hotel_id,h.name,h.location,h.category,h.published,
  (select count(*) from public.bookings b where b.hotel_id=h.id and b.status<>'cancelled') as active_booking_count,
  (select coalesce(sum(b.price_before_discount),0) from public.bookings b where b.hotel_id=h.id and b.status<>'cancelled') as gross_booking_value,
  (select coalesce(sum(b.discount_amount),0) from public.bookings b where b.hotel_id=h.id and b.status<>'cancelled') as total_discounts,
  (select coalesce(sum(b.total_price),0) from public.bookings b where b.hotel_id=h.id and b.status<>'cancelled') as net_booking_value,
  (select coalesce(avg(r.rating),0)::numeric(3,2) from public.reviews r where r.hotel_id=h.id) as average_rating,
  (select count(*) from public.reviews r where r.hotel_id=h.id) as review_count
from public.hotels h;
grant select on public.hotel_admin_analytics to authenticated;

-- 7. RLS: replace conflicting named policies, then apply explicit role-aware access.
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
alter table public.staycoin_transactions enable row level security;

drop policy if exists "Profiles visible to authenticated community" on public.profiles;
drop policy if exists "Profiles self or admin only" on public.profiles;
create policy "Profiles self or admin only" on public.profiles
for select to authenticated using(id=auth.uid() or public.is_admin());

create or replace view public.community_profiles
with (security_barrier=true) as
select id,full_name,role from public.profiles;
grant select on public.community_profiles to authenticated;

drop policy if exists "Hotels are viewable by everyone" on public.hotels;
drop policy if exists "Hotels published or owned visible" on public.hotels;
create policy "Hotels published or owned visible" on public.hotels
for select using(published=true or public.can_manage_hotel(id));

drop policy if exists "Owners create hotels" on public.hotels;
drop policy if exists "Owners update own hotels" on public.hotels;
drop policy if exists "Owners delete own hotels" on public.hotels;
create policy "Hotel owners update own hotel" on public.hotels
for update to authenticated using(public.can_manage_hotel(id)) with check(public.can_manage_hotel(id));

drop policy if exists "Room types are viewable by everyone" on public.room_types;
drop policy if exists "Room types public read" on public.room_types;
create policy "Room types public read" on public.room_types
for select using(exists(select 1 from public.hotels h where h.id=hotel_id and
  (h.published=true or public.can_manage_hotel(h.id))));
drop policy if exists "Owners manage room types" on public.room_types;
create policy "Owners manage room types" on public.room_types
for all to authenticated using(public.can_manage_hotel(hotel_id))
with check(public.can_manage_hotel(hotel_id));

drop policy if exists "Users view own bookings" on public.bookings;
drop policy if exists "Bookings customer or hotel owner read" on public.bookings;
create policy "Bookings customer or hotel owner read" on public.bookings
for select to authenticated using(user_id=auth.uid() or public.can_manage_hotel(hotel_id));
drop policy if exists "Bookings owner/admin update" on public.bookings;
drop policy if exists "Users view own bookings" on public.bookings;
drop policy if exists "Users create own bookings" on public.bookings;
drop policy if exists "Users update own bookings" on public.bookings;

drop policy if exists "Reviews public read" on public.reviews;
drop policy if exists "Customer review own completed stay" on public.reviews;
drop policy if exists "Review author update/delete" on public.reviews;
drop policy if exists "Review author delete" on public.reviews;
drop policy if exists "Public can read positive reviews" on public.reviews;
drop policy if exists "Users review own completed bookings" on public.reviews;
drop policy if exists "Users can update own reviews" on public.reviews;
drop policy if exists "Users can delete own reviews" on public.reviews;
create policy "Reviews visible by role" on public.reviews
for select to authenticated using(
  rating>=3 or public.is_admin() or public.can_manage_hotel(hotel_id) or user_id=auth.uid()
);
create policy "Customer inserts review for completed booking" on public.reviews
for insert to authenticated with check(
  user_id=auth.uid() and exists(
    select 1 from public.bookings b where b.id=booking_id and b.user_id=auth.uid()
      and b.hotel_id=reviews.hotel_id and b.status='completed' and b.check_out<=current_date
  )
);

drop policy if exists "Amenity catalog readable" on public.amenity_catalog;
create policy "Amenity catalog readable" on public.amenity_catalog for select using(true);
drop policy if exists "Hotel amenities readable" on public.hotel_amenities;
create policy "Hotel amenities readable" on public.hotel_amenities
for select using(exists(select 1 from public.hotels h where h.id=hotel_id and
  (h.published=true or public.can_manage_hotel(h.id))));
drop policy if exists "Owners manage hotel amenities" on public.hotel_amenities;
create policy "Owners manage hotel amenities" on public.hotel_amenities
for all to authenticated using(public.can_manage_hotel(hotel_id))
with check(public.can_manage_hotel(hotel_id));

drop policy if exists "Community visible messages" on public.community_messages;
create policy "Community visible messages" on public.community_messages
for select to authenticated using(status='visible' or user_id=auth.uid() or public.is_admin());
drop policy if exists "Community reports admin read" on public.community_reports;
create policy "Community reports admin read" on public.community_reports
for select to authenticated using(public.is_admin() or reporter_id=auth.uid());
drop policy if exists "Community blocked terms admin manage" on public.community_blocked_terms;
create policy "Community blocked terms admin manage" on public.community_blocked_terms
for all to authenticated using(public.is_admin()) with check(public.is_admin());
drop policy if exists "Community rewards owner read" on public.community_rewards;
create policy "Community rewards owner read" on public.community_rewards
for select to authenticated using(user_id=auth.uid() or public.is_admin());
drop policy if exists "StayCoin transactions owner read" on public.staycoin_transactions;
create policy "StayCoin transactions owner read" on public.staycoin_transactions
for select to authenticated using(user_id=auth.uid() or public.is_admin());

-- Column grants keep protected profile/bookings/reviews data out of direct browser writes.
revoke all on public.bookings from anon,authenticated;
grant select on public.bookings to authenticated;
revoke insert,update,delete on public.hotels from anon,authenticated;
grant select on public.hotels to anon,authenticated;
grant update(name,location,category,description,image_url) on public.hotels to authenticated;
revoke insert,update,delete on public.room_types from anon,authenticated;
grant select on public.room_types to anon,authenticated;
grant insert,update,delete on public.room_types to authenticated;
revoke insert,update,delete on public.hotel_amenities from anon,authenticated;
grant select on public.hotel_amenities to anon,authenticated;
grant insert,delete on public.hotel_amenities to authenticated;
revoke insert,update,delete on public.reviews from anon,authenticated;
grant select on public.reviews to authenticated;
grant insert(booking_id,user_id,hotel_id,rating,review_text) on public.reviews to authenticated;
revoke all on public.staycoin_transactions from anon,authenticated;
grant select on public.staycoin_transactions to authenticated;
grant select on public.amenity_catalog to anon,authenticated;
grant select on public.community_messages,public.community_reports,public.community_rewards to authenticated;
revoke insert,update,delete on public.community_messages,public.community_reports,public.community_rewards from anon,authenticated;
grant select,insert,update,delete on public.community_blocked_terms to authenticated;

-- Ensure the browser cannot directly change booking status, prices, IDs, or coin balances.
revoke update on public.bookings from authenticated;
revoke update(staycoins,eligible_message_count,role,requested_role,community_suspended_until,community_banned)
  on public.profiles from authenticated;

-- 8. StayCoins: idempotent reward insertion at each tenth eligible visible message.
-- Recompute eligible counts without overwriting redeemed balances; add only missing milestone rewards.
create or replace function public.award_community_milestone(p_user_id uuid)
returns void language plpgsql security definer set search_path=public as $$
declare v_count integer; v_milestone integer; v_new integer;
begin
  select count(*) into v_count from public.community_messages
    where user_id=p_user_id and status='visible';
  update public.profiles set eligible_message_count=v_count where id=p_user_id;
  v_milestone := floor(v_count/10.0)::integer*10;
  if v_milestone>0 then
    for v_new in 10..v_milestone by 10 loop
      insert into public.community_rewards(user_id,message_milestone)
      values(p_user_id,v_new) on conflict(user_id,message_milestone) do nothing;
      if found then
        insert into public.staycoin_transactions(user_id,amount,transaction_type,reference_id,description)
        values(p_user_id,1,'community_reward',null,'Eligible community message milestone '||v_new);
        update public.profiles set staycoins=staycoins+1 where id=p_user_id;
      end if;
    end loop;
  end if;
end $$;
revoke all on function public.award_community_milestone(uuid) from public,anon,authenticated;

-- Replace the message endpoint so messages are checked and rewards are calculated server-side.
create or replace function public.send_community_message(
  p_body text,p_confirm_language boolean default false,p_reply_to uuid default null
)
returns public.community_messages language plpgsql security definer set search_path=public,auth as $$
declare
  v_uid uuid:=auth.uid(); v_body text:=btrim(coalesce(p_body,'')); v_msg public.community_messages;
  v_prohibited boolean:=false; v_count integer;
begin
  if v_uid is null then raise exception 'Sign in to participate.'; end if;
  if char_length(v_body)<1 or char_length(v_body)>1500 then raise exception 'Message must be 1–1500 characters.'; end if;
  if not exists(select 1 from public.profiles where id=v_uid and role in ('customer','hotel_owner','admin')) then
    raise exception 'Community access is not enabled for this account.';
  end if;
  if exists(select 1 from public.profiles where id=v_uid and
    (community_banned or (community_suspended_until is not null and community_suspended_until>now()))) then
    raise exception 'Your community access is currently restricted.';
  end if;
  select count(*) into v_count from public.community_messages
    where user_id=v_uid and created_at>now()-interval '60 seconds' and status<>'deleted';
  if v_count>=5 then raise exception 'Rate limit reached. Please wait before sending another message.'; end if;
  if exists(select 1 from public.community_messages where user_id=v_uid and lower(body)=lower(v_body)
    and created_at>now()-interval '24 hours' and status<>'deleted') then
    raise exception 'Repeated messages are not allowed.';
  end if;
  select exists(select 1 from public.community_blocked_terms t
    where t.active and position(lower(t.term) in lower(v_body))>0) into v_prohibited;
  if p_reply_to is not null and not exists(select 1 from public.community_messages where id=p_reply_to and status='visible') then
    raise exception 'The message you are replying to is no longer available.';
  end if;
  if v_prohibited and not p_confirm_language then
    raise exception 'LANGUAGE_WARNING: Please revise this message or confirm the community rules.';
  end if;
  insert into public.community_messages(user_id,body,reply_to_id,status,flagged_reason)
  values(v_uid,v_body,p_reply_to,case when v_prohibited then 'flagged' else 'visible' end,
    case when v_prohibited then 'Prohibited language review' else null end)
  returning * into v_msg;
  if v_msg.status='visible' then perform public.award_community_milestone(v_uid); end if;
  return v_msg;
end $$;
revoke all on function public.send_community_message(text,boolean,uuid) from public,anon;
grant execute on function public.send_community_message(text,boolean,uuid) to authenticated;


-- Remove the starter trigger that reset the whole balance to floor(message_count/10),
-- which would incorrectly erase coins already redeemed for bookings.
drop trigger if exists community_message_status_reconcile on public.community_messages;
drop function if exists public.reconcile_staycoins();

create unique index if not exists staycoin_reference_transaction_once_idx
  on public.staycoin_transactions(user_id,reference_id,transaction_type)
  where reference_id is not null;

create or replace function public.reconcile_message_rewards()
returns trigger language plpgsql security definer set search_path=public as $$
declare
  v_count integer;
  v_valid_milestone integer;
  v_removed integer;
  v_balance integer;
begin
  if old.status is distinct from new.status then
    select count(*) into v_count from public.community_messages
      where user_id=new.user_id and status='visible';
    update public.profiles set eligible_message_count=v_count where id=new.user_id;
    v_valid_milestone := floor(v_count/10.0)::integer*10;
    select count(*) into v_removed from public.community_rewards
      where user_id=new.user_id and message_milestone>v_valid_milestone;
    if v_removed>0 then
      delete from public.community_rewards
        where user_id=new.user_id and message_milestone>v_valid_milestone;
      select staycoins into v_balance from public.profiles where id=new.user_id for update;
      if v_balance>0 then
        insert into public.staycoin_transactions(user_id,amount,transaction_type,reference_id,description)
        values(new.user_id,-least(v_balance,v_removed),'adjustment',gen_random_uuid(),
          'Reversal of rewards after a message became ineligible');
        update public.profiles set staycoins=greatest(0,staycoins-v_removed) where id=new.user_id;
      end if;
    end if;
    if new.status='visible' then perform public.award_community_milestone(new.user_id); end if;
  end if;
  return new;
end $$;
drop trigger if exists staycoin_message_eligibility_reconcile on public.community_messages;
create trigger staycoin_message_eligibility_reconcile
after update of status on public.community_messages
for each row execute function public.reconcile_message_rewards();

-- Keep admin moderation actions restricted to the verified database role.
create or replace function public.moderate_community_message(
  p_message_id uuid,p_action text,p_user_id uuid default null,p_suspend_until timestamptz default null
)
returns void language plpgsql security definer set search_path=public,auth as $$
begin
  if not public.is_admin() then raise exception 'Admin permission required.'; end if;
  if p_action='delete' then
    update public.community_messages set status='deleted' where id=p_message_id;
    update public.community_reports set status='actioned' where message_id=p_message_id;
  elsif p_action='restore' then
    update public.community_messages set status='visible',flagged_reason=null where id=p_message_id;
    update public.community_reports set status='reviewed' where message_id=p_message_id;
  elsif p_action='suspend' and p_user_id is not null then
    update public.profiles set community_suspended_until=p_suspend_until where id=p_user_id;
  elsif p_action='ban' and p_user_id is not null then
    update public.profiles set community_banned=true where id=p_user_id;
  else raise exception 'Unsupported moderation action.'; end if;
end $$;
revoke all on function public.moderate_community_message(uuid,text,uuid,timestamptz) from public,anon;
grant execute on function public.moderate_community_message(uuid,text,uuid,timestamptz) to authenticated;

-- Community reports and moderation RPCs are the only write paths.
revoke all on function public.report_community_message(uuid,text) from public,anon;
grant execute on function public.report_community_message(uuid,text) to authenticated;
revoke all on function public.is_admin() from public,anon;
grant execute on function public.is_admin() to authenticated;
revoke all on function public.can_manage_hotel(uuid) from public,anon;
grant execute on function public.can_manage_hotel(uuid) to anon,authenticated;

-- Realtime for the shared community feed.
do $$ begin
  alter publication supabase_realtime add table public.community_messages;
exception when duplicate_object then null; when undefined_object then null;
end $$;
alter table public.community_messages replica identity full;

commit;
