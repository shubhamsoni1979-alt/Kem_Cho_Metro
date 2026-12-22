// delete-account: permanently deletes the signed-in user.
//
// Deploy:  supabase functions deploy delete-account
// The function reads SUPABASE_URL, SUPABASE_ANON_KEY and
// SUPABASE_SERVICE_ROLE_KEY from the environment Supabase provides. The
// service role key never leaves the server.
//
// Body: { confirm: "DELETE" }
// OK:   200 { deleted: true }
// Error: { error: <code> } with codes:
//   not_signed_in (401), bad_request (400), server_error (500)
//
// Only the caller's own account can be deleted: the user id comes from
// their verified token, never from the body. Deleting the auth user removes
// the profile, and every other table cascades from the profile.

import { createClient } from "jsr:@supabase/supabase-js@2";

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

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return reply(405, { error: "bad_request" });

  const url = Deno.env.get("SUPABASE_URL")!;
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY")!;
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

  try {
    // 1. A real signed-in user. The anon key alone has no user, so it fails.
    const token = (req.headers.get("Authorization") ?? "")
      .replace(/^Bearer\s+/i, "");
    if (!token) return reply(401, { error: "not_signed_in" });
    const auth = createClient(url, anonKey, {
      auth: { persistSession: false },
    });
    const { data, error: userError } = await auth.auth.getUser(token);
    const user = data?.user;
    if (userError || !user) return reply(401, { error: "not_signed_in" });

    // 2. The same word the dialog asks for, so a stray call can't delete.
    let body: unknown;
    try {
      body = await req.json();
    } catch {
      return reply(400, { error: "bad_request" });
    }
    if ((body as { confirm?: unknown } | null)?.confirm !== "DELETE") {
      return reply(400, { error: "bad_request" });
    }

    // 3. Delete for good (not a soft delete).
    const admin = createClient(url, serviceKey, {
      auth: { persistSession: false },
    });
    const { error } = await admin.auth.admin.deleteUser(user.id);
    if (error) throw error;
    return reply(200, { deleted: true });
  } catch (e) {
    // Never echo internal errors to the client.
    console.error("delete-account failed", e instanceof Error ? e.message : e);
    return reply(500, { error: "server_error" });
  }
});
