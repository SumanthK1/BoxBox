import type { HomeCurrentWeekendResponse } from "../types/contracts";
import { mapCurrentWeekend, sampleWeekend } from "../mappers/weekendMapper";
import { JolpicaProvider } from "../providers/jolpicaProvider";

export class HomeService {
  constructor(private readonly jolpicaProvider: JolpicaProvider) {}

  async getCurrentWeekend(): Promise<HomeCurrentWeekendResponse> {
    try {
      console.info("[HomeService] Resolving current or next race weekend from Jolpica schedule.");
      const races = await this.jolpicaProvider.getCurrentSeasonSchedule();
      const payload = mapCurrentWeekend(races, new Date());

      console.info(
        `[HomeService] Selected ${payload.grandPrix.name} with ${payload.sessions.length} normalized sessions.`,
      );

      return payload;
    } catch (error) {
      console.warn("[HomeService] Falling back to sample home weekend payload.", error);
      return sampleWeekend();
    }
  }
}
