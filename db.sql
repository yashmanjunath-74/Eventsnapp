-- ============================================================
-- EVENTSNAP DATABASE SCHEMA
-- Run this entire block in Supabase SQL Editor
-- ============================================================

-- 1. PROFILES TABLE
-- Extends Supabase auth.users with app-specific fields
CREATE TABLE public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL DEFAULT '',
  email TEXT NOT NULL DEFAULT '',
  avatar_url TEXT DEFAULT '',
  bio TEXT DEFAULT '',
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. EVENTS TABLE
CREATE TABLE public.events (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  organizer_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title TEXT NOT NULL,
  description TEXT DEFAULT '',
  venue TEXT DEFAULT '',
  event_date TIMESTAMPTZ,
  poster_url TEXT DEFAULT '',
  status TEXT NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'published', 'ended')),
  category TEXT DEFAULT 'general',
  max_capacity INT DEFAULT 500,
  created_at TIMESTAMPTZ DEFAULT NOW(),
  updated_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. TICKET TYPES TABLE (e.g. VIP, General)
CREATE TABLE public.ticket_types (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  event_id UUID NOT NULL REFERENCES public.events(id) ON DELETE CASCADE,
  name TEXT NOT NULL,             -- e.g. "Electric Sky VIP"
  price NUMERIC(10, 2) NOT NULL DEFAULT 0,
  description TEXT DEFAULT '',
  benefits TEXT[] DEFAULT '{}',   -- e.g. ['Fast-track Entry', 'Private Bar']
  max_quantity INT DEFAULT 100,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 4. BOOKINGS TABLE
CREATE TABLE public.bookings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  attendee_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  event_id UUID NOT NULL REFERENCES public.events(id) ON DELETE CASCADE,
  ticket_type_id UUID NOT NULL REFERENCES public.ticket_types(id),
  quantity INT NOT NULL DEFAULT 1,
  total_amount NUMERIC(10, 2) NOT NULL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'confirmed' CHECK (status IN ('confirmed', 'cancelled', 'pending')),
  qr_code TEXT UNIQUE DEFAULT gen_random_uuid()::TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 5. CHECK-INS TABLE
CREATE TABLE public.check_ins (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  booking_id UUID NOT NULL REFERENCES public.bookings(id) ON DELETE CASCADE,
  event_id UUID NOT NULL REFERENCES public.events(id),
  checked_in_at TIMESTAMPTZ DEFAULT NOW(),
  checked_in_by UUID REFERENCES public.profiles(id) -- organizer/staff who scanned
);

-- ============================================================
-- TRIGGERS & FUNCTIONS
-- ============================================================

-- Auto-create profile when a new user signs up
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, name, email, avatar_url)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.email),
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'avatar_url', '')
  );
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();

-- Auto-update updated_at for events
CREATE OR REPLACE FUNCTION public.update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = NOW();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER events_updated_at
  BEFORE UPDATE ON public.events
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

-- ============================================================
-- ROW LEVEL SECURITY (RLS)
-- ============================================================

ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ticket_types ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.bookings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.check_ins ENABLE ROW LEVEL SECURITY;

-- PROFILES policies
CREATE POLICY "Users can view any profile" ON public.profiles
  FOR SELECT USING (true);

CREATE POLICY "Users can update their own profile" ON public.profiles
  FOR UPDATE USING (auth.uid() = id);

-- EVENTS policies
CREATE POLICY "Anyone can view published events" ON public.events
  FOR SELECT USING (status = 'published' OR organizer_id = auth.uid());

CREATE POLICY "Organizers can create events" ON public.events
  FOR INSERT WITH CHECK (auth.uid() = organizer_id);

CREATE POLICY "Organizers can update their own events" ON public.events
  FOR UPDATE USING (auth.uid() = organizer_id);

CREATE POLICY "Organizers can delete their own events" ON public.events
  FOR DELETE USING (auth.uid() = organizer_id);

-- TICKET TYPES policies
CREATE POLICY "Anyone can view ticket types" ON public.ticket_types
  FOR SELECT USING (true);

CREATE POLICY "Event organizers can manage ticket types" ON public.ticket_types
  FOR ALL USING (
    EXISTS (
      SELECT 1 FROM public.events
      WHERE events.id = ticket_types.event_id
      AND events.organizer_id = auth.uid()
    )
  );

-- BOOKINGS policies
CREATE POLICY "Attendees can view their own bookings" ON public.bookings
  FOR SELECT USING (
    attendee_id = auth.uid() OR
    EXISTS (
      SELECT 1 FROM public.events
      WHERE events.id = bookings.event_id
      AND events.organizer_id = auth.uid()
    )
  );

CREATE POLICY "Authenticated users can create bookings" ON public.bookings
  FOR INSERT WITH CHECK (auth.uid() = attendee_id);

-- CHECK-INS policies
CREATE POLICY "Organizers can view check-ins for their events" ON public.check_ins
  FOR SELECT USING (
    EXISTS (
      SELECT 1 FROM public.events
      WHERE events.id = check_ins.event_id
      AND events.organizer_id = auth.uid()
    )
  );

CREATE POLICY "Organizers can insert check-ins" ON public.check_ins
  FOR INSERT WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.events
      WHERE events.id = check_ins.event_id
      AND events.organizer_id = auth.uid()
    )
  );

-- ============================================================
-- USEFUL VIEWS (for analytics)
-- ============================================================

-- Organizer Dashboard: event summary with booking counts
CREATE OR REPLACE VIEW public.event_stats AS
SELECT
  e.id,
  e.title,
  e.event_date,
  e.status,
  e.organizer_id,
  e.max_capacity,
  COUNT(DISTINCT b.id) AS total_bookings,
  SUM(b.quantity) AS total_tickets_sold,
  SUM(b.total_amount) AS total_revenue,
  COUNT(DISTINCT ci.id) AS total_checked_in
FROM public.events e
LEFT JOIN public.bookings b ON b.event_id = e.id AND b.status = 'confirmed'
LEFT JOIN public.check_ins ci ON ci.event_id = e.id
GROUP BY e.id;

-- ============================================================
-- STORAGE BUCKETS
-- ============================================================
-- Run these manually in Supabase Storage > New Bucket:
-- Bucket name: "event-posters"   → Make PUBLIC
-- Bucket name: "avatars"         → Make PUBLIC














ALTER TABLE public.profiles DROP COLUMN IF EXISTS role;

CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS TRIGGER AS $$
BEGIN
  INSERT INTO public.profiles (id, name, email, avatar_url)
  VALUES (
    NEW.id,
    COALESCE(NEW.raw_user_meta_data->>'full_name', NEW.email),
    NEW.email,
    COALESCE(NEW.raw_user_meta_data->>'avatar_url', '')
  )
  ON CONFLICT (id) DO NOTHING;
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;



ALTER TABLE public.events 
  DROP CONSTRAINT IF EXISTS events_category_check;

ALTER TABLE public.events 
  ADD CONSTRAINT events_category_check 
  CHECK (category IN ('general', 'music', 'technology', 'art & culture', 'business', 'sports', 'food & drink'));




-- Allow public viewing of all posters
CREATE POLICY "Public Access" 
ON storage.objects FOR SELECT 
USING ( bucket_id = 'event-posters' );

-- Allow authenticated users to upload their own posters
CREATE POLICY "Authenticated users can upload posters" 
ON storage.objects FOR INSERT 
TO authenticated 
WITH CHECK (
  bucket_id = 'event-posters' AND 
  (storage.foldername(name))[1] = auth.uid()::text
);
