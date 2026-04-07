import { Router } from "express";

import { createDriverRoutes } from "./driverRoutes";
import { createHomeRoutes } from "./homeRoutes";
import { createLiveRoutes } from "./liveRoutes";
import { createPreferenceRoutes } from "./preferenceRoutes";
import { createWeekendRoutes } from "./weekendRoutes";
import { JolpicaProvider } from "../providers/jolpicaProvider";
import { OpenF1Provider } from "../providers/openF1Provider";
import { CircuitService } from "../services/circuitService";
import { FormService } from "../services/formService";
import { HomeService } from "../services/homeService";
import { LiveService } from "../services/liveService";
import { LiveSessionResolver } from "../services/liveSessionResolver";
import { PreferencesService } from "../services/preferencesService";

export function createApiRouter(): Router {
  const jolpicaProvider = new JolpicaProvider();
  const openF1Provider = new OpenF1Provider();

  const homeService = new HomeService(jolpicaProvider);
  const circuitService = new CircuitService(jolpicaProvider);
  const formService = new FormService(jolpicaProvider);
  const liveSessionResolver = new LiveSessionResolver(openF1Provider, jolpicaProvider);
  const liveService = new LiveService(openF1Provider, liveSessionResolver);
  const preferencesService = new PreferencesService();

  const router = Router();

  router.use("/home", createHomeRoutes(homeService));
  router.use("/weekends", createWeekendRoutes(circuitService));
  router.use("/drivers", createDriverRoutes(formService));
  router.use("/live", createLiveRoutes(liveService));
  router.use("/preferences", createPreferenceRoutes(preferencesService));

  return router;
}
