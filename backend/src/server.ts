import { createApp } from "./app";
import { env, hasSupabaseConfig } from "./config/env";

const app = createApp();

app.listen(env.port, () => {
  console.info(`[Startup] BoxBox backend listening on port ${env.port}`);
  console.info(
    `[Startup] Environment=${env.nodeEnv} Jolpica=${env.jolpicaBaseUrl} OpenF1=${env.openF1BaseUrl} SupabaseConfigured=${hasSupabaseConfig} LiveOverride=${env.liveSessionOverride || "auto"} CORS=${
      env.corsAllowedOrigins.length > 0 ? env.corsAllowedOrigins.join(",") : env.nodeEnv === "production" ? "no browser origins configured" : "development defaults"
    }`,
  );
});
