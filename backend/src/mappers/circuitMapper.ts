import type { CircuitResponse } from "../types/contracts";
import type { CircuitCatalogEntry } from "../data/circuitCatalog";

export function mapCircuitGuide(entry: CircuitCatalogEntry): CircuitResponse {
  return {
    circuit: {
      id: entry.circuit.id,
      name: entry.circuit.name,
      location: entry.circuit.location,
      lapLengthKm: entry.circuit.lapLengthKm,
      raceLaps: entry.circuit.raceLaps,
      raceDistanceKm: entry.circuit.raceDistanceKm,
      drsZones: entry.circuit.drsZones,
      trackMapAssetUrl: entry.circuit.trackMapAssetPath,
    },
    corners: entry.corners.map((corner) => ({
      id: corner.id,
      number: corner.number,
      name: corner.name,
      x: corner.x,
      y: corner.y,
      type: corner.type,
      description: corner.description,
      overtakeRating: corner.overtakeRating,
    })),
  };
}
