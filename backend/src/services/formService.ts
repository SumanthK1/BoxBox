import type { DriverFormResponse, DriverOptionDto } from "../types/contracts";
import { mapDriverForm, mapDriverOptions, sampleDriverForm } from "../mappers/formMapper";
import { JolpicaProvider } from "../providers/jolpicaProvider";

export class FormService {
  constructor(private readonly jolpicaProvider: JolpicaProvider) {}

  async listDrivers(): Promise<DriverOptionDto[]> {
    try {
      console.info("[FormService] Resolving driver picker options from Jolpica standings.");
      const standings = await this.jolpicaProvider.getDriverStandings();
      const drivers = mapDriverOptions(standings);

      console.info(`[FormService] Returning ${drivers.length} real-backed driver picker options.`);
      return drivers;
    } catch (error) {
      console.warn("[FormService] Driver list request failed. Returning an empty list for client fallback.", error);
      return [];
    }
  }

  async getDriverForm(driverId: string): Promise<DriverFormResponse> {
    const jolpicaDriverId = normalizeDriverId(driverId);

    try {
      console.info(`[FormService] Resolving driver form for "${driverId}" using Jolpica id "${jolpicaDriverId}".`);

      const [standings, raceResults, qualifyingResults] = await Promise.all([
        this.jolpicaProvider.getDriverStandings(),
        this.jolpicaProvider.getDriverRaceResults(jolpicaDriverId, 100),
        this.jolpicaProvider.getDriverQualifyingResults(jolpicaDriverId, 100),
      ]);

      return mapDriverForm(jolpicaDriverId, standings, raceResults, qualifyingResults);
    } catch (error) {
      console.warn(`[FormService] Falling back to sample driver form for "${driverId}".`, error);
      return sampleDriverForm(driverId);
    }
  }
}

function normalizeDriverId(driverId: string): string {
  const normalized = driverId.trim().toLowerCase();

  const aliases: Record<string, string> = {
    lando_norris: "norris",
    max_verstappen: "max_verstappen",
    lewis_hamilton: "hamilton",
    george_russell: "russell",
    oscar_piastri: "piastri",
    charles_leclerc: "leclerc",
  };

  return aliases[normalized] ?? normalized;
}
