export interface GrandPrixDto {
  id: string;
  name: string;
  circuitName: string;
  country: string;
  round: number;
}

export interface SessionDto {
  id: string;
  name: string;
  startTimeUtc: string;
  endTimeUtc?: string;
  status: "upcoming" | "live" | "completed" | "scheduled";
  sessionType: string;
}

export interface HomeCurrentWeekendResponse {
  grandPrix: GrandPrixDto;
  nextSession: SessionDto;
  sessions: SessionDto[];
}

export interface CircuitDto {
  id: string;
  name: string;
  location: string;
  lapLengthKm: number;
  raceLaps: number;
  raceDistanceKm: number;
  drsZones: number;
  trackMapAssetUrl: string;
}

export interface CircuitCornerDto {
  id: string;
  number: number;
  name: string;
  x: number;
  y: number;
  type: string;
  description: string;
  overtakeRating: number;
}

export interface CircuitResponse {
  circuit: CircuitDto;
  corners: CircuitCornerDto[];
}

export interface DriverSummaryDto {
  id: string;
  name: string;
  team: string;
  points: number;
  standing: number;
  teammate: string;
}

export interface DriverOptionDto {
  id: string;
  name: string;
  code: string;
  team: string;
}

export interface RaceResultDto {
  grandPrix: string;
  position: number;
  points: number;
  status: string;
}

export interface QualifyingResultDto {
  grandPrix: string;
  position: number;
  session: string;
}

export interface FormInsightsDto {
  avgRaceFinishLast5: number;
  avgQualiLast5: number;
  avgPositionsGained: number;
}

export interface DriverFormResponse {
  driver: DriverSummaryDto;
  recentRaceResults: RaceResultDto[];
  recentQualifyingResults: QualifyingResultDto[];
  insights: FormInsightsDto;
}

export interface LiveSessionDto {
  id: string;
  status: "upcoming" | "live" | "completed" | "scheduled";
  lap: number;
}

export interface LiveEventDto {
  id: string;
  type: string;
  lap: number;
  timestampUtc: string;
  title: string;
  subtitle: string;
}

export interface LiveFeedResponse {
  session: LiveSessionDto;
  events: LiveEventDto[];
}

export interface StintDto {
  compound: string;
  lapStart: number;
  lapEnd: number;
}

export interface DriverTireRowDto {
  driverId: string;
  driverCode: string;
  position: number;
  currentCompound: string;
  stints: StintDto[];
}

export interface LiveTiresResponse {
  sessionId: string;
  drivers: DriverTireRowDto[];
}

export interface FastestPitStopDto {
  driverCode: string;
  lap: number;
  durationSeconds: number;
}

export interface PitStopDto {
  driverId: string;
  driverCode: string;
  lap: number;
  durationSeconds: number;
  fromCompound: string;
  toCompound: string;
}

export interface LivePitStopsResponse {
  fastestStop: FastestPitStopDto;
  stops: PitStopDto[];
}

export interface RadioClipDto {
  id: string;
  driverId: string;
  driverCode: string;
  lap: number;
  timestampUtc: string;
  title: string;
  audioUrl: string;
  transcript: string;
}

export interface LiveRadioResponse {
  clips: RadioClipDto[];
}

export interface UserPreferencesDto {
  deviceInstallId: string;
  favoriteDriverId?: string;
  favoriteTeamId?: string;
  preferredTimezone?: string;
}
