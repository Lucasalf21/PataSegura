-- Create pets table
-- Run on a fresh, dedicated demo project; do not drop existing data.
CREATE TABLE public.pets (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  name TEXT NOT NULL,
  breed TEXT NOT NULL,
  animal_type TEXT NOT NULL CHECK (animal_type IN ('dog', 'cat')),
  weight NUMERIC,
  age INTEGER,
  created_at TIMESTAMPTZ DEFAULT now(),
  telemetry_dog_id TEXT,
  profile_image_url TEXT
);
-- Enable RLS
ALTER TABLE public.pets ENABLE ROW LEVEL SECURITY;
-- PostgREST Policies based on auth.uid()
CREATE POLICY "Users can insert their own pets" ON public.pets FOR
INSERT WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "Users can view their own pets" ON public.pets FOR
SELECT USING (auth.uid() = owner_id);
CREATE POLICY "Users can update their own pets" ON public.pets FOR
UPDATE USING (auth.uid() = owner_id);
CREATE POLICY "Users can delete their own pets" ON public.pets FOR DELETE USING (auth.uid() = owner_id);
-- Create appointments table
CREATE TABLE public.appointments (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  owner_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  pet_id BIGINT NOT NULL REFERENCES public.pets(id) ON DELETE CASCADE,
  appointment_date TIMESTAMPTZ NOT NULL,
  appointment_end_time TIMESTAMPTZ NOT NULL,
  notes TEXT,
  pre_appointment_report TEXT,
  urgency TEXT CHECK (urgency IN ('low', 'medium', 'high')),
  agent_summary JSONB,
  status TEXT NOT NULL DEFAULT 'scheduled' CHECK (
    status IN ('scheduled', 'completed', 'cancelled')
  ),
  vet_notes TEXT,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);
-- Enable RLS
ALTER TABLE public.appointments ENABLE ROW LEVEL SECURITY;
-- PostgREST Policies based on auth.uid()
CREATE POLICY "Users can insert their own appointments" ON public.appointments FOR
INSERT WITH CHECK (auth.uid() = owner_id);
CREATE POLICY "Users can view their own appointments" ON public.appointments FOR
SELECT USING (auth.uid() = owner_id);
CREATE POLICY "Users can update their own appointments" ON public.appointments FOR
UPDATE USING (auth.uid() = owner_id);
CREATE POLICY "Users can delete their own appointments" ON public.appointments FOR DELETE USING (auth.uid() = owner_id);

-- Force schema cache reload
NOTIFY pgrst,
'reload schema';
