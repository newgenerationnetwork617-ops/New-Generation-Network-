import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const json = (body: Record<string, unknown>, status = 200) =>
  new Response(JSON.stringify(body), {
    status,
    headers: { ...cors, "Content-Type": "application/json" },
  });

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") return new Response("ok", { headers: cors });
  if (req.method !== "POST") return json({ error: "Method not allowed" }, 405);

  const jwt = (req.headers.get("Authorization") ?? "").replace(/^Bearer\s+/i, "");
  if (!jwt) return json({ error: "Authentication required" }, 401);

  const url = Deno.env.get("SUPABASE_URL");
  const serviceKey = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
  if (!url || !serviceKey) return json({ error: "Server configuration missing" }, 500);

  const admin = createClient(url, serviceKey, {
    auth: { persistSession: false, autoRefreshToken: false },
  });
  const { data: authData, error: authError } = await admin.auth.getUser(jwt);
  if (authError || !authData.user) return json({ error: "Invalid user session" }, 401);

  let input: {
    installation_id?: string;
    device_token?: string;
    platform?: string;
  };
  try {
    input = await req.json();
  } catch {
    return json({ error: "Invalid JSON body" }, 400);
  }

  const installationId = input.installation_id ?? "";
  const deviceToken = input.device_token ?? "";
  const platform = input.platform ?? "";

  if (!/^[0-9a-f-]{36}$/i.test(installationId)) {
    return json({ error: "A valid installation_id is required" }, 400);
  }
  if (deviceToken.length < 20 || deviceToken.length > 4096) {
    return json({ error: "Invalid device token" }, 400);
  }
  if (platform !== "android" && platform !== "ios") {
    return json({ error: "Unsupported platform" }, 400);
  }

  // Keep one current token per app installation. The table has a unique
  // device_token index, so the upsert safely handles token refreshes too.
  const { error: staleError } = await admin
    .from("ngn_push_tokens")
    .delete()
    .eq("installation_id", installationId)
    .neq("device_token", deviceToken);
  if (staleError) return json({ error: "Could not refresh device registration" }, 500);

  const { error: saveError } = await admin
    .from("ngn_push_tokens")
    .upsert(
      {
        installation_id: installationId,
        device_token: deviceToken,
        platform,
        updated_at: new Date().toISOString(),
      },
      { onConflict: "device_token" },
    );
  if (saveError) return json({ error: "Could not save device registration" }, 500);

  return json({ success: true });
});
