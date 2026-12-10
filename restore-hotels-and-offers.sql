-- StayEase: restore the six original showcase hotels and their original offers.
-- Safe to run after supabase-consolidated-migration.sql. Idempotent and non-destructive:
-- it inserts missing catalogue records/room types/amenities and does not delete existing data.

begin;

alter table public.hotels
  add column if not exists promo_discount_percent numeric(5,2) not null default 0;
alter table public.bookings
  add column if not exists promotion_discount_amount numeric(12,2) not null default 0;

do $$ begin
  if not exists (select 1 from pg_constraint where conname='hotels_promo_discount_percent_check') then
    alter table public.hotels add constraint hotels_promo_discount_percent_check
      check (promo_discount_percent >= 0 and promo_discount_percent <= 80);
  end if;
end $$;

-- Canonical amenity entries used by the restored listings and smart search.
insert into public.amenity_catalog(name, synonyms) values
 ('Beach Access', array['beach','beachfront','beach access']),
 ('Waterfront View', array['waterfront','backwater view','waterfront view']),
 ('Bonfire', array['campfire','fire pit','bonfire']),
 ('Conference Rooms', array['meeting room','conference facilities','conference rooms'])
on conflict (name) do update set synonyms = (
  select array_agg(distinct value) from unnest(amenity_catalog.synonyms || excluded.synonyms) as u(value)
);

-- Original six StayEase sample/showcase properties, original room rates and offers.
do $$
declare
  h record;
  v_hotel_id uuid;
  r record;
  v_amenity text;
  v_amenity_id uuid;
begin
  for h in
    select * from (values
      ('The Azure Grand','Bengaluru, Karnataka','Luxury',4.8,4200,20,
       'A refined city escape with elegant rooms, a rooftop pool, fine dining and thoughtful service. Perfect for business and leisure stays.',
       'https://images.unsplash.com/photo-1566073771259-6a8506099945?w=900',
       '[{"name":"1 Bedroom","bedrooms":1,"price":4200},{"name":"2 Bedroom","bedrooms":2,"price":6500},{"name":"3 Bedroom","bedrooms":3,"price":8900},{"name":"4 Bedroom Suite","bedrooms":4,"price":11500}]'::jsonb,
       array['Free Wi-Fi','Swimming Pool','Free Breakfast','Gym','Airport Shuttle']),
      ('Palm Cove Resort','Goa, India','Resort',4.7,5800,15,
       'A relaxed coastal resort with tropical gardens, spacious rooms and easy access to the beach.',
       'https://images.unsplash.com/photo-1571896349842-33c89424de2d?w=900',
       '[{"name":"1 Bedroom","bedrooms":1,"price":5800},{"name":"2 Bedroom","bedrooms":2,"price":8200},{"name":"3 Bedroom","bedrooms":3,"price":10900},{"name":"4 Bedroom Villa","bedrooms":4,"price":14500}]'::jsonb,
       array['Beach Access','Swimming Pool','Restaurant','Free Wi-Fi','Spa']),
      ('The Fern Residency','Mysuru, Karnataka','Business',4.4,2900,10,
       'Comfortable contemporary accommodation with convenient business facilities and warm hospitality.',
       'https://images.unsplash.com/photo-1564501049412-61c2a3083791?w=900',
       '[{"name":"1 Bedroom","bedrooms":1,"price":2900},{"name":"2 Bedroom","bedrooms":2,"price":4500},{"name":"3 Bedroom","bedrooms":3,"price":6200},{"name":"4 Bedroom","bedrooms":4,"price":7900}]'::jsonb,
       array['Conference Rooms','Free Wi-Fi','Restaurant','Parking']),
      ('Mountain Mist Retreat','Ooty, Tamil Nadu','Nature',4.9,5100,25,
       'A peaceful hillside hideaway with scenic views, cosy interiors and memorable sunrise experiences.',
       'https://images.unsplash.com/photo-1511895426328-dc8714191300?w=900',
       '[{"name":"1 Bedroom","bedrooms":1,"price":5100},{"name":"2 Bedroom","bedrooms":2,"price":7400},{"name":"3 Bedroom","bedrooms":3,"price":9800},{"name":"4 Bedroom Cottage","bedrooms":4,"price":12700}]'::jsonb,
       array['Mountain View','Restaurant','Bonfire','Free Wi-Fi']),
      ('Urban Nest Suites','Hyderabad, Telangana','Budget',4.3,1800,12,
       'Smart, affordable suites designed for a convenient and comfortable city stay.',
       'https://images.unsplash.com/photo-1590490360182-c33d57733427?w=900',
       '[{"name":"1 Bedroom","bedrooms":1,"price":1800},{"name":"2 Bedroom","bedrooms":2,"price":2900},{"name":"3 Bedroom","bedrooms":3,"price":3900},{"name":"4 Bedroom","bedrooms":4,"price":5200}]'::jsonb,
       array['Free Wi-Fi','Air Conditioning','Parking','Free Breakfast']),
      ('Coral Bay Palace','Kochi, Kerala','Luxury',4.6,4600,18,
       'A waterfront stay blending modern comfort with Kerala-inspired hospitality and cuisine.',
       'https://images.unsplash.com/photo-1582719508461-905c673771fd?w=900',
       '[{"name":"1 Bedroom","bedrooms":1,"price":4600},{"name":"2 Bedroom","bedrooms":2,"price":6900},{"name":"3 Bedroom","bedrooms":3,"price":9300},{"name":"4 Bedroom Suite","bedrooms":4,"price":12200}]'::jsonb,
       array['Waterfront View','Swimming Pool','Restaurant','Spa'])
    ) as catalogue(name,location,category,rating,base_price,discount,description,image_url,rooms,amenities)
  loop
    select id into v_hotel_id from public.hotels
      where lower(name)=lower(h.name) and lower(location)=lower(h.location)
      order by created_at asc limit 1;

    if v_hotel_id is null then
      insert into public.hotels(name,location,category,rating,description,image_url,published,promo_discount_percent)
      values(h.name,h.location,h.category,h.rating,h.description,h.image_url,true,h.discount)
      returning id into v_hotel_id;
    else
      -- Restore the original showcase offer and listing metadata without replacing its ID/ownership.
      update public.hotels set category=h.category, rating=h.rating, description=h.description,
        image_url=h.image_url, published=true, promo_discount_percent=h.discount
      where id=v_hotel_id;
    end if;

    for r in select * from jsonb_to_recordset(h.rooms) as x(name text, bedrooms integer, price numeric) loop
      if not exists(select 1 from public.room_types where hotel_id=v_hotel_id and lower(name)=lower(r.name)) then
        insert into public.room_types(hotel_id,name,bedrooms,price_per_night)
        values(v_hotel_id,r.name,r.bedrooms,r.price);
      end if;
    end loop;

    foreach v_amenity in array h.amenities loop
      select id into v_amenity_id from public.amenity_catalog where name=v_amenity;
      if v_amenity_id is null then
        insert into public.amenity_catalog(name) values(v_amenity)
        on conflict(name) do update set name=excluded.name returning id into v_amenity_id;
      end if;
      insert into public.hotel_amenities(hotel_id,amenity_id)
      values(v_hotel_id,v_amenity_id) on conflict(hotel_id,amenity_id) do nothing;
    end loop;
  end loop;
end $$;

-- Booking RPC applies the stored hotel promotion on the server, then StayCoins.
-- Original price, promotional discount, StayCoins discount and final amount remain distinct.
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
  v_original_subtotal numeric(12,2);
  v_promo_percent numeric(5,2) := 0;
  v_promo_discount numeric(12,2) := 0;
  v_discounted_subtotal numeric(12,2);
  v_coins_discount numeric(12,2) := 0;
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
  select coalesce(promo_discount_percent,0) into v_promo_percent
    from public.hotels where id=p_hotel_id and published=true;
  if not found then raise exception 'This hotel is not currently available for booking.'; end if;
  select price_per_night into v_price from public.room_types
    where id=p_room_type_id and hotel_id=p_hotel_id;
  if v_price is null then raise exception 'Selected room type does not belong to this hotel.'; end if;

  v_nights := p_check_out-p_check_in;
  v_original_subtotal := v_price*p_room_count*v_nights;
  v_promo_discount := round(v_original_subtotal*v_promo_percent/100,2);
  v_discounted_subtotal := greatest(0,v_original_subtotal-v_promo_discount);
  select staycoins into v_balance from public.profiles where id=v_uid for update;
  if not found then raise exception 'Your StayEase profile could not be found.'; end if;

  if coalesce(p_redeem_staycoins,false) then
    v_coins := least((v_balance/500)*500, floor((v_discounted_subtotal*0.20)/500)::integer*500);
    v_coins_discount := v_coins::numeric;
  end if;

  insert into public.bookings(
    user_id,hotel_id,room_type_id,room_count,check_in,check_out,
    total_price,price_before_discount,discount_amount,promotion_discount_amount,staycoins_used,status
  ) values (
    v_uid,p_hotel_id,p_room_type_id,p_room_count,p_check_in,p_check_out,
    greatest(0,v_discounted_subtotal-v_coins_discount),v_original_subtotal,v_coins_discount,
    v_promo_discount,v_coins,'upcoming'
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

commit;
