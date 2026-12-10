-- DEPRECATED: Superseded by supabase-consolidated-migration.sql. Do not run both.
-- This older follow-up migration is retained for historical reference only.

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
  AND LOWER(u.email) = LOWER('rishit11105@gmail.com');

-- Demote any other account previously marked admin; this account alone remains admin.
UPDATE public.profiles p
SET role = 'customer'
FROM auth.users u
WHERE u.id = p.id
  AND p.role = 'admin'
  AND LOWER(u.email) <> LOWER('rishit11105@gmail.com');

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
