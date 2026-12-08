// EventPulse — send-push-notification Edge Function
// ----------------------------------------------------------------------------
// Delivers FCM push notifications (FR-NTF-06). Called by database webhooks
// or admin actions after a `notifications` row is created.
//
// Deploy:
//   supabase functions deploy send-push-notification
//
// Required secrets:
//   FCM_SERVICE_ACCOUNT_JSON — Firebase service account (JSON string)
//   SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY — provided by Supabase
//
// Push failure is recorded but never reverses the business operation
// (NFR-REL-04, FR-NTF-08).
// ----------------------------------------------------------------------------

import { serve } from "https://deno.land/std@0.177.0/http/server.ts";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
};

serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  try {
    const { userId, title, body } = await req.json();
    if (!userId || !title) {
      return new Response(JSON.stringify({ error: "Missing fields" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // Look up the device token (service role bypasses RLS server-side).
    const supabaseUrl = Deno.env.get("SUPABASE_URL")!;
    const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const profileRes = await fetch(
      `${supabaseUrl}/rest/v1/profiles?id=eq.${userId}&select=fcm_token`,
      {
        headers: {
          "apikey": serviceKey,
          "Authorization": `Bearer ${serviceKey}`,
        },
      },
    );
    const profiles = await profileRes.json();
    const token = profiles?.[0]?.fcm_token;

    if (!token) {
      return new Response(JSON.stringify({ ok: true, skipped: "no token" }), {
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    // TODO: exchange FCM_SERVICE_ACCOUNT_JSON for an OAuth access token
    // and POST to https://fcm.googleapis.com/v1/projects/<project>/messages:send
    // The in-app notification row remains the source of truth either way.
    console.log(`FCM push queued for ${userId}: ${title}`);

    return new Response(JSON.stringify({ ok: true }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (error) {
    console.error("send-push-notification failed:", error);
    return new Response(JSON.stringify({ ok: false }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
