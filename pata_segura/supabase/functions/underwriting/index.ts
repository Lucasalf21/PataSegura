import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient, type SupabaseClient } from "npm:@supabase/supabase-js@2";

const GITHUB_MODELS_API = "https://models.inference.ai.azure.com";
const MODEL = "gpt-4o-mini";

type SubscriptionPlan = "basic" | "plus" | "premium";
type RiskBand = "low" | "moderate" | "elevated" | "high" | "critical";

interface PlanDetails {
  label: string;
  coverageLimit: number;
  deductiblePct: number;
  basePremium: number;
  wearableIncluded: boolean;
  wearableRequired: boolean;
}

interface TelemetrySnapshot {
  latest: Record<string, unknown> | null;
  averages: Record<string, number | null>;
  flags: string[];
  sampleSize: number;
}

const CORS_HEADERS = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

const PLAN_DETAILS: Record<
  SubscriptionPlan,
  PlanDetails
> = {
  basic: {
    label: "Basic",
    coverageLimit: 1500,
    deductiblePct: 20,
    basePremium: 9.99,
    wearableIncluded: false,
    wearableRequired: true,
  },
  plus: {
    label: "Plus",
    coverageLimit: 3000,
    deductiblePct: 10,
    basePremium: 14.99,
    wearableIncluded: true,
    wearableRequired: false,
  },
  premium: {
    label: "Premium",
    coverageLimit: 7000,
    deductiblePct: 0,
    basePremium: 24.99,
    wearableIncluded: true,
    wearableRequired: false,
  },
};

serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response(null, { status: 200, headers: CORS_HEADERS });
  }

  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), {
      status: 405,
      headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
    });
  }

  try {
    const body = (await req.json()) as { petId?: number };
    const petId = Number(body.petId);

    if (!Number.isFinite(petId) || petId <= 0) {
      return new Response(JSON.stringify({ error: "petId is required" }), {
        status: 400,
        headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
      });
    }

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
    const modelsToken = Deno.env.get("GITHUB_MODELS_TOKEN");
    const authorization = req.headers.get("Authorization");

    if (!supabaseUrl || !anonKey || !serviceRoleKey || !authorization) {
      return new Response(JSON.stringify({ error: "Server configuration error" }), {
        status: 500,
        headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
      });
    }

    const userClient = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authorization } },
    });

    const { data: authData, error: authError } = await userClient.auth.getUser();
    if (authError || !authData.user) {
      return new Response(JSON.stringify({ error: "Unauthorized" }), {
        status: 401,
        headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
      });
    }

    const userId = authData.user.id;
    const serviceClient = createClient(supabaseUrl, serviceRoleKey);

    const { data: pet, error: petError } = await serviceClient
      .from("pets")
      .select("id,name,breed,animal_type,telemetry_dog_id,age,weight,owner_id")
      .eq("id", petId)
      .eq("owner_id", userId)
      .maybeSingle();

    if (petError || !pet) {
      return new Response(JSON.stringify({ error: "Pet not found" }), {
        status: 404,
        headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
      });
    }

    const { data: profile } = await serviceClient
      .from("profiles")
      .select("plan")
      .eq("id", userId)
      .maybeSingle();

    const subscriptionPlan = normalizePlan(profile?.plan);
    const petAge = pet.age == null ? null : Number(pet.age);
    const telemetryDogId = typeof pet.telemetry_dog_id === "string" ? pet.telemetry_dog_id : null;
    const telemetryRows = telemetryDogId ? await loadTelemetry(serviceClient, telemetryDogId) : [];
    const snapshot = buildTelemetrySnapshot(telemetryRows);

    // deterministic base score (independent of user's subscription plan)
    const baseRiskScore = calculateRiskScore(snapshot, petAge);

    // hybrid: ask IA for an adjustment suggestion, validate and apply
    let aiAdjustment = 0;
    let aiAdjustmentReason: string | null = null;
    let riskScore = baseRiskScore;

    if (modelsToken) {
      try {
        const adj = await generateScoreAdjustment(modelsToken, {
          petName: String(pet.name ?? "Unknown"),
          breed: String(pet.breed ?? "unknown"),
          subscriptionPlan,
          baseRiskScore,
          snapshot,
          age: petAge,
        });

        const rawAdj = typeof adj.adjustment === "number" && Number.isFinite(adj.adjustment)
          ? adj.adjustment
          : Number(adj.adjustment) || 0;

        // limit suggested adjustment to a safe range and round
        aiAdjustment = clamp(Math.round(rawAdj), -15, 15);
        aiAdjustmentReason = typeof adj.reason === "string" ? adj.reason : null;

        riskScore = clamp(Math.round(baseRiskScore + aiAdjustment), 0, 100);
      } catch (err) {
        console.error("AI adjustment failed:", err);
        // fallback: keep baseRiskScore
        riskScore = baseRiskScore;
      }
    }

    const riskBand = toRiskBand(riskScore);
    const recommendedPlan = recommendPlan(riskScore);
    const planDetails = PLAN_DETAILS[recommendedPlan];
    const planLabel = planDetails.label;
    const deductibleAmount = roundMoney((planDetails.coverageLimit * planDetails.deductiblePct) / 100);
    const monthlyPremium = roundMoney(planDetails.basePremium + riskScore * 0.12);
    const keyFactors = snapshot.flags.length > 0 ? snapshot.flags : ["normal profile"];
    const wearablePurchaseNote = planDetails.wearableRequired
      ? "basic plan requires a separate wearable purchase"
      : "wearable included";

    let policySummary = `${pet.name} matches the ${planLabel} policy with a ${riskBand} risk profile. ${wearablePurchaseNote}.`;
    let rationale = `The current subscription tier and biometrics support a score of ${riskScore}, a ${recommendedPlan} recommendation, and a ${planDetails.deductiblePct}% deductible.`;

    if (modelsToken) {
      try {
        const narrative = await generateNarrative(modelsToken, {
          petName: String(pet.name ?? "Unknown"),
          breed: String(pet.breed ?? "unknown"),
          subscriptionPlan,
          riskScore,
          riskBand,
          recommendedPlan,
          planLabel,
          monthlyPremium,
          coverageLimit: planDetails.coverageLimit,
          deductiblePct: planDetails.deductiblePct,
          deductibleAmount,
          wearableIncluded: planDetails.wearableIncluded,
          wearableRequired: planDetails.wearableRequired,
          snapshot,
        });

        const sanitizedNarrative = sanitizeNarrative(narrative, {
          petName: String(pet.name ?? "Unknown"),
          planLabel,
          recommendedPlan,
          riskBand,
          wearableRequired: planDetails.wearableRequired,
          deductiblePct: planDetails.deductiblePct,
        });

        policySummary = sanitizedNarrative.policy_summary;
        rationale = sanitizedNarrative.rationale;
      } catch (error) {
        console.error("Narrative generation failed:", error);
      }
    }

    const assessmentPayload = {
      user_id: userId,
      pet_id: pet.id,
      subscription_plan: subscriptionPlan,
      telemetry_dog_id: telemetryDogId,
      risk_score: riskScore,
      risk_band: riskBand,
      key_factors: keyFactors,
      biometrics_snapshot: snapshot,
    };

    const { data: riskAssessment, error: assessmentError } = await serviceClient
      .from("risk_assessments")
      .insert(assessmentPayload)
      .select()
      .single();

    if (assessmentError || !riskAssessment) {
      throw new Error(assessmentError?.message ?? "Failed to store risk assessment");
    }

    const policyPayload = {
      risk_assessment_id: riskAssessment.id,
      user_id: userId,
      pet_id: pet.id,
      recommended_plan: recommendedPlan,
      monthly_premium: monthlyPremium,
      coverage_limit: planDetails.coverageLimit,
      deductible: planDetails.deductiblePct,
      policy_summary: policySummary,
      rationale,
      policy_payload: {
        pet: {
          id: pet.id,
          name: pet.name,
          breed: pet.breed,
          animal_type: pet.animal_type,
          telemetry_dog_id: telemetryDogId,
        },
        plan_details: {
          ...planDetails,
          deductibleAmount,
        },
        pricing: {
          monthlyPremium,
          deductiblePct: planDetails.deductiblePct,
          deductibleAmount,
          wearableIncluded: planDetails.wearableIncluded,
          wearableRequired: planDetails.wearableRequired,
        },
        snapshot,
        ai_adjustment: aiAdjustment,
        ai_adjustment_reason: aiAdjustmentReason,
      },
      status: "recommended",
    };

    const { data: insurancePolicy, error: policyError } = await serviceClient
      .from("insurance_policies")
      .insert(policyPayload)
      .select()
      .single();

    if (policyError || !insurancePolicy) {
      throw new Error(policyError?.message ?? "Failed to store insurance policy");
    }

    const recommendation = toRecommendation(riskScore);

    const { data: uwRecommendation, error: recommendationError } = await serviceClient
      .from("uw_recommendations")
      .insert({
        risk_assessment_id: riskAssessment.id,
        insurance_policy_id: insurancePolicy.id,
        user_id: userId,
        pet_id: pet.id,
        recommendation,
        risk_note: rationale,
      })
      .select()
      .single();

    if (recommendationError || !uwRecommendation) {
      throw new Error(recommendationError?.message ?? "Failed to store recommendation");
    }

    return new Response(
      JSON.stringify({
        risk_assessment: riskAssessment,
        insurance_policy: insurancePolicy,
        uw_recommendation: uwRecommendation,
      }),
      {
        status: 200,
        headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
      },
    );
  } catch (error) {
    console.error("Underwriting function error:", error);
    return new Response(
      JSON.stringify({ error: error instanceof Error ? error.message : "Unknown error" }),
      {
        status: 500,
        headers: { ...CORS_HEADERS, "Content-Type": "application/json" },
      },
    );
  }
});

async function loadTelemetry(client: SupabaseClient, dogId: string): Promise<Record<string, unknown>[]> {
  try {
    const { data } = await client
      .from("dog_telemetry")
      .select("*")
      .eq("dog_id", dogId)
      .order("created_at", { ascending: false })
      .limit(80);

    return (data ?? []) as Record<string, unknown>[];
  } catch {
    const { data } = await client
      .from("dog_telemetry")
      .select("*")
      .eq("dog_id", dogId)
      .order("event_timestamp", { ascending: false })
      .limit(80);

    return (data ?? []) as Record<string, unknown>[];
  }
}

function buildTelemetrySnapshot(rows: Record<string, unknown>[]): TelemetrySnapshot {
  const latest = rows[0] ?? null;
  return {
    latest: latest
      ? {
          heart_rate: readNumber(latest, ["heart_rate", "hr"]),
          temperature: readNumber(latest, ["temperature", "temp"]),
          stress: readNumber(latest, ["stress", "stress_level"]),
          activity: readString(latest, ["activity", "activity_state", "activity_status"]),
          sleep: readNumber(latest, ["sleep_hours", "sleep"]),
          timestamp: readString(latest, ["created_at", "event_timestamp", "timestamp"]),
        }
      : null,
    averages: {
      heart_rate: average(rows.map((row) => readNumber(row, ["heart_rate", "hr"]))),
      temperature: average(rows.map((row) => readNumber(row, ["temperature", "temp"]))),
      stress: average(rows.map((row) => readNumber(row, ["stress", "stress_level"]))),
      sleep: average(rows.map((row) => readNumber(row, ["sleep_hours", "sleep"]))),
    },
    flags: collectFlags(rows),
    sampleSize: rows.length,
  };
}

function collectFlags(rows: Record<string, unknown>[]): string[] {
  const latest = rows[0] ?? null;
  const flags = new Set<string>();

  if (rows.length < 8) flags.add("limited history");

  const heartRate = readNumber(latest, ["heart_rate", "hr"]);
  const temperature = readNumber(latest, ["temperature", "temp"]);
  const stress = readNumber(latest, ["stress", "stress_level"]);
  const activity = readString(latest, ["activity", "activity_state", "activity_status"]);

  if (heartRate != null && heartRate > 160) flags.add("high heart rate");
  if (temperature != null && temperature > 39.2) flags.add("elevated temperature");
  if (stress != null && stress > 80) flags.add("high stress");
  if (activity != null && isLowActivity(activity)) flags.add("low activity");

  return [...flags];
}

function calculateRiskScore(snapshot: TelemetrySnapshot, age: number | null = null): number {
  // Base deterministic score should not depend on the user's subscription plan.
  let score = 35;

  const heartRate = readNumber(snapshot.latest, ["heart_rate", "hr"]);
  const temperature = readNumber(snapshot.latest, ["temperature", "temp"]);
  const stress = readNumber(snapshot.latest, ["stress", "stress_level"]);
  const sleep = readNumber(snapshot.latest, ["sleep", "sleep_hours"]);

  if (heartRate != null) {
    if (heartRate > 160) score += 16;
    else if (heartRate > 140) score += 11;
    else if (heartRate > 120) score += 6;
  }

  if (temperature != null) {
    if (temperature > 39.4) score += 14;
    else if (temperature > 39.0) score += 9;
    else if (temperature > 38.7) score += 4;
  }

  if (stress != null) {
    if (stress > 80) score += 12;
    else if (stress > 60) score += 7;
  }

  if (sleep != null && sleep < 7) score += 5;
  if (snapshot.flags.includes("limited history")) score += 4;
  if (snapshot.flags.includes("low activity")) score += 6;

  // Age-based adjustments (puppy / senior rules)
  if (age != null && Number.isFinite(age)) {
    if (age > 20) {
      // extremely old — increase risk significantly
      score += 30;
    } else if (age < 1) {
      // puppy
      score += 8;
    } else if (age >= 14) {
      // very senior
      score += 12;
    } else if (age >= 10) {
      // senior
      score += 8;
    }
  }

  return clamp(Math.round(score), 0, 100);
}

function toRiskBand(score: number): RiskBand {
  if (score < 25) return "low";
  if (score < 45) return "moderate";
  if (score < 70) return "elevated";
  if (score < 85) return "high";
  return "critical";
}

function recommendPlan(score: number): SubscriptionPlan {
  if (score < 30) return "basic";
  if (score < 50) return "plus";
  return "premium";
}

function toRecommendation(score: number): "keep_plan" | "upgrade_plan" | "manual_review" {
  if (score < 35) return "keep_plan";
  if (score < 85) return "upgrade_plan";
  return "manual_review";
}

async function generateNarrative(
  token: string,
  context: {
    petName: string;
    breed: string;
    subscriptionPlan: SubscriptionPlan;
    riskScore: number;
    riskBand: RiskBand;
    recommendedPlan: SubscriptionPlan;
    planLabel: string;
    monthlyPremium: number;
    coverageLimit: number;
    deductiblePct: number;
    deductibleAmount: number;
    wearableIncluded: boolean;
    wearableRequired: boolean;
    snapshot: TelemetrySnapshot;
  },
): Promise<{ policy_summary: string; rationale: string }> {
  const response = await fetch(`${GITHUB_MODELS_API}/chat/completions`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${token}`,
    },
    body: JSON.stringify({
      model: MODEL,
      messages: [
        {
          role: "user",
          content: [
            {
              type: "text",
              text: `You are an underwriting assistant for the Pata Segura app.
Return ONLY valid JSON in this exact format:
{
  "policy_summary": "short summary",
  "rationale": "short rationale"
}

Context:
- Pet: ${context.petName}
- Breed: ${context.breed}
- Subscription plan: ${context.subscriptionPlan}
- Risk score: ${context.riskScore}
- Risk band: ${context.riskBand}
- Recommended plan: ${context.recommendedPlan}
- Use exactly this plan label in prose: ${context.planLabel}
- Monthly premium: EUR ${context.monthlyPremium.toFixed(2)}
- Coverage limit: EUR ${context.coverageLimit}
- Deductible: ${context.deductiblePct}% (estimated deductible amount: EUR ${context.deductibleAmount.toFixed(2)})
- Wearable included: ${context.wearableIncluded ? "yes" : "no"}
- Wearable purchase required: ${context.wearableRequired ? "yes" : "no"}
- Telemetry snapshot: ${JSON.stringify(context.snapshot)}`,
            },
          ],
        },
      ],
      temperature: 0.5,
      top_p: 1,
      max_tokens: 256,
    }),
  });

  if (!response.ok) {
    throw new Error(`GitHub Models API error: ${response.status}`);
  }

  const data = await response.json();
  const content = String(data.choices?.[0]?.message?.content ?? "").trim();
  const parsed = parseJson(content);

  return {
    policy_summary: typeof parsed.policy_summary === "string"
      ? parsed.policy_summary
      : `${context.petName} fits the ${context.recommendedPlan} plan with a ${context.riskBand} risk profile. ${context.wearableRequired ? "A separate wearable purchase is required for the basic plan." : "Wearable included."}`,
    rationale: typeof parsed.rationale === "string"
      ? parsed.rationale
      : `The subscription tier and biometrics justify a score of ${context.riskScore}, a ${context.recommendedPlan} recommendation, and a ${context.deductiblePct}% deductible.`,
  };
}

function sanitizeNarrative(
  narrative: { policy_summary: string; rationale: string },
  context: {
    petName: string;
    planLabel: string;
    recommendedPlan: SubscriptionPlan;
    riskBand: RiskBand;
    wearableRequired: boolean;
    deductiblePct: number;
  },
): { policy_summary: string; rationale: string } {
  const hasConflict = [narrative.policy_summary, narrative.rationale].some((text) =>
    mentionsOtherPlan(text, context.recommendedPlan)
  );

  if (hasConflict) {
    return {
      policy_summary: `${context.petName} matches the ${context.planLabel} policy with a ${context.riskBand} risk profile. ${context.wearableRequired ? "A separate wearable purchase is required for the basic plan." : "Wearable included."}`,
      rationale: `The current subscription tier and biometrics support a ${context.recommendedPlan} recommendation with a ${context.deductiblePct}% deductible.`,
    };
  }

  return narrative;
}

function mentionsOtherPlan(text: string, expectedPlan: SubscriptionPlan): boolean {
  const lowered = text.toLowerCase();
  const plans: SubscriptionPlan[] = ["basic", "plus", "premium"];

  return plans.some((plan) => plan !== expectedPlan && new RegExp(`\\b${plan}\\b`, "i").test(lowered));
}

function parseJson(content: string): Record<string, unknown> {
  const cleaned = content.replace(/^```json\s*/i, "").replace(/^```\s*/i, "").replace(/```$/i, "");
  try {
    return JSON.parse(cleaned) as Record<string, unknown>;
  } catch {
    return {};
  }
}

function normalizePlan(plan: unknown): SubscriptionPlan {
  const value = String(plan ?? "basic").toLowerCase();
  if (value === "plus" || value === "premium") return value;
  return "basic";
}

function readNumber(row: Record<string, unknown> | null, keys: string[]): number | null {
  if (!row) return null;

  for (const key of keys) {
    const value = row[key];
    if (typeof value === "number" && Number.isFinite(value)) return value;
    if (typeof value === "string") {
      const parsed = Number(value);
      if (Number.isFinite(parsed)) return parsed;
    }
  }

  return null;
}

function readString(row: Record<string, unknown> | null, keys: string[]): string | null {
  if (!row) return null;

  for (const key of keys) {
    const value = row[key];
    if (typeof value === "string" && value.trim()) return value.trim();
    if (value != null) return String(value);
  }

  return null;
}

function average(values: Array<number | null>): number | null {
  const filtered = values.filter((value): value is number => typeof value === "number" && Number.isFinite(value));
  if (filtered.length === 0) return null;
  return filtered.reduce((sum, value) => sum + value, 0) / filtered.length;
}

function clamp(value: number, min: number, max: number): number {
  return Math.min(max, Math.max(min, value));
}

function roundMoney(value: number): number {
  return Math.round(value * 100) / 100;
}

function isLowActivity(activity: string): boolean {
  const lowered = activity.toLowerCase();
  return lowered.includes("inactive") || lowered.includes("rest") || lowered.includes("sleep");
}

async function generateScoreAdjustment(
  token: string,
  context: {
    petName: string;
    breed: string;
    subscriptionPlan: SubscriptionPlan;
    baseRiskScore: number;
    age: number | null;
    snapshot: TelemetrySnapshot;
  },
): Promise<{ adjustment: number | string; reason?: string }> {
  const response = await fetch(`${GITHUB_MODELS_API}/chat/completions`, {
    method: "POST",
    headers: {
      "Content-Type": "application/json",
      Authorization: `Bearer ${token}`,
    },
    body: JSON.stringify({
      model: MODEL,
      messages: [
        {
          role: "user",
          content: [
            {
              type: "text",
              text: `You are an underwriting assistant. Suggest a numeric adjustment to the deterministic risk score in the range -30..30.
Return ONLY valid JSON in this exact format:
{
  "adjustment": 0,
  "reason": "short explanation"
}

Context:
- Pet: ${context.petName}
- Breed: ${context.breed}
- Subscription plan: ${context.subscriptionPlan}
- Base risk score: ${context.baseRiskScore}
- Age: ${context.age}
- Telemetry snapshot: ${JSON.stringify(context.snapshot)}`,
            },
          ],
        },
      ],
      temperature: 0.0,
      top_p: 1,
      max_tokens: 120,
    }),
  });

  if (!response.ok) {
    throw new Error(`GitHub Models API error: ${response.status}`);
  }

  const data = await response.json();
  const content = String(data.choices?.[0]?.message?.content ?? "").trim();
  const parsed = parseJson(content);

  const adjVal = parsed.adjustment;
  const adjustment = typeof adjVal === "number" ? adjVal : (typeof adjVal === "string" ? Number(adjVal) : 0);

  return {
    adjustment: Number.isFinite(adjustment) ? adjustment : 0,
    reason: typeof parsed.reason === "string" ? parsed.reason : "",
  };
}