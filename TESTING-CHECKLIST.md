# StayEase acceptance testing checklist

Run these tests after applying `supabase-consolidated-migration.sql` and configuring `assets/config.js`.

## Before testing
- [ ] Confirm the website points to the intended Supabase project.
- [ ] Confirm the Supabase Auth user `rishit11105@gmail.com` exists.
- [ ] Confirm that user's `profiles.role` is `admin`.
- [ ] Confirm at least one published hotel, one room type and an approved hotel owner exist.
- [ ] Use separate browser profiles/accounts for Customer A, Customer B, Hotel Owner and Admin.
- [ ] Use test data, not real customer payment or identity information.

## Customer account
- [ ] Sign in and refresh the page; the Supabase session is restored.
- [ ] Community navigation is available.
- [ ] Send a message and verify it appears for another signed-in user.
- [ ] Verify a reply and message report.
- [ ] Verify rate-limit and duplicate-message protection.
- [ ] Send eligible messages until the next ten-message milestone and verify exactly one StayCoin is credited.
- [ ] Verify flagged/deleted messages do not count as eligible messages.
- [ ] Verify the customer can see their own StayCoins balance and not another customer's balance.
- [ ] Search for hotels by name, destination and recorded amenity synonyms.
- [ ] Open a published database hotel and book a valid date range.
- [ ] Verify a row appears in `public.bookings` with the authenticated user's ID.
- [ ] Refresh My Bookings and verify the booking remains visible.
- [ ] Sign out/in and verify the booking remains visible.
- [ ] Sign in as Customer B and verify Customer A's booking is not visible.
- [ ] Verify a booking with checkout on/before the current date becomes `completed` after the status refresh.
- [ ] Verify cancelled bookings appear in the Cancelled section and are excluded from booking-value analytics.
- [ ] Redeem StayCoins in 500-coin blocks; verify the 20% subtotal cap and final amount.
- [ ] Verify the profile balance decreases exactly once for the successful booking.
- [ ] Attempt a direct client update to booking price, user ID and status; it must be rejected.
- [ ] Submit a 1–5-star review for a completed booking.
- [ ] Attempt to review an upcoming booking and another customer's booking; both must be rejected.
- [ ] Attempt a second review for the same booking; it must be rejected.
- [ ] Verify only 3–5-star reviews appear publicly on the hotel detail page.

## Hotel Owner account
- [ ] Sign in with an administrator-approved `hotel_owner` profile.
- [ ] Verify only hotels assigned by owner ID or approved owner-name match are listed.
- [ ] Verify the owner can view bookings, booking values, ratings and all reviews for their own hotels.
- [ ] Verify 1- and 2-star reviews are visible to the owner.
- [ ] Change amenities for an owned hotel and verify they persist after refresh.
- [ ] Attempt to query another hotel's bookings/revenue and manage its amenities; RLS must deny access or return no rows.
- [ ] Attempt to modify profile role, StayCoins balance, hotel owner ID or protected booking values; requests must be rejected.

## Administrator account (`rishit11105@gmail.com`)
- [ ] Sign in and verify the Admin Dashboard appears.
- [ ] Verify all hotels are listed, including unpublished hotels.
- [ ] Verify the global totals for hotels, bookings, booking value, discounts, net booking value, average rating and review count.
- [ ] Click View for each hotel.
- [ ] Verify each hotel detail shows location, category, amenities, booking history, gross value, discounts, net value, average rating and review count.
- [ ] Verify all reviews appear, including 1-star and 2-star reviews.
- [ ] Verify cancelled bookings are excluded from gross/net booking value.
- [ ] Verify the interface labels the figures as booking values, not collected payment revenue.
- [ ] Verify an ordinary customer account cannot open the admin dashboard or read all hotels/bookings/reviews.

## Database and security checks
- [ ] Confirm RLS is enabled on profiles, hotels, room_types, bookings, reviews, hotel_amenities, community_messages and related community tables.
- [ ] Confirm direct writes to bookings are denied and `create_booking` works.
- [ ] Confirm `public.public_hotel_reviews` contains no rating below 3.
- [ ] Confirm `public.reviews` returns all ratings to admin and relevant hotel owners.
- [ ] Confirm profile row-level access prevents one customer from reading another customer's StayCoins balance.
- [ ] Confirm community profile names/roles are available through the limited `community_profiles` view.
- [ ] Confirm `community_messages` is included in the Supabase Realtime publication.
- [ ] Confirm no service-role key is present in frontend files.

## Test status

Static JavaScript syntax validation was run on the updated `assets/app.js`. A live Supabase integration test has **not** been performed because the supplied configuration file contains placeholder credentials and no live database credentials or database export were supplied.
