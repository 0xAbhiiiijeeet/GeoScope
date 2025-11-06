// Supabase Edge Function: analyze-with-ai
// Phase 3: Gemini AI integration for enhanced location insights

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// CORS headers
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

interface AnalyzeWithAIRequest {
  lat: number;
  lng: number;
  businessType: string;
}

serve(async (req) => {
  // Handle CORS preflight requests
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    // Parse request body
    const { lat, lng, businessType }: AnalyzeWithAIRequest = await req.json();

    // Validate input
    if (!lat || !lng || !businessType) {
      throw new Error("Missing required parameters: lat, lng, businessType");
    }

    console.log(`AI Analysis for: ${lat}, ${lng} (${businessType})`);

    // Step 1: Call analyze-location to get base analysis
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY")!;

    const analyzeResponse = await fetch(
      `${supabaseUrl}/functions/v1/analyze-location`,
      {
        method: "POST",
        headers: {
          "Content-Type": "application/json",
          Authorization: `Bearer ${supabaseAnonKey}`,
        },
        body: JSON.stringify({ lat, lng, businessType }),
      }
    );

    if (!analyzeResponse.ok) {
      const errorText = await analyzeResponse.text();
      throw new Error(`Location analysis failed: ${errorText}`);
    }

    const scoreData = await analyzeResponse.json();
    console.log(`Base analysis complete. GeoScore: ${scoreData.meta.geoScore}`);

    // Step 2: Generate AI insights using Gemini
    const aiInsight = await generateGeminiInsights(scoreData, businessType);

    // Step 3: Combine results
    const response = {
      ...scoreData,
      aiInsight,
    };

    // Step 4: Update database with AI insights
    try {
      const supabaseKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
      const supabase = createClient(supabaseUrl, supabaseKey);

      // Find and update the most recent analysis
      const { data: recentAnalysis } = await supabase
        .from("analysis_history")
        .select("id")
        .eq("lat", lat)
        .eq("lng", lng)
        .order("created_at", { ascending: false })
        .limit(1)
        .single();

      if (recentAnalysis) {
        await supabase
          .from("analysis_history")
          .update({ ai_insight: aiInsight })
          .eq("id", recentAnalysis.id);
      }
    } catch (dbError) {
      console.error("Database update error:", dbError);
      // Continue even if DB update fails
    }

    return new Response(JSON.stringify(response), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
      status: 200,
    });
  } catch (error) {
    console.error("Error:", error);
    return new Response(
      JSON.stringify({ error: error.message }),
      {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
        status: 400,
      }
    );
  }
});

// Generate AI insights using Gemini 1.5 Pro
async function generateGeminiInsights(
  scoreData: any,
  businessType: string
): Promise<any> {
  const geminiApiKey = Deno.env.get("GEMINI_API_KEY");
  if (!geminiApiKey) {
    console.warn("Gemini API key not found, using fallback insights");
    return generateFallbackInsights(scoreData, businessType);
  }

  try {
    const businessLabel = businessType.replace(/_/g, " ");
    const address = scoreData.location.address || "this location";
    const factors = scoreData.factors;
    const meta = scoreData.meta;

    // Construct detailed prompt for Gemini
    const prompt = `You are a location intelligence expert analyzing a business location.

Location Details:
- Address: ${address}
- Business Type: ${businessLabel}
- GeoScore: ${meta.geoScore}/100

Factor Scores (0-100):
- Foot Traffic: ${factors.footTraffic}/100 (Weight: 30%)
- Safety: ${factors.safety}/100 (Weight: 20%)
- Competition: ${factors.competition}/100 (Weight: 25%)
- Accessibility: ${factors.accessibility}/100 (Weight: 25%)

Confidence Metrics:
- Data Quality: ${meta.dataQuality}%
- Consistency: ${meta.consistencyScore}%
- Overall Confidence: ${meta.confidenceLevel}%

Based on this data, provide a comprehensive business location analysis in JSON format with the following structure:
{
  "summary": "2-3 sentence executive summary explaining why this location received this score and what it means for a ${businessLabel}",
  "recommendations": ["actionable recommendation 1", "actionable recommendation 2", "actionable recommendation 3", "actionable recommendation 4"],
  "bestFitBusinesses": ["business type 1", "business type 2", "business type 3", "business type 4", "business type 5"],
  "strengths": ["key strength 1", "key strength 2"],
  "weaknesses": ["key weakness 1", "key weakness 2"],
  "marketingTips": ["tip 1", "tip 2", "tip 3"]
}

Requirements:
1. Be specific and data-driven based on the scores provided
2. Recommendations should be actionable and relevant to the business type
3. Best fit businesses should be ranked by suitability to this location's profile
4. Identify 2-3 key strengths and weaknesses based on the factor scores
5. Provide practical marketing tips that leverage the location's advantages
6. Keep summary under 100 words
7. All arrays should have the exact number of items specified above

Respond ONLY with valid JSON, no additional text.`;

    // Call Gemini API
    const geminiUrl =
      "https://generativelanguage.googleapis.com/v1beta/models/gemini-1.5-pro-latest:generateContent";

    const geminiResponse = await fetch(`${geminiUrl}?key=${geminiApiKey}`, {
      method: "POST",
      headers: {
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        contents: [
          {
            parts: [{ text: prompt }],
          },
        ],
        generationConfig: {
          temperature: 0.7,
          topK: 40,
          topP: 0.95,
          maxOutputTokens: 2048,
        },
        safetySettings: [
          {
            category: "HARM_CATEGORY_HARASSMENT",
            threshold: "BLOCK_MEDIUM_AND_ABOVE",
          },
          {
            category: "HARM_CATEGORY_HATE_SPEECH",
            threshold: "BLOCK_MEDIUM_AND_ABOVE",
          },
          {
            category: "HARM_CATEGORY_SEXUALLY_EXPLICIT",
            threshold: "BLOCK_MEDIUM_AND_ABOVE",
          },
          {
            category: "HARM_CATEGORY_DANGEROUS_CONTENT",
            threshold: "BLOCK_MEDIUM_AND_ABOVE",
          },
        ],
      }),
    });

    if (!geminiResponse.ok) {
      const errorText = await geminiResponse.text();
      console.error("Gemini API error:", errorText);
      return generateFallbackInsights(scoreData, businessType);
    }

    const geminiData = await geminiResponse.json();
    console.log("Gemini response received");

    // Extract text from Gemini response
    const candidates = geminiData.candidates;
    if (!candidates || candidates.length === 0) {
      throw new Error("No response from Gemini");
    }

    const content = candidates[0].content;
    const parts = content.parts;
    if (!parts || parts.length === 0) {
      throw new Error("Empty response from Gemini");
    }

    let aiText = parts[0].text;

    // Clean up response - remove markdown code blocks if present
    aiText = aiText.replace(/```json\n?/g, "").replace(/```\n?/g, "").trim();

    // Parse JSON response
    try {
      const aiInsight = JSON.parse(aiText);

      // Validate response structure
      if (
        !aiInsight.summary ||
        !Array.isArray(aiInsight.recommendations) ||
        !Array.isArray(aiInsight.bestFitBusinesses)
      ) {
        console.warn("Invalid Gemini response structure, using fallback");
        return generateFallbackInsights(scoreData, businessType);
      }

      // Ensure arrays have content
      if (aiInsight.recommendations.length === 0) {
        aiInsight.recommendations = generateFallbackRecommendations(
          scoreData.factors
        );
      }
      if (aiInsight.bestFitBusinesses.length === 0) {
        aiInsight.bestFitBusinesses = generateFallbackBusinesses(
          scoreData.factors
        );
      }

      console.log("✅ Gemini AI insights generated successfully");
      return aiInsight;
    } catch (parseError) {
      console.error("Failed to parse Gemini response:", parseError);
      console.log("Raw response:", aiText);
      return generateFallbackInsights(scoreData, businessType);
    }
  } catch (error) {
    console.error("Gemini API error:", error);
    return generateFallbackInsights(scoreData, businessType);
  }
}

// Fallback insights if Gemini is unavailable
function generateFallbackInsights(scoreData: any, businessType: string): any {
  const geoScore = scoreData.meta.geoScore;
  const factors = scoreData.factors;
  const businessLabel = businessType.replace(/_/g, " ");

  let summary = "";
  if (geoScore >= 80) {
    summary = `Excellent location for a ${businessLabel}. This area demonstrates strong fundamentals across all key factors, with particularly high foot traffic and accessibility. The location shows great promise for business success.`;
  } else if (geoScore >= 70) {
    summary = `Very good location with solid potential for a ${businessLabel}. Strong performance in accessibility and foot traffic provide a good foundation, though there are opportunities for improvement in some areas.`;
  } else if (geoScore >= 60) {
    summary = `Good location with moderate potential for a ${businessLabel}. The area shows balanced characteristics with both strengths and challenges to consider in your business strategy.`;
  } else if (geoScore >= 50) {
    summary = `Fair location for a ${businessLabel}. Several factors require attention, particularly in competition and accessibility. Success will depend on strong differentiation and marketing efforts.`;
  } else {
    summary = `Below average location for a ${businessLabel}. Multiple factors present challenges. Consider alternative locations or substantial investment in marketing and customer acquisition strategies.`;
  }

  return {
    summary,
    recommendations: generateFallbackRecommendations(factors),
    bestFitBusinesses: generateFallbackBusinesses(factors),
    strengths: identifyStrengths(factors),
    weaknesses: identifyWeaknesses(factors),
    marketingTips: generateMarketingTips(factors),
  };
}

function generateFallbackRecommendations(factors: any): string[] {
  const recommendations = [];

  if (factors.footTraffic < 60) {
    recommendations.push(
      "Increase visibility with outdoor signage and street-level marketing to attract passing traffic"
    );
    recommendations.push(
      "Partner with nearby high-traffic businesses for cross-promotion opportunities"
    );
  } else {
    recommendations.push(
      "Leverage high foot traffic with engaging window displays and sidewalk promotions"
    );
  }

  if (factors.safety < 60) {
    recommendations.push(
      "Improve evening lighting and consider security cameras to enhance perceived safety"
    );
    recommendations.push(
      "Join local business improvement area programs to advocate for neighborhood safety"
    );
  }

  if (factors.competition < 60) {
    recommendations.push(
      "Differentiate your offering with unique products, services, or exceptional customer experience"
    );
    recommendations.push(
      "Focus on a specific niche market to avoid direct competition with nearby businesses"
    );
  }

  if (factors.accessibility < 60) {
    recommendations.push(
      "Highlight proximity to transit stations in all marketing materials and online listings"
    );
    recommendations.push(
      "Provide clear parking and access information on your website and social media"
    );
  }

  if (recommendations.length === 0) {
    recommendations.push(
      "Maintain strong online presence to complement your excellent physical location"
    );
    recommendations.push(
      "Consider extended operating hours to maximize foot traffic potential"
    );
  }

  return recommendations.slice(0, 4);
}

function generateFallbackBusinesses(factors: any): string[] {
  const businesses = [];

  if (factors.footTraffic >= 70) {
    businesses.push("Quick Service Restaurant", "Coffee Shop", "Retail Store");
  }
  if (factors.accessibility >= 70) {
    businesses.push("Convenience Store", "Pharmacy", "Fitness Center");
  }
  if (factors.safety >= 70) {
    businesses.push("Professional Services", "Family Restaurant");
  }
  if (factors.competition < 50) {
    businesses.push("Specialty Store", "Boutique", "Unique Concept Café");
  }

  // Ensure we have at least 5 unique suggestions
  const allOptions = [
    "Coffee Shop",
    "Café",
    "Quick Service Restaurant",
    "Retail Store",
    "Convenience Store",
    "Pharmacy",
    "Fitness Center",
    "Salon",
    "Professional Office",
    "Co-working Space",
  ];

  const unique = Array.from(new Set([...businesses, ...allOptions]));
  return unique.slice(0, 5);
}

function identifyStrengths(factors: any): string[] {
  const strengths = [];
  const scores = [
    { name: "High foot traffic from surrounding area", score: factors.footTraffic },
    { name: "Safe and secure neighborhood environment", score: factors.safety },
    { name: "Low competition from similar businesses", score: factors.competition },
    { name: "Excellent public transit accessibility", score: factors.accessibility },
  ];

  scores.sort((a, b) => b.score - a.score);
  return scores.slice(0, 2).map((s) => s.name);
}

function identifyWeaknesses(factors: any): string[] {
  const weaknesses = [];
  const scores = [
    { name: "Limited foot traffic in the area", score: factors.footTraffic },
    { name: "Safety concerns or negative perception", score: factors.safety },
    { name: "High concentration of competing businesses", score: factors.competition },
    { name: "Limited public transportation options", score: factors.accessibility },
  ];

  scores.sort((a, b) => a.score - b.score);
  return scores.slice(0, 2).map((s) => s.name);
}

function generateMarketingTips(factors: any): string[] {
  const tips = [];

  if (factors.footTraffic >= 70) {
    tips.push("Use eye-catching window displays to convert foot traffic into customers");
  }
  if (factors.accessibility >= 70) {
    tips.push("Emphasize 'Steps from the subway' or 'Easy transit access' in all marketing");
  }
  if (factors.safety >= 70) {
    tips.push("Highlight the safe, family-friendly neighborhood in your branding");
  }

  tips.push("Develop a strong Google My Business presence for local search visibility");
  tips.push("Engage with the local community through events and social media");
  tips.push("Offer location-based promotions to attract nearby workers and residents");

  return tips.slice(0, 3);
}
