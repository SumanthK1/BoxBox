import type {
  DriverOptionDto,
  DriverFormResponse,
  FormInsightsDto,
  QualifyingResultDto,
  RaceResultDto,
} from "../types/contracts";
import type {
  JolpicaRaceWithQualifyingResults,
  JolpicaRaceWithResults,
  JolpicaStandingsEntry,
} from "../types/providers";

export function mapDriverForm(
  driverId: string,
  standings: JolpicaStandingsEntry[],
  raceWeekends: JolpicaRaceWithResults[],
  qualifyingWeekends: JolpicaRaceWithQualifyingResults[],
): DriverFormResponse {
  const standing = standings.find((entry) => entry.Driver.driverId === driverId);
  const latestRaceResult = raceWeekends[0]?.Results[0];
  const latestQualifyingResult = qualifyingWeekends[0]?.QualifyingResults[0];
  const referenceResult = latestRaceResult ?? latestQualifyingResult;

  if (!standing && !referenceResult) {
    throw new Error(`Driver "${driverId}" was not found in Jolpica standings or recent results.`);
  }

  const constructorId =
    standing?.Constructors[0]?.constructorId ??
    latestRaceResult?.Constructor.constructorId ??
    latestQualifyingResult?.Constructor.constructorId;

  const teammate = resolveTeammate(driverId, constructorId, standings);

  const summary = {
    id: driverId,
    name:
      standing
        ? `${standing.Driver.givenName} ${standing.Driver.familyName}`
        : `${referenceResult?.Driver.givenName ?? "Unknown"} ${referenceResult?.Driver.familyName ?? "Driver"}`,
    team:
      standing?.Constructors[0]?.name ??
      latestRaceResult?.Constructor.name ??
      latestQualifyingResult?.Constructor.name ??
      "Unknown Team",
    points: Number(standing?.points ?? latestRaceResult?.points ?? 0),
    standing: Number(standing?.position ?? 0),
    teammate,
  };

  const recentRaceResults = raceWeekends
    .map((weekend) => {
      const result = weekend.Results[0];

      if (!result) {
        return null;
      }

      return {
        grandPrix: grandPrixLabel(weekend.raceName, weekend.Circuit.Location.country),
        position: Number(result.position),
        points: Number(result.points),
        status: result.status,
      } satisfies RaceResultDto;
    })
    .filter((result): result is RaceResultDto => result !== null)
    .slice(-5)
    .reverse();

  const recentQualifyingResults = qualifyingWeekends
    .map((weekend) => {
      const result = weekend.QualifyingResults[0];

      if (!result) {
        return null;
      }

      return {
        grandPrix: grandPrixLabel(weekend.raceName, weekend.Circuit.Location.country),
        position: Number(result.position),
        session: resolveQualifyingSession(result),
      } satisfies QualifyingResultDto;
    })
    .filter((result): result is QualifyingResultDto => result !== null)
    .slice(-5)
    .reverse();

  // Jolpica returns driver-scoped race weekends in season order, oldest to newest. We reverse
  // the last five entries so the API response is already ready for a "most recent first" UI.

  const insights: FormInsightsDto = {
    avgRaceFinishLast5: average(recentRaceResults.map((result) => result.position)),
    avgQualiLast5: average(recentQualifyingResults.map((result) => result.position)),
    avgPositionsGained: average(
      raceWeekends
        .map((weekend) => {
          const result = weekend.Results[0];

          if (!result?.grid) {
            return null;
          }

          const gridPosition = Number(result.grid);
          const finishPosition = Number(result.position);

          if (Number.isNaN(gridPosition) || Number.isNaN(finishPosition)) {
            return null;
          }

          return gridPosition - finishPosition;
        })
        .filter((value): value is number => value !== null)
        .slice(-5),
    ),
  };

  if (recentRaceResults.length === 0 && recentQualifyingResults.length === 0 && !standing) {
    return sampleDriverForm(driverId);
  }

  return {
    driver: summary,
    recentRaceResults,
    recentQualifyingResults,
    insights,
  };
}

export function mapDriverOptions(standings: JolpicaStandingsEntry[]): DriverOptionDto[] {
  return standings
    .map((entry) => ({
      id: entry.Driver.driverId,
      name: `${entry.Driver.givenName} ${entry.Driver.familyName}`,
      code: entry.Driver.code ?? deriveDriverCode(entry.Driver.givenName, entry.Driver.familyName),
      team: entry.Constructors[0]?.name ?? "Unknown Team",
    }))
    .sort((left, right) => left.name.localeCompare(right.name));
}

function resolveTeammate(
  driverId: string,
  constructorId: string | undefined,
  standings: JolpicaStandingsEntry[],
): string {
  if (!constructorId) {
    return "Unknown teammate";
  }

  const teammate = standings.find((entry) => {
    return (
      entry.Driver.driverId !== driverId &&
      entry.Constructors[0]?.constructorId === constructorId
    );
  });

  if (!teammate) {
    return "Unknown teammate";
  }

  return `${teammate.Driver.givenName} ${teammate.Driver.familyName}`;
}

function resolveQualifyingSession(
  result: JolpicaRaceWithQualifyingResults["QualifyingResults"][number],
): string {
  if (result.Q3) {
    return "Q3";
  }

  if (result.Q2) {
    return "Q2";
  }

  return "Q1";
}

function grandPrixLabel(raceName: string, country: string | undefined): string {
  if (country && country.trim().length > 0) {
    return country;
  }

  return raceName.replace(/ Grand Prix$/i, "");
}

function average(values: number[]): number {
  if (values.length === 0) {
    return 0;
  }

  const total = values.reduce((sum, value) => sum + value, 0);
  return Number((total / values.length).toFixed(1));
}

function deriveDriverCode(givenName: string, familyName: string): string {
  const familyPrefix = familyName.replace(/[^a-z]/gi, "").slice(0, 3).toUpperCase();

  if (familyPrefix.length > 0) {
    return familyPrefix;
  }

  return `${givenName.slice(0, 1)}${familyName.slice(0, 2)}`.toUpperCase();
}

export function sampleDriverForm(driverId: string): DriverFormResponse {
  if (driverId === "norris" || driverId === "lando_norris") {
    return {
      driver: {
        id: "lando_norris",
        name: "Lando Norris",
        team: "McLaren",
        points: 78,
        standing: 1,
        teammate: "Oscar Piastri",
      },
      recentRaceResults: [
        { grandPrix: "Australia", position: 2, points: 18, status: "Finished" },
        { grandPrix: "China", position: 1, points: 25, status: "Finished" },
        { grandPrix: "Japan", position: 1, points: 25, status: "Finished" },
        { grandPrix: "Bahrain", position: 4, points: 12, status: "Finished" },
        { grandPrix: "Saudi Arabia", position: 3, points: 15, status: "Finished" },
      ],
      recentQualifyingResults: [
        { grandPrix: "Australia", position: 3, session: "Q3" },
        { grandPrix: "China", position: 2, session: "Q3" },
        { grandPrix: "Japan", position: 1, session: "Q3" },
        { grandPrix: "Bahrain", position: 6, session: "Q3" },
        { grandPrix: "Saudi Arabia", position: 4, session: "Q3" },
      ],
      insights: { avgRaceFinishLast5: 2.2, avgQualiLast5: 3.2, avgPositionsGained: 1.8 },
    };
  }

  if (driverId === "verstappen" || driverId === "max_verstappen") {
    return {
      driver: {
        id: "verstappen",
        name: "Max Verstappen",
        team: "Red Bull Racing",
        points: 62,
        standing: 2,
        teammate: "Yuki Tsunoda",
      },
      recentRaceResults: [
        { grandPrix: "Australia", position: 1, points: 25, status: "Finished" },
        { grandPrix: "China", position: 2, points: 18, status: "Finished" },
        { grandPrix: "Japan", position: 3, points: 15, status: "Finished" },
        { grandPrix: "Bahrain", position: 2, points: 18, status: "Finished" },
        { grandPrix: "Saudi Arabia", position: 3, points: 15, status: "Finished" },
      ],
      recentQualifyingResults: [
        { grandPrix: "Australia", position: 2, session: "Q3" },
        { grandPrix: "China", position: 1, session: "Q3" },
        { grandPrix: "Japan", position: 3, session: "Q3" },
        { grandPrix: "Bahrain", position: 2, session: "Q3" },
        { grandPrix: "Saudi Arabia", position: 4, session: "Q3" },
      ],
      insights: { avgRaceFinishLast5: 2.2, avgQualiLast5: 2.4, avgPositionsGained: 0.8 },
    };
  }

  return {
    driver: {
      id: driverId,
      name: driverId
        .split(/[_-]/g)
        .map((part) => part.charAt(0).toUpperCase() + part.slice(1))
        .join(" "),
      team: "Unknown Team",
      points: 0,
      standing: 0,
      teammate: "Unknown teammate",
    },
    recentRaceResults: [
      { grandPrix: "Australia", position: 0, points: 0, status: "No data" },
    ],
    recentQualifyingResults: [
      { grandPrix: "Australia", position: 0, session: "No data" },
    ],
    insights: { avgRaceFinishLast5: 0, avgQualiLast5: 0, avgPositionsGained: 0 },
  };
}
