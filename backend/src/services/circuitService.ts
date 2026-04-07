import type { CircuitResponse } from "../types/contracts";
import { circuitCatalog } from "../data/circuitCatalog";
import { mapCircuitGuide } from "../mappers/circuitMapper";
import { JolpicaProvider } from "../providers/jolpicaProvider";
import type { JolpicaRaceScheduleItem } from "../types/providers";
import { ApiError } from "../utils/apiError";
import { slugify } from "../utils/slugify";

export class CircuitService {
  constructor(private readonly jolpicaProvider: JolpicaProvider) {}

  async getCircuitGuide(weekendId: string): Promise<CircuitResponse> {
    console.info(`[CircuitService] Resolving circuit guide for identifier "${weekendId}".`);

    const directMatch = matchCircuitEntry(weekendId);

    if (directMatch) {
      return mapCircuitGuide(directMatch);
    }

    const races = await this.jolpicaProvider.getCurrentSeasonSchedule();
    const race = findRaceByWeekendIdentifier(races, weekendId);
    const circuitId = race?.Circuit.circuitId;

    if (!circuitId) {
      throw new ApiError(
        `No race weekend or circuit matched identifier "${weekendId}".`,
        404,
        "CIRCUIT_NOT_FOUND",
      );
    }

    const catalogEntry = matchCircuitEntry(circuitId);

    if (!catalogEntry) {
      throw new ApiError(
        `Circuit metadata for "${circuitId}" has not been added yet.`,
        404,
        "CIRCUIT_NOT_FOUND",
      );
    }

    return mapCircuitGuide(catalogEntry);
  }
}

function findRaceByWeekendIdentifier(
  races: JolpicaRaceScheduleItem[],
  weekendId: string,
): JolpicaRaceScheduleItem | undefined {
  const normalizedIdentifier = weekendId.trim().toLowerCase();

  // Accept both explicit circuit ids like "suzuka" and weekend-style ids like
  // "2026-japanese-grand-prix" so the endpoint stays flexible for the client MVP.
  return races.find((race) => {
    const weekendSlug = `${race.season}-${slugify(race.raceName)}`;
    const raceSlug = slugify(race.raceName);

    return [
      race.Circuit.circuitId.toLowerCase(),
      weekendSlug,
      raceSlug,
    ].includes(normalizedIdentifier);
  });
}

function matchCircuitEntry(identifier: string) {
  const normalizedIdentifier = identifier.trim().toLowerCase();

  return Object.values(circuitCatalog).find((entry) => {
    return (
      entry.circuit.id.toLowerCase() === normalizedIdentifier ||
      entry.aliases.map((alias) => alias.toLowerCase()).includes(normalizedIdentifier)
    );
  });
}
