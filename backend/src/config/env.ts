import "dotenv/config";

export const env = {
  nodeEnv: process.env.NODE_ENV ?? "development",
  port: Number.parseInt(process.env.PORT ?? "4000", 10),
  jolpicaBaseUrl: process.env.JOLPICA_BASE_URL ?? "https://api.jolpi.ca/ergast/f1",
  openF1BaseUrl: process.env.OPENF1_BASE_URL ?? "https://api.openf1.org/v1",
  liveSessionOverride: process.env.BOXBOX_LIVE_SESSION_ID ?? "",
  supabaseUrl: process.env.SUPABASE_URL ?? "",
  supabaseServiceRoleKey: process.env.SUPABASE_SERVICE_ROLE_KEY ?? "",
  corsAllowedOrigins: parseAllowedOrigins(process.env.CORS_ALLOWED_ORIGINS),
};

export const hasSupabaseConfig =
  env.supabaseUrl.length > 0 && env.supabaseServiceRoleKey.length > 0;

function parseAllowedOrigins(rawValue?: string): string[] {
  if (!rawValue) {
    return [];
  }

  return rawValue
    .split(",")
    .map((value) => value.trim())
    .filter((value) => value.length > 0);
}
