CREATE TABLE IF NOT EXISTS public.claims (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  pet_id BIGINT NOT NULL REFERENCES public.pets(id) ON DELETE CASCADE,
  clinic_nif TEXT NOT NULL,
  diagnosis TEXT NOT NULL,
  amount NUMERIC NOT NULL,
  pdf_url TEXT,
  status TEXT NOT NULL DEFAULT 'pending',
  created_at TIMESTAMPTZ DEFAULT now()
);

ALTER TABLE public.claims ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "Users can insert claims for their own pets" ON public.claims;
CREATE POLICY "Users can insert claims for their own pets" 
ON public.claims FOR INSERT 
WITH CHECK (
  EXISTS (
    SELECT 1 FROM public.pets 
    WHERE pets.id = claims.pet_id 
    AND pets.owner_id = auth.uid()
  )
);

DROP POLICY IF EXISTS "Users can view claims for their own pets" ON public.claims;
CREATE POLICY "Users can view claims for their own pets" 
ON public.claims FOR SELECT 
USING (
  EXISTS (
    SELECT 1 FROM public.pets 
    WHERE pets.id = claims.pet_id 
    AND pets.owner_id = auth.uid()
  )
);

DROP POLICY IF EXISTS "Users can update claims for their own pets" ON public.claims;
CREATE POLICY "Users can update claims for their own pets" 
ON public.claims FOR UPDATE 
USING (
  EXISTS (
    SELECT 1 FROM public.pets 
    WHERE pets.id = claims.pet_id 
    AND pets.owner_id = auth.uid()
  )
);

DROP POLICY IF EXISTS "Users can delete claims for their own pets" ON public.claims;
CREATE POLICY "Users can delete claims for their own pets" 
ON public.claims FOR DELETE 
USING (
  EXISTS (
    SELECT 1 FROM public.pets 
    WHERE pets.id = claims.pet_id 
    AND pets.owner_id = auth.uid()
  )
);

INSERT INTO storage.buckets (id, name, public)
VALUES ('claims_docs', 'claims_docs', true)
ON CONFLICT (id) DO NOTHING;

DROP POLICY IF EXISTS "Claims docs are readable" ON storage.objects;
CREATE POLICY "Claims docs are readable" 
ON storage.objects FOR SELECT
USING (bucket_id = 'claims_docs');

DROP POLICY IF EXISTS "Users can upload own claim docs" ON storage.objects;
CREATE POLICY "Users can upload own claim docs" 
ON storage.objects FOR INSERT
WITH CHECK (
  bucket_id = 'claims_docs'
  AND (storage.foldername(name))[2] = auth.uid()::text
);

DROP POLICY IF EXISTS "Users can update own claim docs" ON storage.objects;
CREATE POLICY "Users can update own claim docs" 
ON storage.objects FOR UPDATE
USING (
  bucket_id = 'claims_docs'
  AND (storage.foldername(name))[2] = auth.uid()::text
);

DROP POLICY IF EXISTS "Users can delete own claim docs" ON storage.objects;
CREATE POLICY "Users can delete own claim docs" 
ON storage.objects FOR DELETE
USING (
  bucket_id = 'claims_docs'
  AND (storage.foldername(name))[2] = auth.uid()::text
);

NOTIFY pgrst, 'reload schema';