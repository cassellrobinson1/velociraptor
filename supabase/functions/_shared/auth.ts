// Shared request authentication for privileged Edge Functions.
//
// These functions run with the service-role key and must NOT be publicly
// invokable. Because we deploy them with `--no-verify-jwt` (so the Supabase
// scheduler can call them without a user JWT), we gate them with a shared
// secret instead.
//
// Set the secret once:
//   supabase secrets set CRON_SECRET="$(openssl rand -hex 32)"
// Then configure the cron trigger / caller to send:
//   Authorization: Bearer <CRON_SECRET>
//
// A constant-time comparison avoids leaking the secret via timing.

function timingSafeEqual(a: string, b: string): boolean {
  const enc = new TextEncoder();
  const aBytes = enc.encode(a);
  const bBytes = enc.encode(b);
  // Compare against a fixed length to avoid early-exit length leaks.
  const len = Math.max(aBytes.length, bBytes.length);
  let mismatch = aBytes.length ^ bBytes.length;
  for (let i = 0; i < len; i++) {
    mismatch |= (aBytes[i] ?? 0) ^ (bBytes[i] ?? 0);
  }
  return mismatch === 0;
}

/**
 * Returns a 401 Response if the request is not authorized, otherwise null.
 * Requires the CRON_SECRET env var to be set; if it is missing we fail closed.
 */
export function requireCronSecret(req: Request): Response | null {
  const expected = Deno.env.get("CRON_SECRET");
  if (!expected || expected.length < 16) {
    // Fail closed: refuse to run if the secret isn't configured properly.
    return new Response(
      JSON.stringify({ error: "server misconfigured: CRON_SECRET not set" }),
      { status: 503, headers: { "content-type": "application/json" } },
    );
  }

  const header = req.headers.get("authorization") ?? "";
  const prefix = "Bearer ";
  const provided = header.startsWith(prefix) ? header.slice(prefix.length) : "";

  if (!provided || !timingSafeEqual(provided, expected)) {
    return new Response(
      JSON.stringify({ error: "unauthorized" }),
      { status: 401, headers: { "content-type": "application/json" } },
    );
  }

  return null;
}
