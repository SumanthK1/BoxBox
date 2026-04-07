import type {
  LiveFeedResponse,
  LivePitStopsResponse,
  LiveRadioResponse,
  LiveTiresResponse,
} from "../types/contracts";
import type {
  OpenF1DriverEntry,
  OpenF1LapEntry,
  OpenF1PitStopEntry,
  OpenF1PositionEntry,
  OpenF1RaceControlMessage,
  OpenF1RadioEntry,
  OpenF1StintEntry,
} from "../types/providers";
import { slugify } from "../utils/slugify";

export function mapLiveFeed(
  sessionId: string,
  raceControl: OpenF1RaceControlMessage[],
): LiveFeedResponse {
  const events = raceControl.length
    ? raceControl
        .map((message, index) => normalizeRaceControlMessage(sessionId, message, index))
        .filter((event): event is LiveFeedResponse["events"][number] => event !== null)
        .sort(
          (left, right) =>
            new Date(right.timestampUtc).getTime() - new Date(left.timestampUtc).getTime(),
        )
    : sampleFeed(sessionId).events;

  if (events.length === 0) {
    return sampleFeed(sessionId);
  }

  return {
    session: {
      id: sessionId,
      status: "live",
      lap: events[0]?.lap ?? 24,
    },
    events,
  };
}

export function mapLiveTires(
  sessionId: string,
  rawStints: OpenF1StintEntry[],
  rawDrivers: OpenF1DriverEntry[],
  rawPositions: OpenF1PositionEntry[],
  rawLaps: OpenF1LapEntry[],
): LiveTiresResponse {
  if (rawStints.length === 0) {
    return sampleTires(sessionId);
  }

  const driversByNumber = buildDriversByNumber(rawDrivers);
  const latestPositionByDriver = buildLatestPositionByDriver(rawPositions);
  const latestLapByDriver = buildLatestLapByDriver(rawLaps);
  const maxKnownLap = Math.max(
    ...rawStints.flatMap((stint) => [stint.lap_start ?? 0, stint.lap_end ?? 0]),
    ...latestLapByDriver.values(),
    1,
  );

  const stintsByDriver = new Map<number, OpenF1StintEntry[]>();

  for (const stint of rawStints) {
    const driverNumber = stint.driver_number;

    if (typeof driverNumber !== "number" || driverNumber <= 0) {
      continue;
    }

    const existing = stintsByDriver.get(driverNumber) ?? [];
    existing.push(stint);
    stintsByDriver.set(driverNumber, existing);
  }

  const drivers = [...stintsByDriver.entries()]
    .map(([driverNumber, driverStints], index) =>
      normalizeDriverStintRow(
        driverNumber,
        driverStints,
        driversByNumber.get(driverNumber),
        latestPositionByDriver.get(driverNumber),
        latestLapByDriver.get(driverNumber) ?? maxKnownLap,
        index,
      ),
    )
    .filter((row): row is LiveTiresResponse["drivers"][number] => row !== null)
    .sort(
      (left, right) =>
        left.position - right.position || left.driverCode.localeCompare(right.driverCode),
    );

  if (drivers.length === 0) {
    return sampleTires(sessionId);
  }

  return {
    sessionId,
    drivers,
  };
}

export function mapLivePitStops(
  rawStops: OpenF1PitStopEntry[],
): LivePitStopsResponse {
  if (rawStops.length === 0) {
    return samplePitStops();
  }

  const normalizedStops = rawStops
    .map((stop, index) => normalizePitStop(stop, index))
    .filter((stop): stop is LivePitStopsResponse["stops"][number] => stop !== null)
    .sort(comparePitStopsForUi);

  if (normalizedStops.length === 0) {
    return samplePitStops();
  }

  const fastestStop = [...normalizedStops].sort(
    (left, right) => left.durationSeconds - right.durationSeconds,
  )[0];

  return {
    fastestStop: {
      driverCode: fastestStop.driverCode,
      lap: fastestStop.lap,
      durationSeconds: fastestStop.durationSeconds,
    },
    stops: normalizedStops,
  };
}

export function mapLiveRadio(
  sessionId: string,
  rawClips: OpenF1RadioEntry[],
): LiveRadioResponse {
  if (rawClips.length === 0) {
    return sampleRadio();
  }

  const normalizedClips = rawClips
    .map((clip, index) => normalizeRadioClip(sessionId, clip, index))
    .sort(
      (left, right) =>
        new Date(right.timestampUtc).getTime() - new Date(left.timestampUtc).getTime(),
    );

  if (normalizedClips.length === 0) {
    return sampleRadio();
  }

  return { clips: normalizedClips };
}

function normalizeEventType(message: string): string {
  const normalized = message.toUpperCase();

  if (normalized.includes("SAFETY CAR") || normalized.includes("VIRTUAL SAFETY CAR")) {
    return "safety_car";
  }

  if (
    normalized.includes("GREEN") ||
    normalized.includes("TRACK CLEAR") ||
    normalized.includes("CLEAR IN TRACK")
  ) {
    return "green_flag";
  }

  if (
    normalized.includes("PIT IN") ||
    normalized.includes("PIT OUT") ||
    normalized.includes("PIT EXIT")
  ) {
    return "pit_stop";
  }

  return "event";
}

function normalizeRadioClip(
  sessionId: string,
  clip: OpenF1RadioEntry,
  index: number,
): LiveRadioResponse["clips"][number] {
  const driverNumber = clip.driver_number ?? 0;
  const driverCode = formatDriverCode(driverNumber);
  const timestampUtc = normalizeTimestampUtc(clip.date);
  const clipId = resolveRadioClipId(sessionId, clip, index);

  return {
    id: clipId,
    driverId: resolveDriverId(driverNumber, index),
    driverCode,
    // OpenF1 team_radio records do not currently include a lap number, so we expose
    // a stable placeholder instead of guessing from the clip order.
    lap: 0,
    timestampUtc,
    title: resolveRadioTitle(driverCode, clip),
    audioUrl: clip.recording_url ?? "",
    transcript: "Transcript unavailable from OpenF1 team radio.",
  };
}

function normalizeDriverStintRow(
  driverNumber: number,
  rawStints: OpenF1StintEntry[],
  driver: OpenF1DriverEntry | undefined,
  latestPosition: number | undefined,
  latestLap: number,
  fallbackIndex: number,
): LiveTiresResponse["drivers"][number] | null {
  const normalizedStints = rawStints
    .map((stint) => normalizeStint(stint, latestLap))
    .filter((stint): stint is LiveTiresResponse["drivers"][number]["stints"][number] => stint !== null)
    .sort((left, right) => left.lapStart - right.lapStart);

  if (normalizedStints.length === 0) {
    return null;
  }

  const currentCompound = normalizedStints[normalizedStints.length - 1]?.compound ?? "MEDIUM";

  return {
    driverId: resolveDriverSlug(driver, driverNumber, fallbackIndex),
    driverCode: resolveDriverCode(driver, driverNumber),
    // Position is real when OpenF1 /position data is available; otherwise we expose a stable
    // fallback order so the iOS list still renders predictably while stint reconstruction stays usable.
    position: latestPosition ?? fallbackIndex + 1,
    currentCompound,
    stints: normalizedStints,
  };
}

function normalizeStint(
  stint: OpenF1StintEntry,
  latestLap: number,
): LiveTiresResponse["drivers"][number]["stints"][number] | null {
  const compound = normalizeCompound(stint.compound);

  if (!compound) {
    return null;
  }

  const lapStart = Math.max(stint.lap_start ?? 1, 1);
  const lapEnd = Math.max(stint.lap_end ?? latestLap, lapStart);

  return {
    compound,
    lapStart,
    lapEnd,
  };
}

function normalizePitStop(
  stop: OpenF1PitStopEntry,
  index: number,
): LivePitStopsResponse["stops"][number] | null {
  const durationSeconds = resolvePitStopDuration(stop);

  if (durationSeconds === null) {
    return null;
  }

  // OpenF1 pit records currently do not include tire compound changes, so we keep those
  // values explicitly marked as UNKNOWN until the backend joins pit data with stint data.
  const driverNumber = stop.driver_number ?? index;

  return {
    driverId: `driver-${driverNumber}`,
    driverCode: formatDriverCode(driverNumber),
    lap: stop.lap_number ?? 0,
    durationSeconds,
    fromCompound: "UNKNOWN",
    toCompound: "UNKNOWN",
  };
}

function resolvePitStopDuration(stop: OpenF1PitStopEntry): number | null {
  if (typeof stop.stop_duration === "number") {
    return stop.stop_duration;
  }

  if (typeof stop.lane_duration === "number") {
    return stop.lane_duration;
  }

  if (typeof stop.pit_duration === "number") {
    return stop.pit_duration;
  }

  return null;
}

function comparePitStopsForUi(
  left: LivePitStopsResponse["stops"][number],
  right: LivePitStopsResponse["stops"][number],
): number {
  if (left.lap !== right.lap) {
    return right.lap - left.lap;
  }

  return left.durationSeconds - right.durationSeconds;
}

function formatDriverCode(driverNumber: number): string {
  if (driverNumber <= 0) {
    return "UNKNOWN";
  }

  return `CAR ${driverNumber}`;
}

function resolveDriverCode(
  driver: OpenF1DriverEntry | undefined,
  driverNumber: number,
): string {
  const acronym = driver?.name_acronym?.trim();

  if (acronym) {
    return acronym.toUpperCase();
  }

  return formatDriverCode(driverNumber);
}

function resolveDriverSlug(
  driver: OpenF1DriverEntry | undefined,
  driverNumber: number,
  fallbackIndex: number,
): string {
  const fullName = driver?.full_name?.trim();

  if (fullName) {
    return slugify(fullName);
  }

  return resolveDriverId(driverNumber, fallbackIndex);
}

function normalizeCompound(compound?: string | null): LiveTiresResponse["drivers"][number]["currentCompound"] | null {
  const normalized = compound?.trim().toUpperCase();

  switch (normalized) {
    case "SOFT":
    case "MEDIUM":
    case "HARD":
    case "INTERMEDIATE":
    case "WET":
      return normalized;
    default:
      return null;
  }
}

function buildDriversByNumber(
  drivers: OpenF1DriverEntry[],
): Map<number, OpenF1DriverEntry> {
  const lookup = new Map<number, OpenF1DriverEntry>();

  for (const driver of drivers) {
    const driverNumber = driver.driver_number;

    if (typeof driverNumber === "number" && driverNumber > 0 && !lookup.has(driverNumber)) {
      lookup.set(driverNumber, driver);
    }
  }

  return lookup;
}

function buildLatestPositionByDriver(
  positions: OpenF1PositionEntry[],
): Map<number, number> {
  const latestByDriver = new Map<number, { position: number; timestamp: number }>();

  for (const entry of positions) {
    const driverNumber = entry.driver_number;
    const position = entry.position;

    if (
      typeof driverNumber !== "number" ||
      driverNumber <= 0 ||
      typeof position !== "number" ||
      position <= 0
    ) {
      continue;
    }

    const timestamp = new Date(entry.date ?? 0).getTime();
    const existing = latestByDriver.get(driverNumber);

    if (!existing || timestamp >= existing.timestamp) {
      latestByDriver.set(driverNumber, { position, timestamp });
    }
  }

  return new Map(
    [...latestByDriver.entries()].map(([driverNumber, value]) => [driverNumber, value.position]),
  );
}

function buildLatestLapByDriver(laps: OpenF1LapEntry[]): Map<number, number> {
  const latestLapByDriver = new Map<number, number>();

  for (const lap of laps) {
    const driverNumber = lap.driver_number;
    const lapNumber = lap.lap_number;

    if (
      typeof driverNumber !== "number" ||
      driverNumber <= 0 ||
      typeof lapNumber !== "number" ||
      lapNumber <= 0
    ) {
      continue;
    }

    latestLapByDriver.set(
      driverNumber,
      Math.max(latestLapByDriver.get(driverNumber) ?? 0, lapNumber),
    );
  }

  return latestLapByDriver;
}

function resolveDriverId(driverNumber: number, fallbackIndex: number): string {
  if (driverNumber > 0) {
    return `driver-${driverNumber}`;
  }

  return `driver-unknown-${fallbackIndex}`;
}

function resolveRadioClipId(
  sessionId: string,
  clip: OpenF1RadioEntry,
  index: number,
): string {
  if (clip.recording_url) {
    const fileName = clip.recording_url.split("/").pop()?.replace(/\.[a-z0-9]+$/i, "");

    if (fileName) {
      return `${sessionId}-${fileName}`;
    }
  }

  const driverSegment = clip.driver_number ?? "unknown";
  const timestampSegment = normalizeTimestampUtc(clip.date).replace(/[:.]/g, "-");
  return `${sessionId}-radio-${driverSegment}-${timestampSegment}-${index}`;
}

function resolveRadioTitle(driverCode: string, clip: OpenF1RadioEntry): string {
  if (clip.recording_url) {
    const fileName = clip.recording_url.split("/").pop()?.replace(/\.[a-z0-9]+$/i, "");

    if (fileName) {
      return `${driverCode} radio clip`;
    }
  }

  return `${driverCode} team radio`;
}

function normalizeTimestampUtc(date?: string): string {
  if (!date) {
    return new Date(0).toISOString();
  }

  const normalized = new Date(date);

  if (Number.isNaN(normalized.getTime())) {
    return date;
  }

  return normalized.toISOString();
}

function normalizeRaceControlMessage(
  sessionId: string,
  message: OpenF1RaceControlMessage,
  index: number,
): LiveFeedResponse["events"][number] | null {
  if (!message.message || !message.date) {
    return null;
  }

  // OpenF1 race control returns a flexible event shape with many nullable fields. We anchor
  // normalization on the guaranteed message string and enrich the subtitle from category/flag
  // metadata when present so the iOS client never needs to know OpenF1-specific field names.
  const title = formatRaceControlTitle(message);
  const details: string[] = [];

  if (message.category) {
    details.push(message.category);
  }

  if (message.flag) {
    details.push(`${message.flag} flag`);
  }

  if (message.scope && message.scope !== "Track") {
    details.push(`${message.scope} scope`);
  }

  if (typeof message.driver_number === "number") {
    details.push(`Car ${message.driver_number}`);
  }

  if (typeof message.sector === "number") {
    details.push(`Sector ${message.sector}`);
  }

  return {
    id: `${sessionId}-race-control-${index}`,
    type: normalizeEventType(`${message.category ?? ""} ${message.flag ?? ""} ${message.message}`),
    lap: message.lap_number ?? 0,
    timestampUtc: normalizeTimestampUtc(message.date),
    title,
    subtitle: details.join(" • ") || "Race control message",
  };
}

function sampleFeed(sessionId: string): LiveFeedResponse {
  return {
    session: {
      id: sessionId == "current" ? "sample-live-session" : sessionId,
      status: "live",
      lap: 18,
    },
    events: [
      {
        id: "sample-feed-001",
        type: "green_flag",
        lap: 18,
        timestampUtc: "2030-05-05T19:14:11Z",
        title: "Sample green-flag update",
        subtitle: "Displayed when live race-control data is unavailable",
      },
      {
        id: "sample-feed-002",
        type: "safety_car",
        lap: 17,
        timestampUtc: "2030-05-05T19:12:11Z",
        title: "Sample control message",
        subtitle: "OpenF1 fallback content for offline or rate-limited sessions",
      },
    ],
  };
}

function sampleTires(sessionId: string): LiveTiresResponse {
  return {
    sessionId: sessionId == "current" ? "sample-live-session" : sessionId,
    drivers: [
      {
        driverId: "sample-driver-one",
        driverCode: "S1",
        position: 1,
        currentCompound: "MEDIUM",
        stints: [
          { compound: "SOFT", lapStart: 1, lapEnd: 8 },
          { compound: "MEDIUM", lapStart: 9, lapEnd: 18 },
        ],
      },
      {
        driverId: "sample-driver-two",
        driverCode: "S2",
        position: 2,
        currentCompound: "HARD",
        stints: [
          { compound: "MEDIUM", lapStart: 1, lapEnd: 10 },
          { compound: "HARD", lapStart: 11, lapEnd: 18 },
        ],
      },
    ],
  };
}

function sentenceCase(value: string): string {
  const normalized = value.trim();

  if (normalized.length === 0) {
    return normalized;
  }

  return normalized.charAt(0).toUpperCase() + normalized.slice(1);
}

function formatRaceControlTitle(message: OpenF1RaceControlMessage): string {
  const normalizedMessage = message.message.trim();
  const combinedContext = `${message.category ?? ""} ${message.flag ?? ""} ${normalizedMessage}`.toUpperCase();

  if (combinedContext.includes("SAFETY CAR DEPLOYED")) {
    return "Safety Car deployed";
  }

  if (combinedContext.includes("SAFETY CAR IN THIS LAP")) {
    return "Safety Car in this lap";
  }

  if (combinedContext.includes("SESSION STARTED")) {
    return "Session started";
  }

  if (combinedContext.includes("SESSION FINISHED")) {
    return "Session finished";
  }

  if (combinedContext.includes("CHEQUERED FLAG")) {
    return "Chequered flag";
  }

  if (combinedContext.includes("TRACK CLEAR")) {
    return "Track clear";
  }

  if (combinedContext.includes("GREEN LIGHT - PIT EXIT OPEN")) {
    return "Pit exit open";
  }

  if (combinedContext.includes("PIT EXIT CLOSED")) {
    return "Pit exit closed";
  }

  if (combinedContext.includes("YELLOW IN TRACK SECTOR")) {
    return "Yellow flag";
  }

  if (combinedContext.includes("DOUBLE YELLOW")) {
    return "Double yellow";
  }

  return sentenceCase(normalizedMessage);
}

function samplePitStops(): LivePitStopsResponse {
  return {
    fastestStop: {
      driverCode: "S1",
      lap: 16,
      durationSeconds: 2.31,
    },
    stops: [
      {
        driverId: "sample-driver-one",
        driverCode: "S1",
        lap: 16,
        durationSeconds: 2.31,
        fromCompound: "SOFT",
        toCompound: "MEDIUM",
      },
      {
        driverId: "sample-driver-two",
        driverCode: "S2",
        lap: 12,
        durationSeconds: 2.54,
        fromCompound: "MEDIUM",
        toCompound: "HARD",
      },
    ],
  };
}

function sampleRadio(): LiveRadioResponse {
  return {
    clips: [
      {
        id: "sample-radio-001",
        driverId: "sample-driver-one",
        driverCode: "S1",
        lap: 15,
        timestampUtc: "2030-05-05T19:02:01Z",
        title: "Sample radio balance note",
        audioUrl: "sample-radio.wav",
        transcript: "Sample team-radio transcript shown when provider audio metadata is unavailable.",
      },
      {
        id: "sample-radio-002",
        driverId: "sample-driver-two",
        driverCode: "S2",
        lap: 17,
        timestampUtc: "2030-05-05T19:05:44Z",
        title: "Sample radio strategy call",
        audioUrl: "sample-radio.wav",
        transcript: "Sample fallback radio helps keep the UI stable during offline or rate-limited testing.",
      },
    ],
  };
}
