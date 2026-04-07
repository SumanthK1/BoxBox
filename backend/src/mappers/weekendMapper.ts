import type {
  HomeCurrentWeekendResponse,
  SessionDto,
} from "../types/contracts";
import type { JolpicaRaceScheduleItem, JolpicaSessionDateTime } from "../types/providers";
import { slugify } from "../utils/slugify";

interface WeekendCandidate {
  race: JolpicaRaceScheduleItem;
  sessions: SessionDto[];
  startAt: Date;
  endAt: Date;
}

const DEFAULT_SESSION_DURATION_MINUTES: Record<string, number> = {
  fp1: 60,
  fp2: 60,
  fp3: 60,
  sprint_shootout: 60,
  qualifying: 60,
  sprint: 60,
  race: 180,
};

export function mapCurrentWeekend(
  races: JolpicaRaceScheduleItem[],
  now: Date = new Date(),
): HomeCurrentWeekendResponse {
  if (races.length === 0) {
    throw new Error("No Jolpica races were available to map.");
  }

  const weekendCandidates = races
    .map((race) => buildWeekendCandidate(race, now))
    .sort((left, right) => left.startAt.getTime() - right.startAt.getTime());

  const selectedWeekend = selectCurrentOrNextWeekend(weekendCandidates, now);
  const nextSession = selectNextSession(selectedWeekend.sessions, now);

  return {
    grandPrix: {
      id: `${selectedWeekend.race.season}-${slugify(selectedWeekend.race.raceName)}`,
      name: selectedWeekend.race.raceName,
      circuitName: selectedWeekend.race.Circuit.circuitName,
      country: selectedWeekend.race.Circuit.Location.country,
      round: Number(selectedWeekend.race.round),
    },
    nextSession,
    sessions: selectedWeekend.sessions,
  };
}

export function sampleWeekend(): HomeCurrentWeekendResponse {
  return {
    grandPrix: {
      id: "sample-grand-prix",
      name: "Sample Grand Prix",
      circuitName: "BoxBox Demo Circuit",
      country: "Sample",
      round: 0,
    },
    nextSession: {
      id: "sample-grand-prix-practice",
      name: "Practice",
      startTimeUtc: "2030-05-03T16:00:00Z",
      endTimeUtc: "2030-05-03T17:00:00Z",
      status: "upcoming",
      sessionType: "fp1",
    },
    sessions: [
      {
        id: "sample-grand-prix-practice",
        name: "Practice",
        startTimeUtc: "2030-05-03T16:00:00Z",
        endTimeUtc: "2030-05-03T17:00:00Z",
        status: "upcoming",
        sessionType: "fp1",
      },
      {
        id: "sample-grand-prix-qualifying",
        name: "Qualifying",
        startTimeUtc: "2030-05-04T18:00:00Z",
        endTimeUtc: "2030-05-04T19:00:00Z",
        status: "upcoming",
        sessionType: "qualifying",
      },
      {
        id: "sample-grand-prix-race",
        name: "Race",
        startTimeUtc: "2030-05-05T19:00:00Z",
        endTimeUtc: "2030-05-05T21:00:00Z",
        status: "upcoming",
        sessionType: "race",
      },
    ],
  };
}

function buildWeekendCandidate(
  race: JolpicaRaceScheduleItem,
  now: Date,
): WeekendCandidate {
  const sessionBlueprints: Array<{
    sessionType: string;
    name: string;
    raw?: JolpicaSessionDateTime;
  }> = [
    { sessionType: "fp1", name: "FP1", raw: race.FirstPractice },
    { sessionType: "fp2", name: "FP2", raw: race.SecondPractice },
    { sessionType: "fp3", name: "FP3", raw: race.ThirdPractice },
    {
      sessionType: "sprint_shootout",
      name: "Sprint Shootout",
      raw: race.SprintShootout ?? race.SprintQualifying,
    },
    { sessionType: "sprint", name: "Sprint", raw: race.Sprint },
    { sessionType: "qualifying", name: "Qualifying", raw: race.Qualifying },
    {
      sessionType: "race",
      name: "Race",
      raw: {
        date: race.date,
        time: race.time,
      },
    },
  ];

  const sessions = sessionBlueprints
    .flatMap((session) => {
      if (!session.raw?.date) {
        return [];
      }

      const startAt = parseUtcDateTime(session.raw);
      // Jolpica gives us session start timestamps but not end timestamps, so we apply
      // lightweight duration estimates here to support "live vs upcoming vs completed"
      // status calculation without leaking provider-specific assumptions to the client.
      const endAt = addMinutes(startAt, DEFAULT_SESSION_DURATION_MINUTES[session.sessionType] ?? 60);

      return [
        {
          id: createSessionId(race, session.sessionType),
          name: session.name,
          startTimeUtc: startAt.toISOString(),
          endTimeUtc: endAt.toISOString(),
          status: resolveSessionStatus(startAt, endAt, now),
          sessionType: session.sessionType,
        } satisfies SessionDto,
      ];
    })
    .sort(
      (left, right) =>
        new Date(left.startTimeUtc).getTime() - new Date(right.startTimeUtc).getTime(),
    );

  if (sessions.length === 0) {
    throw new Error(`Race weekend ${race.raceName} did not include any valid sessions.`);
  }

  return {
    race,
    sessions,
    startAt: new Date(sessions[0].startTimeUtc),
    endAt: new Date(sessions[sessions.length - 1].endTimeUtc ?? sessions[sessions.length - 1].startTimeUtc),
  };
}

function selectCurrentOrNextWeekend(
  weekends: WeekendCandidate[],
  now: Date,
): WeekendCandidate {
  // Prefer the currently active weekend whenever the current time falls anywhere inside
  // that weekend's session window. This keeps the home screen anchored to the event the
  // user is actively following, even if there is a gap between sessions on the same weekend.
  const currentWeekend = weekends.find(
    (weekend) => now.getTime() >= weekend.startAt.getTime() && now.getTime() <= weekend.endAt.getTime(),
  );

  if (currentWeekend) {
    return currentWeekend;
  }

  // If nothing is currently active, pick the next weekend whose first session has not
  // started yet. That gives the app a forward-looking "next race weekend" behavior.
  const nextWeekend = weekends.find((weekend) => weekend.startAt.getTime() > now.getTime());

  if (nextWeekend) {
    return nextWeekend;
  }

  // If the season is already finished, fall back to the most recent completed weekend so
  // the endpoint still returns a stable, normalized payload instead of failing hard.
  return weekends[weekends.length - 1];
}

function selectNextSession(sessions: SessionDto[], now: Date): SessionDto {
  const activeOrUpcomingSession = sessions.find((session) => {
    const startAt = new Date(session.startTimeUtc);
    const endAt = new Date(session.endTimeUtc ?? session.startTimeUtc);

    return now.getTime() <= endAt.getTime();
  });

  return activeOrUpcomingSession ?? sessions[sessions.length - 1];
}

function resolveSessionStatus(
  startAt: Date,
  endAt: Date,
  now: Date,
): SessionDto["status"] {
  if (now.getTime() < startAt.getTime()) {
    return "upcoming";
  }

  if (now.getTime() <= endAt.getTime()) {
    return "live";
  }

  return "completed";
}

function parseUtcDateTime(raw: JolpicaSessionDateTime): Date {
  return new Date(`${raw.date}T${raw.time ?? "00:00:00Z"}`);
}

function addMinutes(value: Date, minutes: number): Date {
  return new Date(value.getTime() + minutes * 60_000);
}

function createSessionId(
  race: JolpicaRaceScheduleItem,
  sessionType: string,
): string {
  return `${race.season}-${slugify(race.raceName)}-${sessionType}`;
}

