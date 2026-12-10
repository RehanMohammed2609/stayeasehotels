-- StayEase database schema (Supabase / PostgreSQL)
create extension if not exists pgcrypto;

create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  full_name text,
  created_at timestamptz not null default now()
);

create table if not exists public.hotels (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  location text not null,
  category text not null,
  description text,
  image_url text,
  rating numeric(2,1) default 0,
  created_at timestamptz not null default now()
);

create table if not exists public.room_types (
  id uuid primary key default gen_random_uuid(),
  hotel_id uuid not null references public.hotels(id) on delete cascade,
  name text not null,
  bedrooms integer not null check (bedrooms between 1 and 4),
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
  created_at timestamptz not null default now(),
  check (check_out > check_in)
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

alter table public.profiles enable row level security;
alter table public.hotels enable row level security;
alter table public.room_types enable row level security;
alter table public.bookings enable row level security;
alter table public.reviews enable row level security;

-- Public can browse hotels and room types.
create policy "Hotels are viewable by everyone" on public.hotels for select using (true);
create policy "Room types are viewable by everyone" on public.room_types for select using (true);

-- Users can view and update only their own profile.
create policy "Users view own profile" on public.profiles for select using (auth.uid() = id);
create policy "Users insert own profile" on public.profiles for insert with check (auth.uid() = id);
create policy "Users update own profile" on public.profiles for update using (auth.uid() = id);

-- Users can only access their own bookings.
create policy "Users view own bookings" on public.bookings for select using (auth.uid() = user_id);
create policy "Users create own bookings" on public.bookings for insert with check (auth.uid() = user_id);
create policy "Users update own bookings" on public.bookings for update using (auth.uid() = user_id);

-- Users can read public positive reviews; they can create one review for their own completed booking.
create policy "Public can read positive reviews" on public.reviews for select using (rating >= 3);
create policy "Users review own completed bookings" on public.reviews for insert with check (
  auth.uid() = user_id
  and exists (
    select 1 from public.bookings b
    where b.id = booking_id
      and b.user_id = auth.uid()
      and b.hotel_id = hotel_id
      and b.status = 'completed'
  )
);
create policy "Users can update own reviews" on public.reviews for update using (auth.uid() = user_id);
create policy "Users can delete own reviews" on public.reviews for delete using (auth.uid() = user_id);

-- Note: for a real deployment, add a trusted server-side booking flow to validate
-- availability and calculate totals. Never trust client-submitted totals.
