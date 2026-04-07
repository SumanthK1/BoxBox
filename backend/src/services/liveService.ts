import type {
  LiveFeedResponse,
  LivePitStopsResponse,
  LiveRadioResponse,
  LiveTiresResponse,
} from "../types/contracts";
import {
  mapLiveFeed,
  mapLivePitStops,
  mapLiveRadio,
  mapLiveTires,
} from "../mappers/liveMapper";
import { OpenF1Provider } from "../providers/openF1Provider";
import { LiveSessionResolver } from "./liveSessionResolver";

export class LiveService {
  private readonly feedCache = new Map<
    string,
    { response: LiveFeedResponse; updatedAt: string }
  >();
  private readonly pitStopsCache = new Map<
    string,
    { response: LivePitStopsResponse; updatedAt: string }
  >();
  private readonly radioCache = new Map<
    string,
    { response: LiveRadioResponse; updatedAt: string }
  >();
  private readonly tiresCache = new Map<
    string,
    { response: LiveTiresResponse; updatedAt: string }
  >();

  constructor(
    private readonly openF1Provider: OpenF1Provider,
    private readonly liveSessionResolver: LiveSessionResolver,
  ) {}

  private async resolveSessionOrFallback(sessionId: string) {
    try {
      return await this.liveSessionResolver.resolve(sessionId);
    } catch (error) {
      console.warn(
        `[LiveService] Failed to resolve live session "${sessionId}". Falling back to sample-compatible payloads.`,
        error,
      );
      return null;
    }
  }

  async getFeed(sessionId: string): Promise<LiveFeedResponse> {
    console.info(`[LiveService] Resolving live feed for session "${sessionId}".`);
    const resolvedSession = await this.resolveSessionOrFallback(sessionId);

    if (!resolvedSession) {
      return mapLiveFeed(sessionId, []);
    }

    const raceControlResult = await this.openF1Provider.getRaceControlSnapshot(
      resolvedSession.openF1SessionKey,
    );
    const raceControl = raceControlResult.data;

    if (raceControlResult.status === "rate_limited") {
      console.warn(
        `[LiveService] OpenF1 race control rate limited for session "${resolvedSession.openF1SessionKey}". Attempting cached feed fallback.`,
      );

      const cachedFeed = this.feedCache.get(resolvedSession.canonicalSessionId);

      if (cachedFeed) {
        console.info(
          `[LiveService] Returning cached live feed for "${resolvedSession.canonicalSessionId}" last updated at ${cachedFeed.updatedAt}.`,
        );
        return cachedFeed.response;
      }

      console.warn(
        `[LiveService] No cached live feed available for "${resolvedSession.canonicalSessionId}". Falling back to sample feed.`,
      );
      return mapLiveFeed(resolvedSession.canonicalSessionId, []);
    }

    if (raceControl.length === 0) {
      console.warn(
        `[LiveService] No OpenF1 race control records found for session "${resolvedSession.openF1SessionKey}". Attempting cached feed fallback before sample data.`,
      );

      const cachedFeed = this.feedCache.get(resolvedSession.canonicalSessionId);

      if (cachedFeed) {
        console.info(
          `[LiveService] Returning cached live feed for "${resolvedSession.canonicalSessionId}" last updated at ${cachedFeed.updatedAt}.`,
        );
        return cachedFeed.response;
      }

      return mapLiveFeed(resolvedSession.canonicalSessionId, []);
    }

    console.info(
      `[LiveService] Normalizing ${raceControl.length} race control records for session "${resolvedSession.canonicalSessionId}".`,
    );

    const response = mapLiveFeed(resolvedSession.canonicalSessionId, raceControl);
    this.feedCache.set(resolvedSession.canonicalSessionId, {
      response,
      updatedAt: new Date().toISOString(),
    });

    return response;
  }

  async getTires(sessionId: string): Promise<LiveTiresResponse> {
    console.info(`[LiveService] Resolving tire strategy for session "${sessionId}".`);
    const resolvedSession = await this.resolveSessionOrFallback(sessionId);

    if (!resolvedSession) {
      return mapLiveTires(sessionId, [], [], [], []);
    }

    const [stintsResult, driversResult, positionsResult, lapsResult] = await Promise.all([
      this.openF1Provider.getStintsSnapshot(resolvedSession.openF1SessionKey),
      this.openF1Provider.getDriversSnapshot(resolvedSession.openF1SessionKey),
      this.openF1Provider.getPositionsSnapshot(resolvedSession.openF1SessionKey),
      this.openF1Provider.getLapsSnapshot(resolvedSession.openF1SessionKey),
    ]);
    const stints = stintsResult.data;
    const drivers = driversResult.data;
    const positions = positionsResult.data;
    const laps = lapsResult.data;

    if (stintsResult.status === "rate_limited") {
      console.warn(
        `[LiveService] OpenF1 stints rate limited for session "${resolvedSession.openF1SessionKey}". Attempting cached tire-strategy fallback.`,
      );

      const cachedTires = this.tiresCache.get(resolvedSession.canonicalSessionId);

      if (cachedTires) {
        console.info(
          `[LiveService] Returning cached tire strategy for "${resolvedSession.canonicalSessionId}" last updated at ${cachedTires.updatedAt}.`,
        );
        return cachedTires.response;
      }

      console.warn(
        `[LiveService] No cached tire strategy available for "${resolvedSession.canonicalSessionId}". Falling back to sample tire strategy.`,
      );
      return mapLiveTires(resolvedSession.canonicalSessionId, [], [], [], []);
    }

    if (stints.length === 0) {
      console.warn(
        `[LiveService] No OpenF1 stint records found for session "${resolvedSession.openF1SessionKey}". Attempting cached tire-strategy fallback before sample data.`,
      );

      const cachedTires = this.tiresCache.get(resolvedSession.canonicalSessionId);

      if (cachedTires) {
        console.info(
          `[LiveService] Returning cached tire strategy for "${resolvedSession.canonicalSessionId}" last updated at ${cachedTires.updatedAt}.`,
        );
        return cachedTires.response;
      }

      return mapLiveTires(resolvedSession.canonicalSessionId, [], [], [], []);
    }

    if (driversResult.status !== "ok") {
      console.warn(
        `[LiveService] Driver metadata unavailable for "${resolvedSession.canonicalSessionId}". Continuing with stint-only fallback values.`,
      );
    }

    if (positionsResult.status !== "ok") {
      console.warn(
        `[LiveService] Position data unavailable for "${resolvedSession.canonicalSessionId}". Continuing with stable fallback ordering.`,
      );
    }

    if (lapsResult.status !== "ok") {
      console.warn(
        `[LiveService] Lap data unavailable for "${resolvedSession.canonicalSessionId}". Open stints will close using the best known stint lap.`,
      );
    }

    // Stints are the real source of truth here. Driver metadata, latest positions, and laps
    // enrich the response when available, but the endpoint still remains useful if those
    // supporting datasets are missing or rate-limited.
    console.info(
      `[LiveService] Normalizing ${stints.length} stint records with ${drivers.length} drivers, ${positions.length} position updates, and ${laps.length} laps for session "${resolvedSession.canonicalSessionId}".`,
    );

    const response = mapLiveTires(
      resolvedSession.canonicalSessionId,
      stints,
      drivers,
      positions,
      laps,
    );
    this.tiresCache.set(resolvedSession.canonicalSessionId, {
      response,
      updatedAt: new Date().toISOString(),
    });

    return response;
  }

  async getPitStops(sessionId: string): Promise<LivePitStopsResponse> {
    console.info(`[LiveService] Resolving pit stops for session "${sessionId}".`);
    const resolvedSession = await this.resolveSessionOrFallback(sessionId);

    if (!resolvedSession) {
      return mapLivePitStops([]);
    }

    const pitStopsResult = await this.openF1Provider.getPitStopsSnapshot(
      resolvedSession.openF1SessionKey,
    );
    const pitStops = pitStopsResult.data;

    if (pitStopsResult.status === "rate_limited") {
      console.warn(
        `[LiveService] OpenF1 pit stops rate limited for session "${resolvedSession.openF1SessionKey}". Attempting cached pit-stop fallback.`,
      );

      const cachedPitStops = this.pitStopsCache.get(resolvedSession.canonicalSessionId);

      if (cachedPitStops) {
        console.info(
          `[LiveService] Returning cached pit stops for "${resolvedSession.canonicalSessionId}" last updated at ${cachedPitStops.updatedAt}.`,
        );
        return cachedPitStops.response;
      }

      console.warn(
        `[LiveService] No cached pit stops available for "${resolvedSession.canonicalSessionId}". Falling back to sample pit stops.`,
      );
      return mapLivePitStops([]);
    }

    if (pitStops.length === 0) {
      console.warn(
        `[LiveService] No OpenF1 pit stop records found for session "${resolvedSession.openF1SessionKey}". Attempting cached pit-stop fallback before sample data.`,
      );

      const cachedPitStops = this.pitStopsCache.get(resolvedSession.canonicalSessionId);

      if (cachedPitStops) {
        console.info(
          `[LiveService] Returning cached pit stops for "${resolvedSession.canonicalSessionId}" last updated at ${cachedPitStops.updatedAt}.`,
        );
        return cachedPitStops.response;
      }

      return mapLivePitStops([]);
    }

    console.info(
      `[LiveService] Normalizing ${pitStops.length} pit stop records for session "${resolvedSession.canonicalSessionId}".`,
    );

    const response = mapLivePitStops(pitStops);
    this.pitStopsCache.set(resolvedSession.canonicalSessionId, {
      response,
      updatedAt: new Date().toISOString(),
    });

    return response;
  }

  async getRadio(sessionId: string): Promise<LiveRadioResponse> {
    console.info(`[LiveService] Resolving team radio for session "${sessionId}".`);
    const resolvedSession = await this.resolveSessionOrFallback(sessionId);

    if (!resolvedSession) {
      return mapLiveRadio(sessionId, []);
    }

    const radioResult = await this.openF1Provider.getTeamRadioSnapshot(
      resolvedSession.openF1SessionKey,
    );
    const radioClips = radioResult.data;

    if (radioResult.status === "rate_limited") {
      console.warn(
        `[LiveService] OpenF1 team radio rate limited for session "${resolvedSession.openF1SessionKey}". Attempting cached radio fallback.`,
      );

      const cachedRadio = this.radioCache.get(resolvedSession.canonicalSessionId);

      if (cachedRadio) {
        console.info(
          `[LiveService] Returning cached team radio for "${resolvedSession.canonicalSessionId}" last updated at ${cachedRadio.updatedAt}.`,
        );
        return cachedRadio.response;
      }

      console.warn(
        `[LiveService] No cached team radio available for "${resolvedSession.canonicalSessionId}". Falling back to sample radio clips.`,
      );
      return mapLiveRadio(resolvedSession.canonicalSessionId, []);
    }

    if (radioClips.length === 0) {
      console.warn(
        `[LiveService] No OpenF1 team radio records found for session "${resolvedSession.openF1SessionKey}". Attempting cached radio fallback before sample data.`,
      );

      const cachedRadio = this.radioCache.get(resolvedSession.canonicalSessionId);

      if (cachedRadio) {
        console.info(
          `[LiveService] Returning cached team radio for "${resolvedSession.canonicalSessionId}" last updated at ${cachedRadio.updatedAt}.`,
        );
        return cachedRadio.response;
      }

      return mapLiveRadio(resolvedSession.canonicalSessionId, []);
    }

    console.info(
      `[LiveService] Normalizing ${radioClips.length} team radio records for session "${resolvedSession.canonicalSessionId}".`,
    );

    const response = mapLiveRadio(resolvedSession.canonicalSessionId, radioClips);
    this.radioCache.set(resolvedSession.canonicalSessionId, {
      response,
      updatedAt: new Date().toISOString(),
    });

    return response;
  }
}
