// Edge Function: dequeues rows from notifications_queue and sends them via APNs.
//
// Deploy: `supabase functions deploy send-push --no-verify-jwt`
// Schedule: create a cron trigger in the Supabase dashboard (every 5 minutes).
// The trigger must send `Authorization: Bearer <CRON_SECRET>` — this function
// runs with the service-role key and is gated by that shared secret.
//
// Required secrets (set with `supabase secrets set`):
//   CRON_SECRET            - shared secret required on every invocation
//   APNS_TEAM_ID           - Apple Developer team ID (10-char)
//   APNS_KEY_ID            - APNs auth key ID
//   APNS_PRIVATE_KEY_PEM   - .p8 key contents (PEM-formatted)
//   APNS_BUNDLE_ID         - e.g., Personal.ScholarshipApp
//   APNS_ENVIRONMENT       - "sandbox" | "production"

import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.0";
import { create as createJWT, getNumericDate } from "https://deno.land/x/djwt@v3.0.2/mod.ts";
import { requireCronSecret } from "../_shared/auth.ts";

interface QueueRow {
  id: string;
  user_id: string;
  kind: string;
  title: string;
  body: string;
  payload: Record<string, unknown>;
  attempts: number;
}

interface DeviceRow {
  apns_token: string;
  environment: string;
}

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
);

const APNS_TEAM_ID = Deno.env.get("APNS_TEAM_ID")!;
const APNS_KEY_ID = Deno.env.get("APNS_KEY_ID")!;
const APNS_BUNDLE_ID = Deno.env.get("APNS_BUNDLE_ID")!;
const APNS_ENV = Deno.env.get("APNS_ENVIRONMENT") ?? "sandbox";
const APNS_HOST = APNS_ENV === "production"
  ? "https://api.push.apple.com"
  : "https://api.sandbox.push.apple.com";

async function importP8Key(pem: string): Promise<CryptoKey> {
  const b64 = pem.replace(/-----.*-----/g, "").replace(/\s+/g, "");
  const buf = Uint8Array.from(atob(b64), (c) => c.charCodeAt(0));
  return await crypto.subtle.importKey(
    "pkcs8",
    buf,
    { name: "ECDSA", namedCurve: "P-256" },
    false,
    ["sign"],
  );
}

async function mintProviderToken(): Promise<string> {
  const pem = Deno.env.get("APNS_PRIVATE_KEY_PEM")!;
  const key = await importP8Key(pem);
  return await createJWT(
    { alg: "ES256", kid: APNS_KEY_ID, typ: "JWT" },
    { iss: APNS_TEAM_ID, iat: getNumericDate(0) },
    key,
  );
}

async function sendToDevice(
  token: string,
  jwt: string,
  message: { title: string; body: string; payload: Record<string, unknown> },
): Promise<{ ok: boolean; status: number; body: string }> {
  const url = `${APNS_HOST}/3/device/${token}`;
  const req = new Request(url, {
    method: "POST",
    headers: {
      "authorization": `bearer ${jwt}`,
      "apns-topic": APNS_BUNDLE_ID,
      "apns-push-type": "alert",
      "apns-priority": "10",
      "content-type": "application/json",
    },
    body: JSON.stringify({
      aps: {
        alert: { title: message.title, body: message.body },
        sound: "default",
      },
      data: message.payload,
    }),
  });
  const resp = await fetch(req);
  const bodyText = await resp.text();
  return { ok: resp.ok, status: resp.status, body: bodyText };
}

async function process(): Promise<{ processed: number; sent: number; failed: number }> {
  const { data: pending, error } = await supabase
    .from("notifications_queue")
    .select("*")
    .eq("state", "pending")
    .lte("scheduled_for", new Date().toISOString())
    .order("scheduled_for")
    .limit(50);

  if (error) throw error;
  const rows = (pending ?? []) as QueueRow[];
  if (rows.length === 0) {
    return { processed: 0, sent: 0, failed: 0 };
  }

  const jwt = await mintProviderToken();
  let sent = 0;
  let failed = 0;

  for (const row of rows) {
    await supabase
      .from("notifications_queue")
      .update({ state: "sending", attempts: row.attempts + 1 })
      .eq("id", row.id);

    const { data: devices } = await supabase
      .from("device_tokens")
      .select("apns_token, environment")
      .eq("user_id", row.user_id);

    const targets = ((devices ?? []) as DeviceRow[])
      .filter((d) => d.environment === APNS_ENV);

    if (targets.length === 0) {
      await supabase
        .from("notifications_queue")
        .update({ state: "failed", last_error: "no device tokens" })
        .eq("id", row.id);
      failed++;
      continue;
    }

    let anyOk = false;
    let lastError = "";
    for (const device of targets) {
      const result = await sendToDevice(device.apns_token, jwt, {
        title: row.title,
        body: row.body,
        payload: row.payload,
      });
      if (result.ok) {
        anyOk = true;
      } else {
        lastError = `status=${result.status} body=${result.body}`;
        // BadDeviceToken -> remove
        if (result.status === 410 || result.body.includes("BadDeviceToken")) {
          await supabase
            .from("device_tokens")
            .delete()
            .eq("apns_token", device.apns_token);
        }
      }
    }

    if (anyOk) {
      await supabase
        .from("notifications_queue")
        .update({ state: "sent", sent_at: new Date().toISOString() })
        .eq("id", row.id);
      sent++;
    } else {
      await supabase
        .from("notifications_queue")
        .update({ state: "failed", last_error: lastError })
        .eq("id", row.id);
      failed++;
    }
  }

  return { processed: rows.length, sent, failed };
}

Deno.serve(async (req) => {
  const unauthorized = requireCronSecret(req);
  if (unauthorized) return unauthorized;

  try {
    const result = await process();
    return new Response(JSON.stringify(result), {
      headers: { "content-type": "application/json" },
    });
  } catch (err) {
    console.error(err);
    return new Response(JSON.stringify({ error: String(err) }), {
      status: 500,
      headers: { "content-type": "application/json" },
    });
  }
});
