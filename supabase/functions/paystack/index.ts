import { createClient } from "jsr:@supabase/supabase-js@2";

const corsHeaders: Record<string, string> = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
  "Content-Type": "application/json",
};

interface PaystackRequestBody {
  action?: "initialize" | "verify";
  email?: string;
  amountInNaira?: number;
  planCode?: string;
  callbackUrl?: string;
  reference?: string;
}

Deno.serve(async (req) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }

  const supabaseUrl = Deno.env.get("SUPABASE_URL") ?? "";
  const anonKey = Deno.env.get("SUPABASE_ANON_KEY") ?? "";
  const paystackSecretKey = Deno.env.get("PAYSTACK_SECRET_KEY");

  if (!paystackSecretKey) {
    return new Response(
      JSON.stringify({ success: false, message: "PAYSTACK_SECRET_KEY is not configured on the server." }),
      { status: 500, headers: corsHeaders },
    );
  }

  try {
    const authHeader = req.headers.get("Authorization") ?? "";
    const supabase = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authHeader } },
    });
    const { data: { user } } = await supabase.auth.getUser();
    if (!user) {
      return new Response(JSON.stringify({ success: false, message: "Unauthorized" }), {
        status: 401,
        headers: corsHeaders,
      });
    }

    const body = (await req.json()) as PaystackRequestBody;

    if (body.action === "verify") {
      if (!body.reference) {
        return new Response(JSON.stringify({ success: false, message: "Missing transaction reference." }), {
          status: 400,
          headers: corsHeaders,
        });
      }
      const resp = await fetch(`https://api.paystack.co/transaction/verify/${body.reference}`, {
        headers: { Authorization: `Bearer ${paystackSecretKey}` },
      });
      const data = await resp.json();
      const ok = resp.status === 200 && data?.data?.status === "success";
      return new Response(JSON.stringify({ success: ok, data }), { headers: corsHeaders });
    }

    if (body.action === "initialize") {
      if (!body.email || !body.amountInNaira) {
        return new Response(JSON.stringify({ success: false, message: "Missing email or amount." }), {
          status: 400,
          headers: corsHeaders,
        });
      }
      const amountKobo = Math.round(body.amountInNaira * 100);
      const payload: Record<string, unknown> = {
        email: body.email,
        amount: amountKobo,
        callback_url: body.callbackUrl ?? "",
      };
      if (body.planCode) {
        payload.plan = body.planCode;
      }

      const resp = await fetch("https://api.paystack.co/transaction/initialize", {
        method: "POST",
        headers: {
          Authorization: `Bearer ${paystackSecretKey}`,
          "Content-Type": "application/json",
        },
        body: JSON.stringify(payload),
      });
      const data = await resp.json();
      if (resp.status === 200 && data?.status === true) {
        return new Response(
          JSON.stringify({
            success: true,
            authorizationUrl: data.data.authorization_url,
            accessCode: data.data.access_code,
            reference: data.data.reference,
          }),
          { headers: corsHeaders },
        );
      }
      return new Response(
        JSON.stringify({ success: false, message: data?.message ?? "Failed to initialize Paystack checkout." }),
        { headers: corsHeaders },
      );
    }

    return new Response(JSON.stringify({ success: false, message: "Unknown action." }), {
      status: 400,
      headers: corsHeaders,
    });
  } catch (e) {
    const message = e instanceof Error ? e.message : String(e);
    return new Response(JSON.stringify({ success: false, message: `Server error: ${message}` }), {
      status: 500,
      headers: corsHeaders,
    });
  }
});