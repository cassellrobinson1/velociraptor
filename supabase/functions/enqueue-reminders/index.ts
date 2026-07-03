// Edge Function: nightly cron that enqueues deadline reminders + new-match digests.
// Schedule via Supabase dashboard cron trigger (e.g., daily at 08:00 UTC).
//
// Runs with the service-role key, so it is gated by CRON_SECRET (see
// _shared/auth.ts). Deploy with `--no-verify-jwt` and have the cron trigger
// send `Authorization: Bearer <CRON_SECRET>`.

import { createClient } from "https://esm.sh/@supabase/supabase-js@2.45.0";
import { requireCronSecret } from "../_shared/auth.ts";

const supabase = createClient(
  Deno.env.get("SUPABASE_URL")!,
  Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!,
);

Deno.serve(async (req) => {
  const unauthorized = requireCronSecret(req);
  if (unauthorized) return unauthorized;

  try {
    const { data: reminders, error: remErr } = await supabase
      .rpc("enqueue_deadline_reminders");
    if (remErr) throw remErr;

    // For weekly digests, walk the profiles table (small at MVP scale).
    const { data: userIds, error: userErr } = await supabase
      .from("profiles")
      .select("id")
      .not("onboarded_at", "is", null);
    if (userErr) throw userErr;

    let digests = 0;
    for (const row of (userIds ?? []) as Array<{ id: string }>) {
      const { data: n } = await supabase.rpc("enqueue_new_match_digest", { p_user_id: row.id });
      if ((n as number | null) && (n as number) > 0) digests++;
    }

    return new Response(JSON.stringify({
      deadline_reminders_enqueued: reminders,
      digests_enqueued: digests,
    }), { headers: { "content-type": "application/json" } });
  } catch (err) {
    return new Response(JSON.stringify({ error: String(err) }), {
      status: 500,
      headers: { "content-type": "application/json" },
    });
  }
});
