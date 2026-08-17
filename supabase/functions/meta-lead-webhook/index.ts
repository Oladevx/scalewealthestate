// =====================================================================
// SCALEWEALTH — META (FACEBOOK/INSTAGRAM) LEAD ADS WEBHOOK
//
// Deploy:  supabase functions deploy meta-lead-webhook
// Secrets: supabase secrets set META_VERIFY_TOKEN=...
//          (SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY are auto-injected,
//           but if your CLI doesn't inject SERVICE_ROLE_KEY, set it too)
//
// Setup in Meta (developers.facebook.com):
//   1. Create/reuse a Meta app, connect your business Page.
//   2. App → Webhooks → "Leadgen" product → Subscribe.
//   3. Callback URL: https://<project-ref>.supabase.co/functions/v1/meta-lead-webhook
//      Verify token: the per-company token shown in the app's Meta Lead Ads
//      settings screen (or META_VERIFY_TOKEN env if set).
//   4. In the app's settings, set Page ID, App secret and a Page access
//      token (Page → Access token, scope: leads_retrieval, pages_manage_ads).
// =====================================================================

import { createClient } from "jsr:@supabase/supabase-js@2";

const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type, x-hub-signature-256",
  "Access-Control-Allow-Methods": "GET, POST, OPTIONS",
  "Content-Type": "application/json",
};

const GRAPH_BASE = "https://graph.facebook.com/v21.0";

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), { status, headers: corsHeaders });
}

async function sha256Hex(secret: string, data: string): Promise<string> {
  const key = await crypto.subtle.importKey(
    "raw",
    new TextEncoder().encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["sign"],
  );
  const sig = await crypto.subtle.sign("HMAC", key, new TextEncoder().encode(data));
  return Array.from(new Uint8Array(sig))
    .map((b) => b.toString(16).padStart(2, "0"))
    .join("");
}

function constantTimeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

// Map common Meta Instant Form field labels to lead fields.
function mapField(label: string, values: string[]): { key: "name" | "phone" | "email"; value: string } | null {
  const l = label.toLowerCase();
  const value = values[0] ?? "";
  if (l.includes("email")) return { key: "email", value };
  if (l.includes("phone") || l.includes("whatsapp") || l.includes("mobile") || l.includes("number")) {
    return { key: "phone", value };
  }
  if (l.includes("name") || l.includes("full") || l === "first_name" || l === "last_name") {
    return { key: "name", value };
  }
  return null;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  const globalVerifyToken = Deno.env.get("META_VERIFY_TOKEN") ?? "";

  if (!supabaseUrl || !serviceRoleKey) {
    return json({ success: false, message: "Function secrets not configured (SUPABASE_SERVICE_ROLE_KEY)." }, 500);
  }

  const supabase = createClient(supabaseUrl, serviceRoleKey);

  // ── 1. GET: Meta's webhook subscription verification ──
  if (req.method === "GET") {
    const url = new URL(req.url);
    const mode = url.searchParams.get("hub.mode");
    const token = url.searchParams.get("hub.verify_token");
    const challenge = url.searchParams.get("hub.challenge");

    if (mode === "subscribe" && token) {
      // Accept the global env token OR any company's verify token.
      const { data: companies } = await supabase
        .from("companies")
        .select("meta_webhook_verify_token")
        .not("meta_webhook_verify_token", "is", null);
      const known = companies?.some((c) => c.meta_webhook_verify_token === token) ?? false;
      if (globalVerifyToken !== "" && globalVerifyToken === token) {
        return new Response(challenge ?? "ok", { status: 200, headers: corsHeaders });
      }
      if (known) {
        return new Response(challenge ?? "ok", { status: 200, headers: corsHeaders });
      }
      return json({ success: false, message: "Invalid verify token." }, 403);
    }
    return json({ success: false, message: "Expected hub.mode=subscribe." }, 400);
  }

  // ── 2. POST: lead events ──
  const rawBody = await req.text();
  let payload: unknown;
  try {
    payload = JSON.parse(rawBody);
  } catch {
    return json({ success: false, message: "Invalid JSON body." }, 400);
  }

  const entry = (payload as { entry?: Array<{ changes?: Array<{ value?: Record<string, unknown> }> }> })
    ?.entry?.[0];
  const change = entry?.changes?.[0];
  const value = change?.value;

  if (!value) {
    // Not a leadgen change (e.g. comment/share) — acknowledge to stop retries.
    return json({ success: true, received: false });
  }

  const pageId = String(value.page_id ?? "");
  const leadgenId = String(value.leadgen_id ?? "");
  const formId = String(value.form_id ?? "");

  // Resolve the company owning this Facebook Page.
  const { data: company, error: companyError } = await supabase
    .from("companies")
    .select("id, meta_lead_enabled, meta_app_secret, meta_page_access_token")
    .eq("meta_page_id", pageId)
    .maybeSingle();

  if (companyError) {
    console.error("company lookup failed:", companyError.message);
    return json({ success: true, received: true, message: "internal" }, 500);
  }
  if (!company || !company.meta_lead_enabled) {
    // Unknown or disabled page — acknowledge to stop Meta retries.
    return json({ success: true, received: true, skipped: "unknown_page" });
  }

  // ── Verify the signature (X-Hub-Signature-256 = sha256=<hex hmac>) ──
  const signatureHeader = req.headers.get("x-hub-signature-256") ?? "";
  const secret = String(company.meta_app_secret ?? "");
  if (secret !== "") {
    const expected = await sha256Hex(secret, rawBody);
    const supplied = signatureHeader.replace(/^sha256=/, "");
    if (!constantTimeEqual(expected, supplied)) {
      console.warn("webhook signature mismatch for page", pageId);
      return json({ success: true, received: true, skipped: "bad_signature" });
    }
  } else {
    console.warn("company has no meta_app_secret set; skipping signature check for page", pageId);
  }

  // ── Fetch the actual lead data from Meta (must be within 24h) ──
  const accessToken = String(company.meta_page_access_token ?? "");
  const leadResp = await fetch(`${GRAPH_BASE}/${leadgenId}?access_token=${encodeURIComponent(accessToken)}`);
  if (!leadResp.ok) {
    const errText = await leadResp.text();
    console.error("graph api error:", leadResp.status, errText);
    return json({ success: true, received: true, skipped: "graph_error", detail: errText.slice(0, 300) });
  }
  const lead = (await leadResp.json()) as {
    field_data?: Array<{ name?: string; values?: string[] }>;
    created_time?: string;
  };

  let name = "";
  let phone = "";
  let email = "";
  for (const field of lead.field_data ?? []) {
    const mapped = mapField(field.name ?? "", field.values ?? []);
    if (!mapped || !mapped.value) continue;
    if (mapped.key === "name") {
      name = name ? `${name} ${mapped.value}` : mapped.value;
    } else {
      if (mapped.key === "phone") phone = mapped.value;
      if (mapped.key === "email") email = mapped.value;
    }
  }
  name = name.trim();

  if (!name || (!phone && !email)) {
    return json({ success: true, received: true, skipped: "insufficient_fields" });
  }

  // ── Insert (dedup happens server-side in create_meta_lead) ──
  const { data: leadId, error: insertError } = await supabase.rpc("create_meta_lead", {
    p_company_id: company.id,
    p_buyer_name: name,
    p_buyer_phone: phone || "no-phone-" + leadgenId,
    p_buyer_email: email || null,
    p_property_id: null,
    p_notes: `FB Lead form ${formId} | ${lead.created_time ?? ""}`.trim(),
    p_meta_leadgen_id: leadgenId,
  });

  if (insertError) {
    console.error("lead insert failed:", insertError.message);
    return json({ success: true, received: true, skipped: "insert_error" }, 500);
  }

  console.log(`meta lead created: ${leadId} (page ${pageId})`);
  return json({ success: true, received: true, leadId });
});
