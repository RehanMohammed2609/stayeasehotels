# StayEase — repaired project package

This package preserves the supplied HTML/CSS design and existing Supabase integration while replacing the production booking/review flows with database-backed implementations.

## Important: choose the correct SQL file

**Run `supabase-consolidated-migration.sql` against your existing Supabase project.**

Do **not** run `supabase-schema.sql` on an existing project. That original file starts with `DROP SCHEMA public CASCADE` and would delete existing public-schema data and objects. It is retained only as a historical starter-schema reference.

`supabase-fix-migration.sql` and `admin-role-repair.sql` are older standalone repair scripts. The consolidated migration supersedes them; do not run those older scripts in addition to the consolidated migration.

## 1. Back up the existing database

1. Open the correct Supabase project.
2. Create a database backup/export before applying changes.
3. In Supabase Authentication → Users, ensure the showcase administrator account `rishit11105@gmail.com` already exists. The migration intentionally stops if that Auth user does not exist.
4. Confirm the existing public tables from the supplied schema are present: `profiles`, `hotels`, `room_types`, `bookings`, `reviews`, `amenity_catalog`, `hotel_amenities`, `community_messages`, `community_reports`, `community_blocked_terms`, and `community_rewards`.

The migration is additive and non-destructive. It does not drop tables or delete customer bookings, reviews, users, or hotels.

## 2. Apply the migration

1. Open Supabase Dashboard → SQL Editor.
2. Create a new query.
3. Open `supabase-consolidated-migration.sql` from this package.
4. Copy the entire file into the SQL Editor.
5. Run it once and wait for the transaction to finish successfully.
6. Open `restore-hotels-and-offers.sql` in a second SQL Editor query, copy the entire file and run it. This restores the original six hotels, 24 room types, amenity mappings and promotional discounts.
7. If the first migration reports that the administrator Auth user is missing, create/sign up that account in Supabase Auth and rerun the consolidated migration before running the catalogue restoration script.
8. Confirm that the `profiles` row for that Auth user has role `admin`.

The migration:
- Adds booking price/discount/StayCoins fields and a calculated nights field.
- Adds a StayCoins transaction ledger.
- Installs secure booking creation and booking-status refresh functions.
- Adds completed-stay review validation and the public 3–5-star review view.
- Restricts private profile fields and customer StayCoins balances.
- Installs admin/owner-aware RLS policies.
- Adds role-aware community identity access and server-side reward logic.
- Enables community message Realtime and an administrator-managed prohibited-word list.
- Adds booking-value analytics. These values are not payment receipts.

If your Supabase project has custom policies or functions not present in the supplied ZIP, review the migration against those customizations before running it.

## 3. Configure the website

Open `assets/config.js` and replace only the two placeholders:

- `YOUR_SUPABASE_URL`
- `YOUR_SUPABASE_ANON_KEY`

Use the Supabase project URL and the **publishable/anon key** from Project Settings → API. Never put the `service_role` key in browser JavaScript.

Keep `assets/config.js` in the same location. Do not change the Supabase project URL or anon key to values from another project.

## 4. Files to deploy

Deploy the complete contents of this ZIP to the same static hosting location, preserving the folder structure.

The important updated files are:
- `assets/app.js`
- `owner.html`
- `my-bookings.html`
- `supabase-consolidated-migration.sql`
- `README.md`
- `TESTING-CHECKLIST.md`

`assets/style.css` and the existing page design are retained. `assets/config.js` must contain your own project URL and anon key before the live website can connect.

## 5. What changed in the application

### Customer bookings
- No localStorage booking-history fallback.
- Booking creation uses the `create_booking` Supabase RPC.
- The database calculates room subtotal, discount, final amount, user ID and booking status.
- My Bookings loads only the signed-in user's records.
- Upcoming, completed and cancelled bookings are shown separately.
- Opening My Bookings triggers a secure database-side date-based status refresh.
- Customers cannot directly edit booking price, owner, user ID or status.

### Reviews
- No hardcoded demo reviews in sample hotel detail previews.
- Only completed stays can be reviewed.
- One review per booking is enforced by the existing unique booking constraint and database validation.
- Public hotel pages use `public_hotel_reviews`, which returns only 3–5-star reviews.
- The admin and relevant hotel owner views read all ratings, including 1- and 2-star reviews.
- Hotel rating is synchronized from actual reviews.

### Admin and hotel owner dashboards
- The verified administrator role is assigned by matching the actual Supabase Auth email.
- Admin sees every hotel, including unpublished hotels permitted by the admin RLS policy.
- Each hotel has a View action with booking, gross value, discounts, net value, average rating and all reviews.
- Owners see only hotels and private booking/revenue/review records authorized by their owner ID or approved owner-name association.
- Owner amenity management remains database-backed.

### StayCoins and community
- Booking redemption is calculated and deducted inside the database booking RPC.
- Redemption uses 500-coin blocks, ₹500 per block, capped at 20% of the booking subtotal.
- Community message eligibility and rewards are processed server-side.
- StayCoins reward and redemption transactions are recorded.
- Community messages use Supabase Realtime and the secure message RPC.

## 6. Important limitations

- The supplied `assets/config.js` contains placeholders. Therefore, this package cannot be connected to or tested against your live Supabase project until you configure it.
- Payment processing is not present in the supplied project. Admin revenue figures are **booking values**, not proof of money collected.
- Automatic daily completion uses `pg_cron` when available. If that extension is unavailable, the database refresh function runs when the customer opens My Bookings or an authorized management dashboard.
- The source project contains no live credentials or seeded database dump, so real account permissions, existing data compatibility, Realtime behavior and actual bookings must be verified in your Supabase project using `TESTING-CHECKLIST.md`.

## Restore original showcase hotels and offers

After running `supabase-consolidated-migration.sql`, run `restore-hotels-and-offers.sql` in the Supabase SQL Editor. It is idempotent and non-destructive. It restores the six original showcase properties, their room types and amenity links, and their original 10–25% offers. Hotel offers are stored in Supabase and applied by the secure booking RPC before StayCoins redemption.
