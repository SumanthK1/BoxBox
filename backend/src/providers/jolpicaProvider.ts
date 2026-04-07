import { env } from "../config/env";
import type {
  JolpicaRaceScheduleItem,
  JolpicaRaceWithQualifyingResults,
  JolpicaRaceWithResults,
  JolpicaStandingsEntry,
} from "../types/providers";
import { getJson } from "../utils/http";

export class JolpicaProvider {
  constructor(private readonly baseUrl: string = env.jolpicaBaseUrl) {}

  async getCurrentSeasonSchedule(): Promise<JolpicaRaceScheduleItem[]> {
    const url = `${this.baseUrl}/current.json`;
    console.info(`[JolpicaProvider] Fetching current season schedule from ${url}`);

    try {
      const payload = await getJson<unknown>(url);
      const races = extractRaceTable(payload);

      console.info(`[JolpicaProvider] Loaded ${races.length} race weekends from Jolpica.`);
      return races;
    } catch (error) {
      console.error("[JolpicaProvider] Failed to fetch current season schedule.", error);
      throw error;
    }
  }

  async getDriverStandings(): Promise<JolpicaStandingsEntry[]> {
    const url = `${this.baseUrl}/current/driverStandings.json`;

    try {
      const payload = await getJson<unknown>(url);
      return extractStandingsTable(payload);
    } catch (error) {
      console.error("[JolpicaProvider] Failed to fetch current driver standings.", error);
      return [];
    }
  }

  async getDriverRaceResults(driverId: string, limit = 5): Promise<JolpicaRaceWithResults[]> {
    const url = `${this.baseUrl}/current/drivers/${driverId}/results.json?limit=${limit}`;
    console.info(`[JolpicaProvider] Fetching driver race results from ${url}`);

    try {
      const payload = await getJson<unknown>(url);
      return extractRaceResultsTable(payload);
    } catch (error) {
      console.error(`[JolpicaProvider] Failed to fetch race results for driver "${driverId}".`, error);
      return [];
    }
  }

  async getDriverQualifyingResults(
    driverId: string,
    limit = 5,
  ): Promise<JolpicaRaceWithQualifyingResults[]> {
    const url = `${this.baseUrl}/current/drivers/${driverId}/qualifying.json?limit=${limit}`;
    console.info(`[JolpicaProvider] Fetching driver qualifying results from ${url}`);

    try {
      const payload = await getJson<unknown>(url);
      return extractQualifyingResultsTable(payload);
    } catch (error) {
      console.error(`[JolpicaProvider] Failed to fetch qualifying results for driver "${driverId}".`, error);
      return [];
    }
  }
}

function extractRaceTable(payload: unknown): JolpicaRaceScheduleItem[] {
  const maybeRaces = (payload as {
    MRData?: { RaceTable?: { Races?: JolpicaRaceScheduleItem[] } };
  }).MRData?.RaceTable?.Races;

  return Array.isArray(maybeRaces) ? maybeRaces : [];
}

function extractStandingsTable(payload: unknown): JolpicaStandingsEntry[] {
  const maybeStandings = (payload as {
    MRData?: {
      StandingsTable?: {
        StandingsLists?: Array<{
          DriverStandings?: JolpicaStandingsEntry[];
        }>;
      };
    };
  }).MRData?.StandingsTable?.StandingsLists?.[0]?.DriverStandings;

  return Array.isArray(maybeStandings) ? maybeStandings : [];
}

function extractRaceResultsTable(payload: unknown): JolpicaRaceWithResults[] {
  const maybeRaces = (payload as {
    MRData?: { RaceTable?: { Races?: JolpicaRaceWithResults[] } };
  }).MRData?.RaceTable?.Races;

  // The driver-scoped Jolpica endpoints still return full race weekends under RaceTable.Races,
  // but each weekend only contains the targeted driver's single Results entry. We keep the
  // weekend wrapper so mappers can normalize the Grand Prix label alongside the result data.
  return Array.isArray(maybeRaces) ? maybeRaces : [];
}

function extractQualifyingResultsTable(payload: unknown): JolpicaRaceWithQualifyingResults[] {
  const maybeRaces = (payload as {
    MRData?: { RaceTable?: { Races?: JolpicaRaceWithQualifyingResults[] } };
  }).MRData?.RaceTable?.Races;

  // Qualifying uses the same nested RaceTable.Races structure as race results, with one
  // QualifyingResults item per race when the request is already filtered by driver id.
  return Array.isArray(maybeRaces) ? maybeRaces : [];
}
