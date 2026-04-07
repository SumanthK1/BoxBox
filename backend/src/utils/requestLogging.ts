import { randomUUID } from "node:crypto";

import type { RequestHandler } from "express";

export const requestLoggingMiddleware: RequestHandler = (request, response, next) => {
  const startedAt = Date.now();
  const requestId = request.header("x-request-id") ?? randomUUID();

  response.locals.requestId = requestId;
  response.setHeader("x-request-id", requestId);

  console.info(`[Request] -> ${requestId} ${request.method} ${request.originalUrl}`);

  response.on("finish", () => {
    const durationMs = Date.now() - startedAt;
    console.info(
      `[Request] <- ${requestId} ${request.method} ${request.originalUrl} ${response.statusCode} ${durationMs}ms`,
    );
  });

  next();
};
