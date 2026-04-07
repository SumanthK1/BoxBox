import { env } from "../config/env";
import type { JolpicaRaceScheduleItem } from "../types/providers";
import type { OpenF1SessionEntry } from "../types/providers";
import { JolpicaProvider } from "../providers/jolpicaProvider";
import { OpenF1Provider } from "../providers/openF1Provider";
import { slugify } from "../utils/slugify";

interface JolpicaSessionCandidate {
  id: string;
  startTimeUtc: string;
  sessionType: string;
  openF1SessionName: string;
  openF1SessionType: string;
}

export interface ResolvedLiveSession {
  requestedSessionId: string;
  canonicalSessionId: string;
  openF1SessionKey: string;
  dateStartUtc: string;
  resolutionSource:
    | "override"
    | "explicit_openf1_key"
    | "automatic_current"
    | "automatic_recent"
    | "automatic_upcoming"
    | "app_session_id";
}

const AUTOMATIC_SESSION_IDS = new Set(["current", "latest", "auto", "live"]);
const OPENF1_SESSION_CACHE_TTL_MS = 60_000;
const JOLPICA_SCHEDULE_CACHE_TTL_MS = 5 * 60_000;

export class LiveSessionResolver {
  private readonly openF1SessionsByYearCache = new Map<
    number,
    { fetchedAt: number; sessions: OpenF1SessionEntry[] }
  >();
  private jolpicaScheduleCache:
    | { fetchedAt: number; races: JolpicaRaceScheduleItem[] }
    | null = null;

  constructor(
    private readonly openF1Provider: OpenF1Provider,
    private readonly jolpicaProvider: JolpicaProvider,
  ) {}

  async resolve(requestedSessionId: string, now: Date = new Date()): Promise<ResolvedLiveSession> {
    console.info(`[LiveSessionResolver] Resolving live session for "${requestedSessionId}".`);

    const manualOverride = env.liveSessionOverride.trim();

    if (manualOverride.length > 0 && !isOpenF1SessionKey(requestedSessionId)) {
      console.info(
        `[LiveSessionResolver] Using BOXBOX_LIVE_SESSION_ID override "${manualOverride}" for "${requestedSessionId}".`,
      );
      return this.resolveByOpenF1SessionKey(requestedSessionId, manualOverride, "override");
    }

    if (isOpenF1SessionKey(requestedSessionId)) {
      return this.resolveByOpenF1SessionKey(
        requestedSessionId,
        requestedSessionId,
        "explicit_openf1_key",
      );
    }

    if (AUTOMATIC_SESSION_IDS.has(requestedSessionId)) {
      return this.resolveAutomaticSession(requestedSessionId, now);
    }

    return this.resolveAppSessionId(requestedSessionId);
  }

  private async resolveByOpenF1SessionKey(
    requestedSessionId: string,
    openF1SessionKey: string,
    resolutionSource: ResolvedLiveSession["resolutionSource"],
  ): Promise<ResolvedLiveSession> {
    const session = (await this.openF1Provider.getSessions({ sessionKey: openF1SessionKey }))[0];

    if (!session) {
      return {
        requestedSessionId,
        canonicalSessionId: `openf1-session-${openF1SessionKey}`,
        openF1SessionKey,
        dateStartUtc: new Date(0).toISOString(),
        resolutionSource,
      };
    }

    return {
      requestedSessionId,
      canonicalSessionId: await this.toCanonicalSessionId(session),
      openF1SessionKey: String(session.session_key ?? openF1SessionKey),
      dateStartUtc: normalizeTimestamp(session.date_start),
      resolutionSource,
    };
  }

  private async resolveAutomaticSession(
    requestedSessionId: string,
    now: Date,
  ): Promise<ResolvedLiveSession> {
    const candidateYears = [now.getUTCFullYear(), now.getUTCFullYear() - 1];
    const sessionLists = await Promise.all(
      candidateYears.map((year) => this.getOpenF1SessionsForYear(year)),
    );

    const sessions = sessionLists
      .flat()
      .filter(isRelevantOpenF1Session)
      .sort(
        (left, right) =>
          new Date(left.date_start ?? 0).getTime() - new Date(right.date_start ?? 0).getTime(),
      );

    if (sessions.length === 0) {
      throw new Error(`No OpenF1 sessions were available to resolve "${requestedSessionId}".`);
    }

    // Prefer a currently live session. If nothing is live, choose the most recently completed
    // session so the Live tab still shows real data during quiet periods between race weekends.
    // Only fall back to the next upcoming session when the season has not started yet.
    const activeSession = sessions.find((session) => {
      const startAt = new Date(session.date_start ?? 0).getTime();
      const endAt = new Date(session.date_end ?? session.date_start ?? 0).getTime();
      const current = now.getTime();
      return current >= startAt && current <= endAt;
    });

    if (activeSession) {
      return this.buildResolvedSession(requestedSessionId, activeSession, "automatic_current");
    }

    const completedSessions = sessions.filter(
      (session) => new Date(session.date_end ?? session.date_start ?? 0).getTime() < now.getTime(),
    );
    const latestCompletedSession = completedSessions[completedSessions.length - 1];

    if (latestCompletedSession) {
      return this.buildResolvedSession(requestedSessionId, latestCompletedSession, "automatic_recent");
    }

    return this.buildResolvedSession(requestedSessionId, sessions[0], "automatic_upcoming");
  }

  private async resolveAppSessionId(requestedSessionId: string): Promise<ResolvedLiveSession> {
    const year = parseRequestedYear(requestedSessionId);
    const [openF1Sessions, jolpicaSchedule] = await Promise.all([
      this.getOpenF1SessionsForYear(year),
      this.getJolpicaSchedule(),
    ]);

    const jolpicaSession = buildJolpicaSessionCandidates(jolpicaSchedule).find(
      (candidate) => candidate.id === requestedSessionId,
    );

    if (!jolpicaSession) {
      throw new Error(`Could not map "${requestedSessionId}" to a Jolpica session candidate.`);
    }

    const matchedSession = openF1Sessions.find((session) => {
      return (
        normalizeTimestamp(session.date_start) === jolpicaSession.startTimeUtc &&
        normalizeSessionName(session.session_name) === jolpicaSession.openF1SessionName &&
        normalizeSessionType(session.session_type) === jolpicaSession.openF1SessionType
      );
    });

    if (!matchedSession?.session_key) {
      throw new Error(`No OpenF1 session matched the app session id "${requestedSessionId}".`);
    }

    console.info(
      `[LiveSessionResolver] Mapped app session "${requestedSessionId}" to OpenF1 session "${matchedSession.session_key}".`,
    );

    return {
      requestedSessionId,
      canonicalSessionId: requestedSessionId,
      openF1SessionKey: String(matchedSession.session_key),
      dateStartUtc: normalizeTimestamp(matchedSession.date_start),
      resolutionSource: "app_session_id",
    };
  }

  private async buildResolvedSession(
    requestedSessionId: string,
    session: OpenF1SessionEntry,
    resolutionSource: ResolvedLiveSession["resolutionSource"],
  ): Promise<ResolvedLiveSession> {
    const sessionKey = session.session_key;

    if (typeof sessionKey !== "number") {
      throw new Error(`OpenF1 returned a session without a session_key for "${requestedSessionId}".`);
    }

    const canonicalSessionId = await this.toCanonicalSessionId(session);

    console.info(
      `[LiveSessionResolver] Resolved "${requestedSessionId}" to OpenF1 session "${sessionKey}" as "${canonicalSessionId}" via ${resolutionSource}.`,
    );

    return {
      requestedSessionId,
      canonicalSessionId,
      openF1SessionKey: String(sessionKey),
      dateStartUtc: normalizeTimestamp(session.date_start),
      resolutionSource,
    };
  }

  private async toCanonicalSessionId(session: OpenF1SessionEntry): Promise<string> {
    const year = session.year;

    if (typeof year === "number") {
      const jolpicaSchedule = await this.getJolpicaSchedule();
      const jolpicaSession = buildJolpicaSessionCandidates(jolpicaSchedule).find(
        (candidate) =>
          candidate.startTimeUtc === normalizeTimestamp(session.date_start) &&
          candidate.openF1SessionName === normalizeSessionName(session.session_name) &&
          candidate.openF1SessionType === normalizeSessionType(session.session_type),
      );

      if (jolpicaSession) {
        return jolpicaSession.id;
      }
    }

    const sessionKey = session.session_key ?? "unknown";
    const location =
      session.location ??
      session.circuit_short_name ??
      session.country_name ??
      `session-${sessionKey}`;
    const sessionName = normalizeSessionName(session.session_name);

    return `${session.year ?? "current"}-${slugify(location)}-${slugify(sessionName)}`;
  }

  private async getOpenF1SessionsForYear(year: number): Promise<OpenF1SessionEntry[]> {
    const cached = this.openF1SessionsByYearCache.get(year);

    if (cached && Date.now() - cached.fetchedAt < OPENF1_SESSION_CACHE_TTL_MS) {
      return cached.sessions;
    }

    const sessions = await this.openF1Provider.getSessions({ year });
    this.openF1SessionsByYearCache.set(year, { fetchedAt: Date.now(), sessions });
    return sessions;
  }

  private async getJolpicaSchedule(): Promise<JolpicaRaceScheduleItem[]> {
    if (
      this.jolpicaScheduleCache &&
      Date.now() - this.jolpicaScheduleCache.fetchedAt < JOLPICA_SCHEDULE_CACHE_TTL_MS
    ) {
      return this.jolpicaScheduleCache.races;
    }

    const races = await this.jolpicaProvider.getCurrentSeasonSchedule();
    this.jolpicaScheduleCache = { fetchedAt: Date.now(), races };
    return races;
  }
}

function isOpenF1SessionKey(value: string): boolean {
  return /^\d+$/.test(value.trim());
}

function parseRequestedYear(requestedSessionId: string): number {
  const match = requestedSessionId.match(/^(\d{4})-/);
  return match ? Number(match[1]) : new Date().getUTCFullYear();
}

function isRelevantOpenF1Session(session: OpenF1SessionEntry): boolean {
  const sessionName = normalizeSessionName(session.session_name);
  return sessionName !== "day 1" && sessionName !== "day 2" && sessionName !== "day 3";
}

function normalizeTimestamp(date?: string): string {
  if (!date) {
    return new Date(0).toISOString();
  }

  const normalized = new Date(date);
  return Number.isNaN(normalized.getTime()) ? date : normalized.toISOString();
}

function normalizeSessionName(value?: string | null): string {
  return value?.trim().toLowerCase() ?? "";
}

function normalizeSessionType(value?: string | null): string {
  return value?.trim().toLowerCase() ?? "";
}

function buildJolpicaSessionCandidates(
  races: JolpicaRaceScheduleItem[],
): JolpicaSessionCandidate[] {
  return races.flatMap((race) => {
    const weekendId = `${race.season}-${slugify(race.raceName)}`;

    const candidates: Array<JolpicaSessionCandidate | null> = [
      createJolpicaSessionCandidate(weekendId, "fp1", race.FirstPractice, "Practice 1", "Practice"),
      createJolpicaSessionCandidate(weekendId, "fp2", race.SecondPractice, "Practice 2", "Practice"),
      createJolpicaSessionCandidate(weekendId, "fp3", race.ThirdPractice, "Practice 3", "Practice"),
      createJolpicaSessionCandidate(
        weekendId,
        "sprint_shootout",
        race.SprintShootout ?? race.SprintQualifying,
        "Sprint Qualifying",
        "Qualifying",
      ),
      createJolpicaSessionCandidate(weekendId, "sprint", race.Sprint, "Sprint", "Race"),
      createJolpicaSessionCandidate(weekendId, "qualifying", race.Qualifying, "Qualifying", "Qualifying"),
      createJolpicaSessionCandidate(
        weekendId,
        "race",
        { date: race.date, time: race.time },
        "Race",
        "Race",
      ),
    ];

    return candidates.filter((candidate): candidate is JolpicaSessionCandidate => candidate !== null);
  });
}

function createJolpicaSessionCandidate(
  weekendId: string,
  sessionType: string,
  raw: { date: string; time?: string } | undefined,
  openF1SessionName: string,
  openF1SessionType: string,
): JolpicaSessionCandidate | null {
  if (!raw?.date) {
    return null;
  }

  return {
    id: `${weekendId}-${sessionType}`,
    startTimeUtc: new Date(`${raw.date}T${raw.time ?? "00:00:00Z"}`).toISOString(),
    sessionType,
    openF1SessionName: openF1SessionName.toLowerCase(),
    openF1SessionType: openF1SessionType.toLowerCase(),
  };
}
