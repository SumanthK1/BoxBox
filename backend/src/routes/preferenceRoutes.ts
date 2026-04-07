import { Router } from "express";

import type { UserPreferencesDto } from "../types/contracts";
import { PreferencesService } from "../services/preferencesService";
import { ApiError } from "../utils/apiError";

export function createPreferenceRoutes(preferencesService: PreferencesService): Router {
  const router = Router();

  router.get("/:deviceInstallId", async (request, response, next) => {
    try {
      const deviceInstallId = request.params.deviceInstallId?.trim();

      if (!deviceInstallId) {
        throw new ApiError("A deviceInstallId path parameter is required.", 400, "INVALID_PREFERENCES_REQUEST");
      }

      console.info(`[PreferenceRoutes] GET /api/preferences/${deviceInstallId}`);
      const payload = await preferencesService.getByDeviceInstallId(deviceInstallId);

      if (!payload) {
        throw new ApiError("Preferences not found.", 404, "PREFERENCES_NOT_FOUND");
      }

      response.json(payload);
    } catch (error) {
      console.error("[PreferenceRoutes] Failed to fetch preferences.", error);
      next(error);
    }
  });

  router.post("/", async (request, response, next) => {
    try {
      console.info("[PreferenceRoutes] POST /api/preferences");
      const payload = request.body as UserPreferencesDto;

      if (!payload?.deviceInstallId?.trim()) {
        throw new ApiError(
          "deviceInstallId is required to persist preferences.",
          400,
          "INVALID_PREFERENCES_REQUEST",
        );
      }

      response.status(201).json(await preferencesService.upsert(payload));
    } catch (error) {
      console.error("[PreferenceRoutes] Failed to upsert preferences.", error);
      next(error);
    }
  });

  return router;
}
