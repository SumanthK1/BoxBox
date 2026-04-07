import { env } from "../config/env";
import type {
  OpenF1DriverEntry,
  OpenF1LapEntry,
  OpenF1PitStopEntry,
  OpenF1PositionEntry,
  OpenF1RaceControlMessage,
  OpenF1RadioEntry,
  OpenF1SessionEntry,
  OpenF1StintEntry,
} from "../types/providers";
import { HttpRequestError, getJson } from "../utils/http";

export interface OpenF1FetchResult<T> {
  data: T;
  status: "ok" | "rate_limited" | "error";
  statusCode?: number;
}

export class OpenF1Provider {
  constructor(private readonly baseUrl: string = env.openF1BaseUrl) {}

  async getRaceControl(sessionKey: string): Promise<OpenF1RaceControlMessage[]> {
    console.info(`[OpenF1Provider] Fetching race control messages for session "${sessionKey}".`);
    return this.safeGet<OpenF1RaceControlMessage[]>(`${this.baseUrl}/race_control?session_key=${sessionKey}`);
  }

  async getRaceControlSnapshot(
    sessionKey: string,
  ): Promise<OpenF1FetchResult<OpenF1RaceControlMessage[]>> {
    const url = `${this.baseUrl}/race_control?session_key=${sessionKey}`;
    console.info(`[OpenF1Provider] Fetching race control snapshot for session "${sessionKey}".`);
    return this.safeGetDetailed<OpenF1RaceControlMessage[]>(url);
  }

  async getPitStops(sessionKey: string): Promise<OpenF1PitStopEntry[]> {
    console.info(`[OpenF1Provider] Fetching pit stops for session "${sessionKey}".`);
    return this.safeGet<OpenF1PitStopEntry[]>(`${this.baseUrl}/pit?session_key=${sessionKey}`);
  }

  async getPitStopsSnapshot(
    sessionKey: string,
  ): Promise<OpenF1FetchResult<OpenF1PitStopEntry[]>> {
    const url = `${this.baseUrl}/pit?session_key=${sessionKey}`;
    console.info(`[OpenF1Provider] Fetching pit stop snapshot for session "${sessionKey}".`);
    return this.safeGetDetailed<OpenF1PitStopEntry[]>(url);
  }

  async getStints(sessionKey: string): Promise<OpenF1StintEntry[]> {
    console.info(`[OpenF1Provider] Fetching stints for session "${sessionKey}".`);
    return this.safeGet<OpenF1StintEntry[]>(`${this.baseUrl}/stints?session_key=${sessionKey}`);
  }

  async getStintsSnapshot(
    sessionKey: string,
  ): Promise<OpenF1FetchResult<OpenF1StintEntry[]>> {
    const url = `${this.baseUrl}/stints?session_key=${sessionKey}`;
    console.info(`[OpenF1Provider] Fetching stint snapshot for session "${sessionKey}".`);
    return this.safeGetDetailed<OpenF1StintEntry[]>(url);
  }

  async getDrivers(sessionKey: string): Promise<OpenF1DriverEntry[]> {
    console.info(`[OpenF1Provider] Fetching drivers for session "${sessionKey}".`);
    return this.safeGet<OpenF1DriverEntry[]>(`${this.baseUrl}/drivers?session_key=${sessionKey}`);
  }

  async getDriversSnapshot(
    sessionKey: string,
  ): Promise<OpenF1FetchResult<OpenF1DriverEntry[]>> {
    const url = `${this.baseUrl}/drivers?session_key=${sessionKey}`;
    console.info(`[OpenF1Provider] Fetching driver snapshot for session "${sessionKey}".`);
    return this.safeGetDetailed<OpenF1DriverEntry[]>(url);
  }

  async getPositions(sessionKey: string): Promise<OpenF1PositionEntry[]> {
    console.info(`[OpenF1Provider] Fetching positions for session "${sessionKey}".`);
    return this.safeGet<OpenF1PositionEntry[]>(`${this.baseUrl}/position?session_key=${sessionKey}`);
  }

  async getPositionsSnapshot(
    sessionKey: string,
  ): Promise<OpenF1FetchResult<OpenF1PositionEntry[]>> {
    const url = `${this.baseUrl}/position?session_key=${sessionKey}`;
    console.info(`[OpenF1Provider] Fetching position snapshot for session "${sessionKey}".`);
    return this.safeGetDetailed<OpenF1PositionEntry[]>(url);
  }

  async getLaps(sessionKey: string): Promise<OpenF1LapEntry[]> {
    console.info(`[OpenF1Provider] Fetching laps for session "${sessionKey}".`);
    return this.safeGet<OpenF1LapEntry[]>(`${this.baseUrl}/laps?session_key=${sessionKey}`);
  }

  async getLapsSnapshot(
    sessionKey: string,
  ): Promise<OpenF1FetchResult<OpenF1LapEntry[]>> {
    const url = `${this.baseUrl}/laps?session_key=${sessionKey}`;
    console.info(`[OpenF1Provider] Fetching lap snapshot for session "${sessionKey}".`);
    return this.safeGetDetailed<OpenF1LapEntry[]>(url);
  }

  async getTeamRadio(sessionKey: string): Promise<OpenF1RadioEntry[]> {
    console.info(`[OpenF1Provider] Fetching team radio clips for session "${sessionKey}".`);
    return this.safeGet<OpenF1RadioEntry[]>(`${this.baseUrl}/team_radio?session_key=${sessionKey}`);
  }

  async getTeamRadioSnapshot(
    sessionKey: string,
  ): Promise<OpenF1FetchResult<OpenF1RadioEntry[]>> {
    const url = `${this.baseUrl}/team_radio?session_key=${sessionKey}`;
    console.info(`[OpenF1Provider] Fetching team radio snapshot for session "${sessionKey}".`);
    return this.safeGetDetailed<OpenF1RadioEntry[]>(url);
  }

  async getSessions(filters: {
    year?: number;
    sessionKey?: string | number;
  } = {}): Promise<OpenF1SessionEntry[]> {
    const query = new URLSearchParams();

    if (typeof filters.year === "number") {
      query.set("year", String(filters.year));
    }

    if (filters.sessionKey !== undefined) {
      query.set("session_key", String(filters.sessionKey));
    }

    const suffix = query.size > 0 ? `?${query.toString()}` : "";
    console.info(`[OpenF1Provider] Fetching sessions${suffix || " (unfiltered)"}.`);
    return this.safeGet<OpenF1SessionEntry[]>(`${this.baseUrl}/sessions${suffix}`);
  }

  private async safeGet<T>(url: string): Promise<T> {
    const result = await this.safeGetDetailed<T>(url);
    return result.data;
  }

  private async safeGetDetailed<T>(url: string): Promise<OpenF1FetchResult<T>> {
    try {
      return {
        data: await getJson<T>(url),
        status: "ok",
      };
    } catch (error) {
      if (error instanceof HttpRequestError && error.statusCode === 429) {
        console.warn(`[OpenF1Provider] Rate limited for ${url}`);
        return {
          data: [] as T,
          status: "rate_limited",
          statusCode: error.statusCode,
        };
      }

      console.error(`[OpenF1Provider] Request failed for ${url}`, error);
      return {
        data: [] as T,
        status: "error",
        statusCode: error instanceof HttpRequestError ? error.statusCode : undefined,
      };
    }
  }
}
