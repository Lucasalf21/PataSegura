CREATE TABLE IF NOT EXISTS public.risk_assessments (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  pet_id BIGINT NOT NULL REFERENCES public.pets(id) ON DELETE CASCADE,
  subscription_plan TEXT NOT NULL CHECK (subscription_plan IN ('basic', 'plus', 'premium')),
  telemetry_dog_id TEXT,
  risk_score SMALLINT NOT NULL CHECK (risk_score BETWEEN 0 AND 100),
  risk_band TEXT NOT NULL CHECK (risk_band IN ('low', 'moderate', 'elevated', 'high', 'critical')),
  key_factors JSONB NOT NULL DEFAULT '[]'::jsonb,
  biometrics_snapshot JSONB NOT NULL DEFAULT '{}'::jsonb,
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX IF NOT EXISTS risk_assessments_user_id_created_at_idx
  ON public.risk_assessments (user_id, created_at DESC);

CREATE INDEX IF NOT EXISTS risk_assessments_pet_id_created_at_idx
  ON public.risk_assessments (pet_id, created_at DESC);

CREATE TABLE IF NOT EXISTS public.insurance_policies (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  risk_assessment_id BIGINT NOT NULL REFERENCES public.risk_assessments(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  pet_id BIGINT NOT NULL REFERENCES public.pets(id) ON DELETE CASCADE,
  recommended_plan TEXT NOT NULL CHECK (recommended_plan IN ('basic', 'plus', 'premium')),
  monthly_premium NUMERIC NOT NULL,
  coverage_limit NUMERIC NOT NULL,
  deductible NUMERIC NOT NULL,
  policy_summary TEXT NOT NULL,
  rationale TEXT NOT NULL,
  policy_payload JSONB NOT NULL DEFAULT '{}'::jsonb,
  status TEXT NOT NULL DEFAULT 'recommended' CHECK (status IN ('recommended', 'accepted', 'rejected', 'expired')),
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX IF NOT EXISTS insurance_policies_user_id_created_at_idx
  ON public.insurance_policies (user_id, created_at DESC);

CREATE INDEX IF NOT EXISTS insurance_policies_pet_id_created_at_idx
  ON public.insurance_policies (pet_id, created_at DESC);

CREATE TABLE IF NOT EXISTS public.uw_recommendations (
  id BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  risk_assessment_id BIGINT NOT NULL REFERENCES public.risk_assessments(id) ON DELETE CASCADE,
  insurance_policy_id BIGINT NOT NULL REFERENCES public.insurance_policies(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  pet_id BIGINT NOT NULL REFERENCES public.pets(id) ON DELETE CASCADE,
  recommendation TEXT NOT NULL CHECK (recommendation IN ('keep_plan', 'upgrade_plan', 'manual_review')),
  risk_note TEXT NOT NULL,
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX IF NOT EXISTS uw_recommendations_user_id_created_at_idx
  ON public.uw_recommendations (user_id, created_at DESC);

CREATE INDEX IF NOT EXISTS uw_recommendations_pet_id_created_at_idx
  ON public.uw_recommendations (pet_id, created_at DESC);

ALTER TABLE public.risk_assessments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.insurance_policies ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.uw_recommendations ENABLE ROW LEVEL SECURITY;

GRANT SELECT ON public.risk_assessments TO authenticated;
GRANT SELECT ON public.insurance_policies TO authenticated;
GRANT SELECT ON public.uw_recommendations TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.risk_assessments TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.insurance_policies TO service_role;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.uw_recommendations TO service_role;

DROP POLICY IF EXISTS "Users can view their own risk assessments" ON public.risk_assessments;
CREATE POLICY "Users can view their own risk assessments"
ON public.risk_assessments FOR SELECT
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can view their own insurance policies" ON public.insurance_policies;
CREATE POLICY "Users can view their own insurance policies"
ON public.insurance_policies FOR SELECT
USING (auth.uid() = user_id);

DROP POLICY IF EXISTS "Users can view their own underwriting recommendations" ON public.uw_recommendations;
CREATE POLICY "Users can view their own underwriting recommendations"
ON public.uw_recommendations FOR SELECT
USING (auth.uid() = user_id);

NOTIFY pgrst, 'reload schema';