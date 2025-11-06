// Supabase Edge Function: analyze-location
// Phase 2: Real Google Maps API integration for location scoring

import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

// CORS headers
const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

interface AnalyzeLocationRequest {
  lat: number;
  lng: number;
  businessType: string;
}

interface POI {
  name: string;
  types: string[];
  location: { lat: number; lng: number };
  vicinity?: string;
}

interface FactorScores {
  footTraffic: number;
  safety: number;
  competition: number;
  accessibility: number;
}

serve(async (req) => {
  // Handle CORS preflight requests
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    // Parse request body
    const { lat, lng, businessType }: AnalyzeLocationRequest = await req.json();

    // Validate input
    if (!lat || !lng || !businessType) {
      throw new Error("Missing required parameters: lat, lng, businessType");
    }

    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) {
      throw new Error("Invalid coordinates");
    }

    // Get Google Maps API key from environment
    const googleApiKey = Deno.env.get("GOOGLE_MAPS_API_KEY");
    if (!googleApiKey) {
      throw new Error("Google Maps API key not configured");
    }

    console.log(`Analyzing location: ${lat}, ${lng} for ${businessType}`);

    // Step 1: Get address from coordinates (Geocoding API)
    const address = await reverseGeocode(lat, lng, googleApiKey);

    // Step 2: Fetch POIs in the area
    const allPOIs = await fetchNearbyPlaces(lat, lng, googleApiKey);
    console.log(`Found ${allPOIs.length} POIs in the area`);

    // Step 3: Calculate factor scores
    const factors = calculateFactorScores(lat, lng, businessType, allPOIs);

    // Step 4: Calculate GeoScore (weighted average)
    const geoScore =
      factors.footTraffic * 0.3 +
      factors.safety * 0.2 +
      factors.competition * 0.25 +
      factors.accessibility * 0.25;

    // Step 5: Calculate meta scores
    const scores = [
      factors.footTraffic,
      factors.safety,
      factors.competition,
      factors.accessibility,
    ];
    const mean = scores.reduce((a, b) => a + b, 0) / scores.length;
    const variance =
      scores.reduce((sum, score) => sum + Math.pow(score - mean, 2), 0) /
      scores.length;
    const stdDev = Math.sqrt(variance);
    const consistencyScore = Math.max(0, 100 - stdDev * 2);

    // Data quality based on number of POIs found
    const dataQuality = Math.min(100, (allPOIs.length / 50) * 100);
    const confidenceLevel = (consistencyScore + dataQuality) / 2;

    // Prepare response
    const response = {
      location: {
        address,
        lat,
        lng,
        businessType,
      },
      factors,
      meta: {
        geoScore: Math.round(geoScore * 10) / 10,
        consistencyScore: Math.round(consistencyScore * 10) / 10,
        dataQuality: Math.round(dataQuality * 10) / 10,
        confidenceLevel: Math.round(confidenceLevel * 10) / 10,
      },
      debug: {
        totalPOIs: allPOIs.length,
        timestamp: new Date().toISOString(),
      },
    };

    // Save to database
    try {
      const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
      const supabaseKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
      const supabase = createClient(supabaseUrl, supabaseKey);

      await supabase.from("analysis_history").insert({
        lat,
        lng,
        address,
        business_type: businessType,
        score_data: {
          factors,
          meta: response.meta,
        },
      });
    } catch (dbError) {
      console.error("Database save error:", dbError);
      // Continue even if DB save fails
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

// Reverse geocode coordinates to address
async function reverseGeocode(
  lat: number,
  lng: number,
  apiKey: string
): Promise<string> {
  try {
    const url = `https://maps.googleapis.com/maps/api/geocode/json?latlng=${lat},${lng}&key=${apiKey}`;
    const response = await fetch(url);
    const data = await response.json();

    if (data.results && data.results.length > 0) {
      return data.results[0].formatted_address;
    }
    return `${lat.toFixed(4)}, ${lng.toFixed(4)}`;
  } catch (error) {
    console.error("Geocoding error:", error);
    return `${lat.toFixed(4)}, ${lng.toFixed(4)}`;
  }
}

// Fetch nearby places using Google Places API
async function fetchNearbyPlaces(
  lat: number,
  lng: number,
  apiKey: string
): Promise<POI[]> {
  try {
    const radius = 2000; // 2km
    const url = `https://maps.googleapis.com/maps/api/place/nearbysearch/json?location=${lat},${lng}&radius=${radius}&key=${apiKey}`;

    const response = await fetch(url);
    const data = await response.json();

    if (data.status === "OK" && data.results) {
      return data.results.map((place: any) => ({
        name: place.name,
        types: place.types || [],
        location: place.geometry.location,
        vicinity: place.vicinity,
      }));
    }

    console.warn("Places API status:", data.status);
    return [];
  } catch (error) {
    console.error("Places API error:", error);
    return [];
  }
}

// Calculate distance between two points (Haversine formula)
function calculateDistance(
  lat1: number,
  lng1: number,
  lat2: number,
  lng2: number
): number {
  const R = 6371000; // Earth's radius in meters
  const dLat = toRadians(lat2 - lat1);
  const dLng = toRadians(lng2 - lng1);

  const a =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(toRadians(lat1)) *
      Math.cos(toRadians(lat2)) *
      Math.sin(dLng / 2) *
      Math.sin(dLng / 2);

  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
  return R * c; // Distance in meters
}

function toRadians(degrees: number): number {
  return degrees * (Math.PI / 180);
}

// Calculate factor scores using real POI data
function calculateFactorScores(
  lat: number,
  lng: number,
  businessType: string,
  allPOIs: POI[]
): FactorScores {
  // 1. FOOT TRAFFIC SCORE (30%)
  const footTrafficTypes = [
    "shopping_mall",
    "restaurant",
    "cafe",
    "transit_station",
    "subway_station",
    "bus_station",
    "train_station",
    "tourist_attraction",
    "movie_theater",
    "gym",
    "park",
    "supermarket",
    "convenience_store",
  ];

  const footTrafficPOIs = allPOIs.filter((poi) =>
    poi.types.some((type) => footTrafficTypes.includes(type))
  );

  // Calculate score with exponential distance decay
  let footTrafficScore = 0;
  footTrafficPOIs.forEach((poi) => {
    const distance = calculateDistance(
      lat,
      lng,
      poi.location.lat,
      poi.location.lng
    );
    // Exponential decay: closer POIs have more weight
    const weight = Math.exp(-distance / 500); // 500m decay constant
    footTrafficScore += weight * 10;
  });
  footTrafficScore = Math.min(100, footTrafficScore);

  // 2. SAFETY SCORE (20%)
  const safetyPositiveTypes = ["police", "hospital", "fire_station", "pharmacy"];
  const safetyNegativeTypes = ["bar", "night_club", "liquor_store"];

  const positivePOIs = allPOIs.filter((poi) =>
    poi.types.some((type) => safetyPositiveTypes.includes(type))
  );
  const negativePOIs = allPOIs.filter((poi) =>
    poi.types.some((type) => safetyNegativeTypes.includes(type))
  );

  let safetyScore = 50; // Base score
  positivePOIs.forEach((poi) => {
    const distance = calculateDistance(
      lat,
      lng,
      poi.location.lat,
      poi.location.lng
    );
    if (distance < 1000) {
      safetyScore += (1000 - distance) / 100; // Closer = better
    }
  });

  negativePOIs.forEach((poi) => {
    const distance = calculateDistance(
      lat,
      lng,
      poi.location.lat,
      poi.location.lng
    );
    if (distance < 500) {
      safetyScore -= (500 - distance) / 50; // Closer = worse
    }
  });

  safetyScore = Math.max(0, Math.min(100, safetyScore));

  // 3. COMPETITION SCORE (25%)
  // Map business types to Google Place types
  const businessTypeMap: { [key: string]: string[] } = {
    retail_store: ["store", "clothing_store", "shoe_store", "jewelry_store"],
    restaurant: ["restaurant", "meal_takeaway", "meal_delivery"],
    cafe: ["cafe", "bakery"],
    gym: ["gym", "fitness_center"],
    salon: ["beauty_salon", "hair_care", "spa"],
    pharmacy: ["pharmacy", "drugstore"],
    grocery: ["supermarket", "grocery_or_supermarket"],
    office: ["office", "real_estate_agency"],
  };

  const competitorTypes = businessTypeMap[businessType] || [businessType];
  const competitors = allPOIs.filter((poi) =>
    poi.types.some((type) => competitorTypes.includes(type))
  );

  // More competitors within 1km = lower score
  const nearbyCompetitors = competitors.filter((poi) => {
    const distance = calculateDistance(
      lat,
      lng,
      poi.location.lat,
      poi.location.lng
    );
    return distance < 1000;
  });

  // Inverse scoring: fewer competitors = higher score
  let competitionScore = 100 - nearbyCompetitors.length * 10;
  competitionScore = Math.max(0, Math.min(100, competitionScore));

  // 4. ACCESSIBILITY SCORE (25%)
  const transitTypes = [
    "bus_station",
    "subway_station",
    "train_station",
    "transit_station",
    "light_rail_station",
  ];

  const transitStations = allPOIs.filter((poi) =>
    poi.types.some((type) => transitTypes.includes(type))
  );

  let accessibilityScore = 0;
  if (transitStations.length === 0) {
    accessibilityScore = 20; // Base score even without transit
  } else {
    // Find closest transit station
    let minDistance = Infinity;
    transitStations.forEach((poi) => {
      const distance = calculateDistance(
        lat,
        lng,
        poi.location.lat,
        poi.location.lng
      );
      if (distance < minDistance) {
        minDistance = distance;
      }
    });

    // Log-scaled distance scoring
    if (minDistance < 200) {
      accessibilityScore = 100;
    } else if (minDistance < 500) {
      accessibilityScore = 90;
    } else if (minDistance < 1000) {
      accessibilityScore = 70;
    } else if (minDistance < 2000) {
      accessibilityScore = 50;
    } else {
      accessibilityScore = 30;
    }

    // Bonus for multiple transit options
    const uniqueTransitTypes = new Set(
      transitStations.flatMap((poi) => poi.types)
    );
    accessibilityScore += Math.min(20, uniqueTransitTypes.size * 5);
    accessibilityScore = Math.min(100, accessibilityScore);
  }

  return {
    footTraffic: Math.round(footTrafficScore),
    safety: Math.round(safetyScore),
    competition: Math.round(competitionScore),
    accessibility: Math.round(accessibilityScore),
  };
}
