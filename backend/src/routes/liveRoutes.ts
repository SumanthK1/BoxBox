import { Router } from "express";

import { LiveService } from "../services/liveService";

export function createLiveRoutes(liveService: LiveService): Router {
  const router = Router();

  router.get("/:sessionId/feed", async (request, response, next) => {
    try {
      console.info(`[LiveRoutes] GET /api/live/${request.params.sessionId}/feed`);
      response.json(await liveService.getFeed(request.params.sessionId));
    } catch (error) {
      console.error("[LiveRoutes] Failed to serve live feed.", error);
      next(error);
    }
  });

  router.get("/:sessionId/tires", async (request, response, next) => {
    try {
      console.info(`[LiveRoutes] GET /api/live/${request.params.sessionId}/tires`);
      response.json(await liveService.getTires(request.params.sessionId));
    } catch (error) {
      console.error("[LiveRoutes] Failed to serve tire strategy.", error);
      next(error);
    }
  });

  router.get("/:sessionId/pit-stops", async (request, response, next) => {
    try {
      console.info(`[LiveRoutes] GET /api/live/${request.params.sessionId}/pit-stops`);
      response.json(await liveService.getPitStops(request.params.sessionId));
    } catch (error) {
      console.error("[LiveRoutes] Failed to serve pit stops.", error);
      next(error);
    }
  });

  router.get("/:sessionId/radio", async (request, response, next) => {
    try {
      console.info(`[LiveRoutes] GET /api/live/${request.params.sessionId}/radio`);
      response.json(await liveService.getRadio(request.params.sessionId));
    } catch (error) {
      console.error("[LiveRoutes] Failed to serve team radio.", error);
      next(error);
    }
  });

  return router;
}
