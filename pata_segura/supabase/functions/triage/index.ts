import { serve } from "https://deno.land/std@0.168.0/http/server.ts";

const GITHUB_MODELS_API = "https://models.inference.ai.azure.com";
const MODEL = "gpt-4o-mini";

interface TriageRequest {
  image: string; // base64 encoded image
}

interface TriageResponse {
  severity: "low" | "medium" | "high";
  visible_signs: string[];
  recommendation: "monitor" | "tele-vet" | "urgent vet visit";
  disclaimer: string;
}

serve(async (req: Request) => {
  // Handle CORS
  if (req.method === "OPTIONS") {
    return new Response(null, {
      status: 200,
      headers: {
        "Access-Control-Allow-Origin": "*",
        "Access-Control-Allow-Methods": "POST, OPTIONS",
        "Access-Control-Allow-Headers": "Content-Type",
      },
    });
  }

  if (req.method !== "POST") {
    return new Response(
      JSON.stringify({ error: "Method not allowed" }),
      { status: 405, headers: { "Content-Type": "application/json" } }
    );
  }

  try {
    const { image } = (await req.json()) as TriageRequest;

    if (!image) {
      return new Response(
        JSON.stringify({ error: "Image is required" }),
        { status: 400, headers: { "Content-Type": "application/json" } }
      );
    }

    const token = Deno.env.get("GITHUB_MODELS_TOKEN");
    if (!token) {
      return new Response(
        JSON.stringify({ error: "Server configuration error" }),
        { status: 500, headers: { "Content-Type": "application/json" } }
      );
    }

    // Call GitHub Models API with vision capability
    const response = await fetch(
      `${GITHUB_MODELS_API}/chat/completions`,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          "Authorization": `Bearer ${token}`,
        },
        body: JSON.stringify({
          model: MODEL,
          messages: [
            {
              role: "user",
              content: [
                {
                  type: "text",
                  text: `You are a veterinary triage assistant. Analyze this pet photo and provide a preliminary triage assessment (NOT a diagnosis). 
                  
                  Return ONLY valid JSON with this exact structure (no markdown, no extra text):
                  {
                    "severity": "low" | "medium" | "high",
                    "visible_signs": ["sign1", "sign2"],
                    "recommendation": "monitor" | "tele-vet" | "urgent vet visit",
                    "disclaimer": "Preliminary triage only, not a diagnosis."
                  }
                  
                  Guidelines:
                  - Severity: low (no obvious issues), medium (minor concerns), high (concerning signs)
                  - visible_signs: List what you observe (e.g., "limping", "discharge", "swelling")
                  - recommendation: monitor (regular check-in), tele-vet (video consult), urgent vet visit (immediate care needed)`,
                },
                {
                  type: "image_url",
                  image_url: {
                    url: `data:image/jpeg;base64,${image}`,
                  },
                },
              ],
            },
          ],
          temperature: 1,
          top_p: 1,
          max_tokens: 1024,
        }),
      }
    );

    if (!response.ok) {
      const error = await response.text();
      console.error("GitHub API error:", error);
      throw new Error(`GitHub Models API error: ${response.status}`);
    }

    const data = await response.json();
    const content = data.choices[0]?.message?.content || "";

    // Parse JSON response
    let triageResult: TriageResponse;
    try {
      triageResult = JSON.parse(content);
    } catch {
      // If parsing fails, create a default response
      console.error("Failed to parse LLM response:", content);
      triageResult = {
        severity: "medium",
        visible_signs: ["Unable to analyze image"],
        recommendation: "tele-vet",
        disclaimer: "Preliminary triage only, not a diagnosis.",
      };
    }

    return new Response(
      JSON.stringify(triageResult),
      {
        status: 200,
        headers: {
          "Content-Type": "application/json",
          "Access-Control-Allow-Origin": "*",
        },
      }
    );
  } catch (error) {
    console.error("Error:", error);
    return new Response(
      JSON.stringify({
        error: error instanceof Error ? error.message : "Unknown error",
      }),
      {
        status: 500,
        headers: {
          "Content-Type": "application/json",
          "Access-Control-Allow-Origin": "*",
        },
      }
    );
  }
});
