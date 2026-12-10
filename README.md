# StayEase — Hotel Booking Starter + Community & Smart Search

A responsive multi-page HTML/CSS/JavaScript starter with Supabase-backed account profiles, live community chat, server-calculated StayCoins, community reporting/moderation, searchable hotel amenities, and a hotel-owner workspace.

## Pages
- `index.html` — home and featured hotels
- `hotels.html` — keyword/synonym search, amenity suggestions and multi-tag filtering
- `hotel.html` — hotel details and room selection (starter booking experience)
- `my-bookings.html` — starter booking list/review workflow
- `community.html` — authenticated shared chat, replies, reports, live updates and StayCoins
- `owner.html` — approved Hotel Owner dashboard, booking/review analytics and amenity management
- `settings.html` — profile settings
- `auth.html` — sign-in/sign-up; Hotel Owner selection is a request and is not self-approved

## Supabase setup
1. Create a Supabase project and enable Email authentication.
2. Run the complete `supabase-schema.sql` in the Supabase SQL Editor. It adds the new tables, triggers, RPCs, RLS policies and Realtime publication. Review the SQL before applying it to a production database.
3. In `assets/config.js`, replace `YOUR_SUPABASE_URL` and `YOUR_SUPABASE_ANON_KEY` with the project's URL and anon/public key. Never put a service-role key in frontend code.
4. Add published hotel records to `public.hotels`, room records to `public.room_types`, and associate each hotel with an approved owner via `owner_id`. Amenities are assigned through the owner dashboard.
5. In Supabase Authentication, configure email confirmation and production redirect URLs.
6. For live chat, ensure `community_messages` is included in the `supabase_realtime` publication (the schema attempts to add it).

### Approving account types
Public signups always receive `profiles.role='customer'`. Choosing Hotel Owner during signup only sets `requested_role='hotel_owner'`; it does not grant permissions. An administrator must approve the request:

```sql
-- Run as a trusted project administrator in the SQL Editor.
update public.profiles
set role = 'hotel_owner'
where id = 'AUTH_USER_UUID' and requested_role = 'hotel_owner';

-- Promote a trusted account to moderator/admin (never expose this in the browser).
update public.profiles set role = 'admin' where id = 'TRUSTED_AUTH_USER_UUID';
```

Assign property ownership only after approval:

```sql
update public.hotels
set owner_id = 'APPROVED_OWNER_AUTH_USER_UUID'
where id = 'HOTEL_UUID';
```

### Community and StayCoins security
- Messages are created only through `send_community_message()`; direct client writes are not granted.
- The database enforces message length, duplicate checks, rate limits, suspension/ban checks and language flagging.
- StayCoins and eligible message counts are updated in the database. One coin is granted at each 10-message milestone; a message later flagged/deleted is removed from the eligible count and the balance is reconciled.
- Reports go through `report_community_message()`. Admin-only `moderate_community_message()` performs delete/restore/suspend/ban actions.
- Frontend warnings improve usability but are not the security boundary; RPC checks and RLS are.

### Hotel search and tags
- `amenity_catalog` stores canonical amenities and synonyms.
- `hotel_amenities` links amenities to each hotel.
- Owners can manage only amenities for hotels assigned to their account. Search results only claim amenities recorded in these tables.
- When Supabase is configured and published database hotels exist, the hotel search reads those real records. Otherwise it falls back to the starter's sample catalogue.

## Important starter limitations
This archive began as a front-end booking demo. Its original customer booking and review screens still include local-browser demo behavior; the new community, StayCoins, amenity data and owner analytics are Supabase-backed. Do not treat the existing local booking flow as a production payment/availability system. The database booking RPC validates dates, published hotel status, room-to-hotel ownership and calculates the total from the stored room price. The starter does not yet model room inventory/capacity, prevent overlapping bookings, process payments, or provide a production cancellation/refund workflow. Implement those before accepting real paid reservations, and migrate any local demo records if needed.

## Run locally
Serve this folder with VS Code Live Server or another static web server. Opening pages as `file://` may interfere with authentication redirects.

## Render deployment
Create a Static Site, connect the repository, leave the build command blank, and set publish directory to `.`. Configure Supabase Auth redirect URLs for the deployed domain.
