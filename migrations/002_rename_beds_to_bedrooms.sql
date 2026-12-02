-- =====================================================================
-- Migration 002: rename reviews.beds to reviews.bedrooms
-- =====================================================================
-- Run this once in Supabase: SQL Editor -> New query -> paste -> Run.
-- It is safe to run more than once. It does not need a website redeploy.
--
-- What it fixes:
--   The website saves the number of bedrooms as "bedrooms", but init.sql
--   (from the template) created the column as "beds". Supabase rejected
--   every new review with: Could not find the 'bedrooms' column of
--   'reviews' in the schema cache.
--
--   Renaming keeps any numbers already stored in "beds". If the column
--   was never created at all, it is added.
-- =====================================================================

BEGIN;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'reviews' AND column_name = 'beds'
  ) AND NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'reviews' AND column_name = 'bedrooms'
  ) THEN
    ALTER TABLE public.reviews RENAME COLUMN beds TO bedrooms;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'public' AND table_name = 'reviews' AND column_name = 'bedrooms'
  ) THEN
    ALTER TABLE public.reviews ADD COLUMN bedrooms integer CHECK (bedrooms >= 0);
  END IF;

  -- Tidy the automatic name of the "not negative" rule to match.
  IF EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'reviews_beds_check' AND conrelid = 'public.reviews'::regclass
  ) THEN
    ALTER TABLE public.reviews RENAME CONSTRAINT reviews_beds_check TO reviews_bedrooms_check;
  END IF;
END;
$$;

COMMIT;

-- Tell Supabase's API to pick up the new column name right away.
NOTIFY pgrst, 'reload schema';

-- ---------------------------------------------------------------------
-- Check: should return one row, column_name = bedrooms
-- ---------------------------------------------------------------------
SELECT column_name, data_type
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'reviews'
  AND column_name IN ('beds', 'bedrooms');
