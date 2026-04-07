import { createClient, type SupabaseClient } from "@supabase/supabase-js";

import { env, hasSupabaseConfig } from "../config/env";

let client: SupabaseClient | null = null;

export function getSupabaseAdminClient(): SupabaseClient | null {
  if (!hasSupabaseConfig) {
    // Local development can run fully without Supabase. The services that write preferences
    // or cached data fall back to in-memory behavior until persistence is wired up for deploys.
    return null;
  }

  if (!client) {
    client = createClient(env.supabaseUrl, env.supabaseServiceRoleKey, {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
      },
    });
  }

  return client;
}
