# StayEase — Hotel Booking System

A multi-page HTML/CSS/JavaScript hotel booking application backed by Supabase.

## Pages
- `index.html` — home and featured hotels
- `hotels.html` — hotel search and amenity filters
- `hotel.html` — hotel details, room selection, StayCoins redemption and reviews
- `my-bookings.html` — upcoming/past bookings and review submission
- `community.html` — live community chat, reporting and StayCoins rewards
- `owner.html` — hotel owner dashboard and the single showcase admin dashboard
- `auth.html` — sign in / sign up

## Run locally
Open `index.html` using a local development server such as VS Code Live Server.

## Supabase setup
1. Configure `assets/config.js` with the Supabase Project URL and anon/public key. Never put the service-role key in frontend code.
2. For a brand-new empty project, run `supabase-schema.sql` once. **It is destructive:** it drops and recreates the `public` schema. It preserves Supabase Auth users but deletes public-schema data.
3. For a database that already has the StayEase schema and data, run `supabase-fix-migration.sql` instead. This migration does not drop existing tables or rows.
4. In either SQL file, replace `REPLACE_WITH_ADMIN_ACCOUNT_EMAIL` with the exact email address of the one existing account whose display name is `admin`, then run the SQL. This is how that one account is granted the admin role.
5. Enable Email authentication in Supabase.

## Hotel owner access
An administrator approves a hotel owner by setting the user's `profiles.role` to `hotel_owner`. Set that hotel's `hotels.owner_name` to the exact registered `profiles.full_name` for that account (case-insensitive matching is used). An explicitly assigned `hotels.owner_id` also grants access. The dashboard filters the owner to their matched/assigned hotel; database policies enforce management and analytics access. Profile names cannot be changed by ordinary frontend requests.

## StayCoins
Eligible community messages award 1 StayCoin per 10 visible messages. At booking, each 500 StayCoins can redeem ₹500, in 500-coin blocks, capped at 20% of the pre-discount booking subtotal. The database function locks the profile balance and deducts coins atomically.

## Render deployment
Create a Static Site, connect the repository, leave the build command blank and set the publish directory to `.`. Configure Supabase Auth redirect URLs for your deployed domain.
