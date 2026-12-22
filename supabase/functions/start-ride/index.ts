// start-ride: opens a 45-minute ride session if the phone is at a station.
//
// Deploy:  supabase functions deploy start-ride
// The function reads SUPABASE_URL, SUPABASE_ANON_KEY and
// SUPABASE_SERVICE_ROLE_KEY from the environment Supabase provides. The
// service role key never leaves the server.
//
// Body: { lat: number, lng: number, accuracy: number, mocked: boolean }
// OK:   200 { station: 1-18, expires_at: ISO string }
// Error: { error: <code> } with codes:
//   not_signed_in (401), banned (403), bad_request (400), rate_limited (429),
//   mocked_location (403), low_accuracy (422), too_far (403),
//   not_configured (503), server_error (500)
//
// Coordinates are only used for the distance check. They are never stored
// or logged.

import { createClient } from "jsr:@supabase/supabase-js@2";

// [lat, lng] of each station from OpenStreetMap (ODbL), in the same order as
// assets/timetable.json. Keep both lists the same. null skips a station.
const STATIONS: ([number, number] | null)[] = [
  [23.05021, 72.50701], // 1  Thaltej Gam
  [23.04975, 72.51602], // 2  Thaltej
  [23.04818, 72.52442], // 3  Doordarshan Kendra
  [23.04588, 72.53487], // 4  Gurukul Road
  [23.04485, 72.54353], // 5  Gujarat University
  [23.0407, 72.55297], // 6  Commerce Six Roads
  [23.03984, 72.56168], // 7  SP Stadium
  [23.03756, 72.56706], // 8  Old High Court
  [23.03921, 72.58103], // 9  Shahpur
  [23.02879, 72.58678], // 10 Gheekanta
  [23.02469, 72.60314], // 11 Kalupur Railway Station
  [23.01546, 72.607], // 12 Kankaria East
  [23.01067, 72.61801], // 13 Apparel Park
  [23.00787, 72.62838], // 14 Amraiwadi
  [23.00547, 72.63541], // 15 Rabari Colony
  [23.0036, 72.64759], // 16 Vastral
  [22.99994, 72.65853], // 17 Nirant Cross Road
  [22.99714, 72.66739], // 18 Vastral Gam
];

const MAX_ACCURACY_M = 50;
const MAX_DISTANCE_M = 100;
const MAX_STARTS_PER_HOUR = 5;
const SESSION_MINUTES = 45;

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

function reply(status: number, body: Record<string, unknown>): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });
}

/** Distance in metres between two points (haversine). */
function distanceM(lat1: number, lng1: number, lat2: number, lng2: number) {
  const r = 6371000;
  const rad = Math.PI / 180;
  const dLat = (lat2 - lat1) * rad;
  const dLng = (lng2 - lng1) * rad;
  const a = Math.sin(dLat / 2) ** 2 +
    Math.cos(lat1 * rad) * Math.cos(lat2 * rad) * Math.sin(dLng / 2) ** 2;
  return 2 * r * Math.asin(Math.sqrt(a));
}

/** The nearest configured station: its id (1-18) and distance. */
function nearestStation(lat: number, lng: number) {
  let best: { id: number; distance: number } | null = null;
  STATIONS.forEach((coords, i) => {
    if (!coords) return;
    const d = distanceM(lat, lng, coords[0], coords[1]);
    if (!best || d < best.distance) best = { id: i + 1, distance: d };
  });
  return best as { id: number; distance: number } | null;
}

function isNum(v: unknown): v is number {
  return typeof v === "number" && Number.isFinite(v);
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply(405, { error: "bad_request" });

  const url = Deno.env.get("SUPABASE_URL")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

  // 1. A real signed-in user. The anon key alone has no user, so it fails.
  const token = (req.headers.get("Authorization") ?? "")
    .replace(/^Bearer\s+/i, "");
  if (!token) return reply(401, { error: "not_signed_in" });
  const auth = createClient(url, anonKey, {
    auth: { persistSession: false },
  });
  const { data: userData, error: userError } = await auth.auth.getUser(token);
  const user = userData?.user;
  if (userError || !user) return reply(401, { error: "not_signed_in" });

  // 2. A well-formed body.
  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return reply(400, { error: "bad_request" });
  }
  const { lat, lng, accuracy, mocked } = body;
  if (
    !isNum(lat) || !isNum(lng) || !isNum(accuracy) ||
    typeof mocked !== "boolean" ||
    Math.abs(lat) > 90 || Math.abs(lng) > 180 || accuracy < 0
  ) {
    return reply(400, { error: "bad_request" });
  }

  const admin = createClient(url, serviceKey, {
    auth: { persistSession: false },
  });

  try {
    // Banned users can't start rides.
    const { data: profile, error: profileError } = await admin
      .from("profiles")
      .select("banned")
      .eq("id", user.id)
      .maybeSingle();
    if (profileError) throw profileError;
    if (!profile || profile.banned) return reply(403, { error: "banned" });

    // 3. At most 5 attempts per hour. Every attempt counts, so guessing
    //    locations is slow.
    const since = new Date(Date.now() - 60 * 60 * 1000).toISOString();
    const { count, error: countError } = await admin
      .from("ride_starts")
      .select("id", { count: "exact", head: true })
      .eq("user_id", user.id)
      .gte("created_at", since);
    if (countError) throw countError;
    if ((count ?? 0) >= MAX_STARTS_PER_HOUR) {
      return reply(429, { error: "rate_limited" });
    }
    const { error: logError } = await admin
      .from("ride_starts")
      .insert({ user_id: user.id });
    if (logError) throw logError;

    // 4. Location checks.
    if (mocked) return reply(403, { error: "mocked_location" });
    if (accuracy > MAX_ACCURACY_M) return reply(422, { error: "low_accuracy" });
    const nearest = nearestStation(lat, lng);
    if (!nearest) return reply(503, { error: "not_configured" });
    if (nearest.distance > MAX_DISTANCE_M) {
      return reply(403, { error: "too_far" });
    }

    // 5. Open the session. Only the station id is stored.
    const expiresAt = new Date(Date.now() + SESSION_MINUTES * 60 * 1000)
      .toISOString();
    const { error: upsertError } = await admin.from("ride_sessions").upsert({
      user_id: user.id,
      station: nearest.id,
      expires_at: expiresAt,
    });
    if (upsertError) throw upsertError;

    // 6. Streak and station stamp (M10). The ride is already open, so a
    //    failure here is logged and not shown to the rider.
    const { error: statsError } = await admin.rpc("record_ride", {
      p_user: user.id,
      p_station: nearest.id,
    });
    if (statsError) console.error("record_ride failed", statsError.message);

    return reply(200, { station: nearest.id, expires_at: expiresAt });
  } catch (_e) {
    // Never echo internal errors to the client.
    return reply(500, { error: "server_error" });
  }
});
