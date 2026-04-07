import { Router } from "express";

import { HomeService } from "../services/homeService";

export function createHomeRoutes(homeService: HomeService): Router {
  const router = Router();

  router.get("/current-weekend", async (_request, response, next) => {
    try {
      console.info("[HomeRoutes] GET /api/home/current-weekend");
      const payload = await homeService.getCurrentWeekend();
      response.json(payload);
    } catch (error) {
      console.error("[HomeRoutes] Failed to serve current weekend.", error);
      next(error);
    }
  });

  return router;
}
