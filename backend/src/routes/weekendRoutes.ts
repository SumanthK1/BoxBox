import { Router } from "express";

import { CircuitService } from "../services/circuitService";

export function createWeekendRoutes(circuitService: CircuitService): Router {
  const router = Router();

  router.get("/:weekendId/circuit", async (request, response, next) => {
    try {
      console.info(`[WeekendRoutes] GET /api/weekends/${request.params.weekendId}/circuit`);
      const payload = await circuitService.getCircuitGuide(request.params.weekendId);
      response.json(payload);
    } catch (error) {
      console.error("[WeekendRoutes] Failed to serve circuit guide.", error);
      next(error);
    }
  });

  return router;
}
