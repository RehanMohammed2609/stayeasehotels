# StayEase — Hotel Booking System

A multi-page HTML/CSS/JavaScript starter for a hotel booking application.

## Pages
- `index.html` — home, search and offers
- `hotels.html` — searchable/filterable hotel catalogue
- `hotel.html` — hotel details, room selection, price estimate and reviews
- `my-bookings.html` — upcoming/past bookings and review submission
- `settings.html` — profile settings
- `auth.html` — sign in / sign up

## Run locally
Open `index.html` with a local development server (for example VS Code Live Server).

## Supabase setup
1. Create a Supabase project.
2. Run `supabase-schema.sql` in the Supabase SQL Editor.
3. Copy your Project URL and anon/public key.
4. Open `assets/config.js` and replace the two placeholders.
5. Enable Email auth in Supabase Authentication settings.

The interface includes demo hotel data when Supabase is not configured. Authentication and database operations become active after configuration.

## Render deployment
Create a **Static Site** on Render, connect the GitHub repository, and set:
- Build command: leave blank
- Publish directory: `.`

For a production app, keep the Supabase anon key in the frontend only (never put a service-role key in browser code). Database access is protected by Row Level Security policies.
