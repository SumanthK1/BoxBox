import { Router } from "express";

import { FormService } from "../services/formService";

export function createDriverRoutes(formService: FormService): Router {
  const router = Router();

  router.get("/", async (_request, response, next) => {
    try {
      console.info("[DriverRoutes] GET /api/drivers");
      response.json(await formService.listDrivers());
    } catch (error) {
      console.error("[DriverRoutes] Failed to serve driver list.", error);
      next(error);
    }
  });

  router.get("/:driverId/form", async (request, response, next) => {
    try {
      console.info(`[DriverRoutes] GET /api/drivers/${request.params.driverId}/form`);
      const payload = await formService.getDriverForm(request.params.driverId);
      response.json(payload);
    } catch (error) {
      console.error("[DriverRoutes] Failed to serve driver form.", error);
      next(error);
    }
  });

  return router;
}
