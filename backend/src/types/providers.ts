export interface JolpicaSessionDateTime {
  date: string;
  time?: string;
}

export interface JolpicaRaceScheduleItem {
  season: string;
  round: string;
  url?: string;
  raceName: string;
  Circuit: {
    circuitId: string;
    url?: string;
    circuitName: string;
    Location: {
      lat?: string;
      long?: string;
      locality: string;
      country: string;
    };
  };
  date: string;
  time?: string;
  FirstPractice?: JolpicaSessionDateTime;
  SecondPractice?: JolpicaSessionDateTime;
  ThirdPractice?: JolpicaSessionDateTime;
  Qualifying?: JolpicaSessionDateTime;
  Sprint?: JolpicaSessionDateTime;
  SprintQualifying?: JolpicaSessionDateTime;
  SprintShootout?: JolpicaSessionDateTime;
}

export interface JolpicaStandingsEntry {
  Driver: {
    driverId: string;
    givenName: string;
    familyName: string;
    code?: string;
  };
  Constructors: Array<{
    constructorId: string;
    name: string;
  }>;
  points: string;
  position: string;
}

export interface JolpicaDriverIdentity {
  driverId: string;
  permanentNumber?: string;
  code?: string;
  url?: string;
  givenName: string;
  familyName: string;
  dateOfBirth?: string;
  nationality?: string;
}

export interface JolpicaConstructorIdentity {
  constructorId: string;
  url?: string;
  name: string;
  nationality?: string;
}

export interface JolpicaRaceResultEntry {
  number?: string;
  position: string;
  positionText?: string;
  points: string;
  Driver: JolpicaDriverIdentity;
  Constructor: JolpicaConstructorIdentity;
  grid?: string;
  laps?: string;
  status: string;
}

export interface JolpicaQualifyingResultEntry {
  number?: string;
  position: string;
  Driver: JolpicaDriverIdentity;
  Constructor: JolpicaConstructorIdentity;
  Q1?: string;
  Q2?: string;
  Q3?: string;
}

export interface JolpicaRaceWithResults extends JolpicaRaceScheduleItem {
  Results: JolpicaRaceResultEntry[];
}

export interface JolpicaRaceWithQualifyingResults extends JolpicaRaceScheduleItem {
  QualifyingResults: JolpicaQualifyingResultEntry[];
}

export interface OpenF1RaceControlMessage {
  message: string;
  category?: string;
  date?: string;
  driver_number?: number | null;
  flag?: string | null;
  lap_number?: number;
  meeting_key?: number;
  qualifying_phase?: number | null;
  scope?: string;
  sector?: number | null;
  session_key?: number;
}

export interface OpenF1PitStopEntry {
  date?: string;
  driver_number?: number | null;
  lap_number?: number | null;
  lane_duration?: number | null;
  stop_duration?: number | null;
  pit_duration?: number | null;
  meeting_key?: number;
  session_key?: number;
}

export interface OpenF1RadioEntry {
  date?: string;
  driver_number?: number | null;
  meeting_key?: number;
  recording_url?: string | null;
  session_key?: number;
}

export interface OpenF1StintEntry {
  compound?: string | null;
  driver_number?: number | null;
  lap_end?: number | null;
  lap_start?: number | null;
  meeting_key?: number;
  session_key?: number;
  stint_number?: number | null;
  tyre_age_at_start?: number | null;
}

export interface OpenF1DriverEntry {
  broadcast_name?: string | null;
  driver_number?: number | null;
  first_name?: string | null;
  full_name?: string | null;
  headshot_url?: string | null;
  last_name?: string | null;
  meeting_key?: number;
  name_acronym?: string | null;
  session_key?: number;
  team_colour?: string | null;
  team_name?: string | null;
}

export interface OpenF1PositionEntry {
  date?: string;
  driver_number?: number | null;
  meeting_key?: number;
  position?: number | null;
  session_key?: number;
}

export interface OpenF1LapEntry {
  date_start?: string;
  driver_number?: number | null;
  lap_number?: number | null;
  meeting_key?: number;
  session_key?: number;
}

export interface OpenF1SessionEntry {
  session_key?: number;
  session_type?: string | null;
  session_name?: string | null;
  date_start?: string;
  date_end?: string;
  meeting_key?: number;
  circuit_key?: number;
  circuit_short_name?: string | null;
  country_key?: number;
  country_code?: string | null;
  country_name?: string | null;
  location?: string | null;
  gmt_offset?: string | null;
  year?: number;
}
