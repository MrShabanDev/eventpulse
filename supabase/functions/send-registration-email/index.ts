// EventPulse — send-registration-email Edge Function
// ----------------------------------------------------------------------------
// Sends the registration confirmation email (FR-TKT-04). The email does
// NOT contain the QR ticket (ticket is shown in-app only).
//
// Deploy:
//   supabase functions deploy send-registration-email
//
// Required secrets (Dashboard → Edge Functions → Secrets):
//   EMAIL_API_KEY   — transactional email provider key (OD-04)
//   EMAIL_FROM      — verified sender address
//
// The function is invoked by the `register_for_event` flow via a database
// webhook or by the app after successful registration. Email failure never
// rolls back a completed registration (NFR-REL-04).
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
    const { email, eventTitle, eventDate } = await req.json();
    if (!email || !eventTitle) {
      return new Response(JSON.stringify({ error: "Missing fields" }), {
        status: 400,
        headers: { ...corsHeaders, "Content-Type": "application/json" },
      });
    }

    const apiKey = Deno.env.get("EMAIL_API_KEY");
    const from = Deno.env.get("EMAIL_FROM") ?? "EventPulse <noreply@eventpulse.app>";

    // TODO(OD-04): wire the selected transactional email provider here
    // (e.g. Resend, SendGrid, Postmark). The fetch below is a placeholder
    // showing the expected request shape.
    if (apiKey) {
      await fetch("https://api.resend.com/emails", {
        method: "POST",
        headers: {
          "Authorization": `Bearer ${apiKey}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify({
          from,
          to: email,
          subject: `Registration confirmed: ${eventTitle}`,
          text: `You are registered for "${eventTitle}" on ${eventDate ?? "your event date"}. Open the EventPulse app to view your QR ticket.`,
        }),
      });
    }

    return new Response(JSON.stringify({ ok: true }), {
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (error) {
    // Log server-side; never expose internals to the client (Section 10).
    console.error("send-registration-email failed:", error);
    return new Response(JSON.stringify({ ok: false }), {
      status: 500,
      headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
