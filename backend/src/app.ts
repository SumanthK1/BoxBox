import cors from "cors";
import express from "express";

import { env } from "./config/env";
import { createApiRouter } from "./routes";
import { requestLoggingMiddleware } from "./utils/requestLogging";
import { ApiError, createApiErrorPayload } from "./utils/apiError";

export function createApp() {
  const app = express();

  app.use(cors(createCorsOptions()));
  app.use(express.json());
  app.use(requestLoggingMiddleware);

  app.get("/health", (_request, response) => {
    console.info("[Health] Health check requested.");
    response.json({
      ok: true,
      service: "boxbox-backend",
      environment: env.nodeEnv,
      timestamp: new Date().toISOString(),
      uptimeSeconds: Math.round(process.uptime()),
      requestId: response.locals.requestId as string | undefined,
      providers: {
        jolpica: "configured",
        openF1: "configured",
      },
    });
  });

  app.use("/api", createApiRouter());
  app.use("/api", (_request, _response, next) => {
    next(new ApiError("API route not found.", 404, "NOT_FOUND"));
  });

  app.use((error: unknown, _request: express.Request, response: express.Response, _next: express.NextFunction) => {
    const message = error instanceof Error ? error.message : "Unexpected server error.";
    const statusCode = error instanceof ApiError ? error.statusCode : 500;
    const code = error instanceof ApiError ? error.code : "INTERNAL_SERVER_ERROR";
    const requestId = response.locals.requestId as string | undefined;

    console.error(`[Error] ${requestId ?? "unknown"} ${statusCode} ${code}: ${message}`, error);

    response.status(statusCode).json(createApiErrorPayload(code, message, requestId));
  });

  return app;
}

function createCorsOptions(): cors.CorsOptions {
  const explicitlyAllowedOrigins = new Set(env.corsAllowedOrigins);
  const localDevelopmentOrigins = new Set([
    "http://localhost:3000",
    "http://127.0.0.1:3000",
    "http://localhost:4000",
    "http://127.0.0.1:4000",
    "http://localhost:5173",
    "http://127.0.0.1:5173",
  ]);
  const allowDevelopmentDefaults = env.nodeEnv !== "production";

  return {
    origin(origin, callback) {
      // Native iOS app requests and server-to-server probes typically have no Origin header.
      if (!origin) {
        callback(null, true);
        return;
      }

      if (explicitlyAllowedOrigins.has(origin)) {
        callback(null, true);
        return;
      }

      if (allowDevelopmentDefaults && localDevelopmentOrigins.has(origin)) {
        callback(null, true);
        return;
      }

      callback(new ApiError(`Origin "${origin}" is not allowed by CORS policy.`, 403, "CORS_ORIGIN_DENIED"));
    },
  };
}
