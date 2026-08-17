// =====================================================================
// SCALEWEALTH — LEAD SOURCING (Google Places + public web page scraping)
//
// Deploy:    supabase functions deploy lead-scraper
// Secrets:   supabase secrets set GOOGLE_PLACES_API_KEY=...
//            (SUPABASE_URL / SUPABASE_SERVICE_ROLE_KEY auto-injected)
//
// Actions (POST, authenticated user):
//   { action: "google", query, location, max }     -> Google Places search
//   { action: "urls", urls: string[], max? }       -> fetch pages, extract
//
// All found contacts go to the `prospects` review queue (never straight
// into the leads pipeline). Approve in the app (Marketing -> Lead Sourcing).
//
// Guardrails: only public business information is captured; content is
// deduped server-side; results are rate-limited; the Google mode uses the
// official licensed Places API (no scraping).
// =====================================================================

import { createClient } from "jsr:@supabase/supabase-js@2";

const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

function json(body: unknown, status = 200): Response {
  return new Response(JSON.stringify(body), { status, headers: corsHeaders });
}

const PHONE_RE =
  /(?:\+?234|0)[789][01]\d{8}|\+?\d[\d\s\-()]{7,15}\d/g;
const EMAIL_RE = /[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}/g;

function normalizePhone(raw: string): string {
  return raw.replace(/[^\d+]/g, "");
}

function cleanText(s: string): string {
  return s.replace(/\s+/g, " ").trim();
}

async function fetchHtml(url: string): Promise<{ title: string; text: string; phones: string[]; emails: string[] }> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), 12000);
  try {
    const resp = await fetch(url, {
      headers: {
        "User-Agent":
          "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/124.0 Safari/537.36",
        Accept: "text/html,application/xhtml+xml",
      },
      redirect: "follow",
      signal: controller.signal,
    });
    if (!resp.ok) return { title: "", text: "", phones: [], emails: [] };
    const html = (await resp.text()).slice(0, 2_000_000);
    const title =
      html.match(/<title[^>]*>([^<]+)<\/title>/i)?.[1] ??
      html.match(/property="og:title"\s+content="([^"]+)"/i)?.[1] ??
      "";
    const bodyText = html
      .replace(/<script[\s\S]*?<\/script>/gi, " ")
      .replace(/<style[\s\S]*?<\/style>/gi, " ")
      .replace(/<[^>]+>/g, " ")
      .replace(/&nbsp;/g, " ")
      .replace(/&amp;/g, "&");
    const phones = [
      ...new Set((bodyText.match(PHONE_RE) ?? []).map(normalizePhone)),
    ];
    const emails = [...new Set(bodyText.match(EMAIL_RE) ?? [])];
    return { title: cleanText(title), text: cleanText(bodyText).slice(0, 4000), phones, emails };
  } catch {
    return { title: "", text: "", phones: [], emails: [] };
  } finally {
    clearTimeout(timer);
  }
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return json({ success: false, message: "POST only." }, 405);
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const serviceRoleKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";
  if (!supabaseUrl || !serviceRoleKey) {
    return json({ success: false, message: "Function secrets not configured (SUPABASE_SERVICE_ROLE_KEY)." }, 500);
  }
  const supabase = createClient(supabaseUrl, serviceRoleKey);

  // ── Authenticate the caller and resolve their company ──
  const authHeader = req.headers.get("Authorization") ?? "";
  const userSupabase = createClient(supabaseUrl, serviceRoleKey, {
    global: { headers: { Authorization: authHeader } },
  });
  const { data: { user }, error: userError } = await userSupabase.auth.getUser();
  if (userError || !user) {
    return json({ success: false, message: "Unauthorized" }, 401);
  }
  const { data: profile } = await userSupabase
    .from("profiles")
    .select("company_id, role")
    .eq("id", user.id)
    .maybeSingle();
  const companyId = profile?.company_id ?? null;
  const isPlatform = profile?.role === "platform_admin";
  if (!companyId && !isPlatform) {
    return json({ success: false, message: "No company attached to account." }, 400);
  }

  const MAX_RESULTS = 20;
  const body = await req.json().catch(() => null) as Record<string, unknown> | null;
  const action = String(body?.action ?? "");

  // ══ ACTION: google — official Places API search ══
  if (action === "google") {
    const googleKey = Deno.env.get("GOOGLE_PLACES_API_KEY") ?? "";
    if (!googleKey) {
      return json({ success: false, message: "GOOGLE_PLACES_API_KEY not configured on the server." }, 500);
    }
    const query = String(body?.query ?? "").trim();
    const location = String(body?.location ?? "").trim();
    const max = Math.min(Number(body?.max ?? 10) || 10, MAX_RESULTS);
    if (!query) {
      return json({ success: false, message: "Missing query." }, 400);
    }
    const searchText = location ? `${query} in ${location}` : query;

    const searchResp = await fetch(
      `https://maps.googleapis.com/maps/api/place/textsearch/json?query=${encodeURIComponent(searchText)}&key=${googleKey}`,
    );
    if (!searchResp.ok) {
      return json({ success: false, message: "Google Places search failed." }, 502);
    }
    const search = await searchResp.json();
    if (search.status !== "OK" || !Array.isArray(search.results)) {
      return json({
        success: false,
        message: `Google error: ${String(search.status ?? "UNKNOWN")} — ${search.error_message ?? ""}`,
      });
    }

    const created: number[] = [];
    let approvedTokenReached = false;
    for (const place of search.results.slice(0, max)) {
      const detailResp = await fetch(
        `https://maps.googleapis.com/maps/api/place/details/json?place_id=${encodeURIComponent(
          place.place_id,
        )}&fields=name,formatted_phone_number,international_phone_number,website,formatted_address,url&key=${googleKey}`,
      );
      if (!detailResp.ok) continue;
      const detail = await detailResp.json();
      const d = detail.result ?? {};
      const phone = normalizePhone(String(d.formatted_phone_number ?? d.international_phone_number ?? ""));

      const { data: prospectId, error: insertError } = await supabase.rpc("create_prospect", {
        p_company_id: companyId,
        p_name: cleanText(String(d.name ?? place.name ?? "Unknown")),
        p_phone: phone || null,
        p_email: null,
        p_website: String(d.website ?? ""),
        p_address: cleanText(String(d.formatted_address ?? place.formatted_address ?? "")),
        p_source: "google_places",
        p_source_url: String(d.url ?? ""),
        p_raw: { google_place_id: place.place_id, rating: place.rating ?? null, types: place.types ?? [] },
      });
      if (!insertError && prospectId) {
        created.push(1);
      }
    }
    if (search.next_page_token && created.length >= max) {
      approvedTokenReached = true;
    }
    return json({
      success: true,
      created: created.length,
      moreAvailable: approvedTokenReached,
      message: `Found and queued ${created.length} prospect(s) for review (source: Google Places).`,
    });
  }

  // ══ ACTION: urls — public page extraction (self-provided URLs) ══
  if (action === "urls") {
    const urls = (body?.urls as unknown[] ?? []).map(String).slice(0, 10);
    if (urls.length === 0) {
      return json({ success: false, message: "No URLs provided." }, 400);
    }
    const created: number[] = [];
    let failed = 0;
    for (const rawUrl of urls) {
      const url = rawUrl.trim();
      if (!/^https?:\/\//i.test(url)) {
        failed++;
        continue;
      }
      const page = await fetchHtml(url);
      const primaryPhone = page.phones[0] ?? null;
      const primaryEmail = page.emails[0] ?? null;
      if (!primaryPhone && !primaryEmail) {
        failed++;
        continue;
      }
      const { data: prospectId, error: insertError } = await supabase.rpc("create_prospect", {
        p_company_id: companyId,
        p_name: page.title ? cleanText(page.title.replace(/[|–-].*$/, "")) : "Page on " + url,
        p_phone: primaryPhone,
        p_email: primaryEmail,
        p_website: url,
        p_address: null,
        p_source: "web_scrape",
        p_source_url: url,
        p_raw: { title: page.title, phones: page.phones, emails: page.emails, snippet: page.text.slice(0, 600) },
      });
      if (!insertError && prospectId) {
        created.push(1);
      } else {
        failed++;
      }
    }
    return json({
      success: true,
      created: created.length,
      failed,
      message:
        `Queued ${created.length} prospect(s) for review, ${failed} page(s) yielded no contact info.`,
    });
  }

  return json({ success: false, message: "Unknown action." }, 400);
});