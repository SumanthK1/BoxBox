1. Product definition

Working name: BoxBox

One-line pitch:
An iOS F1 companion app that helps users follow a race weekend with local schedules, circuit guides, recent driver form, and a live race command center showing race events, tire stints, pit stops, and team radio.

MVP v1 scope

- Home tab with race weekend schedule
- Circuit tab with track map and corners
- Form tab with recent driver results + recent qualifying results
- Live tab with:
    - event feed
    - tire compounds / stint timeline
    - pit stops
    - radio highlights with audio playback

Out of scope for MVP
- fantasy/predictions
- login/auth
- push notifications
- offline full archive
- advanced telemetry charts
- social features
- multi-platform app
                    
2. Product goals

Primary user jobs
- Know when the next session is in local time
- Understand the current circuit quickly
- Check which drivers are in form before a session
- Follow race incidents and strategy live without opening five different sources
- Hear or replay important radio moments in one place

Success criteria for MVP
- User can open app and identify next session in under 3 seconds
- User can view a circuit map and tap corners for details
- User can compare a driver’s last 5 race and qualifying results
- During a live session, user sees recent event feed, current tire stints, pit stop summary, and radio clips
- UI feels clean enough for race-day “second screen” use
                    
3. Technical architecture
Client
- SwiftUI iOS app
- MVVM
- URLSession for backend calls
- AVPlayer for radio playback
- Map-style interactive SVG/image overlay for circuit screen
- local persistence for favorites/preferences using UserDefaults initially

Backend
- lightweight API layer
- normalizes OpenF1 + Jolpica into one app-friendly schema
- fetches live data from OpenF1
- fetches schedule/results/history from Jolpica
- writes normalized data into Supabase
- app reads mostly from your backend/Supabase, not raw third-party APIs directly

Database
- Supabase Postgres
- Realtime optional for live event updates
- Storage for track SVGs / static assets / maybe cached radio metadata artwork

Supabase documents that each project includes a full Postgres database and realtime capabilities, and its Realtime features can subscribe to database changes; for larger scale and security, Supabase recommends Broadcast over basic Postgres-changes subscriptions, but for an MVP the simpler database-change path is acceptable.

4. Recommended repo structure
Use a 2-repo setup or one monorepo with two top-level folders.

pitwall/
  ios-app/
    PitWall/
      App/
      Core/
      Features/
        Home/
        Circuit/
        Form/
        Live/
      Models/
      Services/
      Components/
      Resources/
  backend/
    src/
      routes/
      services/
      providers/
        openf1/
        jolpica/
      jobs/
      mappers/
      db/
    package.json
                                                                                                                                                                    
5. SwiftUI app architecture

Use feature-first MVVM.

Features/
  Home/
    HomeView.swift
    HomeViewModel.swift
    HomeModels.swift
  Circuit/
    CircuitView.swift
    CircuitViewModel.swift
    CircuitModels.swift
  Form/
    FormView.swift
    FormViewModel.swift
    FormModels.swift
  Live/
    LiveView.swift
    LiveViewModel.swift
    LiveModels.swift
    Components/
      EventFeedView.swift
      TireStrategyView.swift
      PitStopsView.swift
      RadioHighlightsView.swift

Shared layers

Core/
  Networking/
    APIClient.swift
    Endpoints.swift
  Persistence/
    UserPreferencesStore.swift
  Audio/
    AudioPlayerManager.swift
  DesignSystem/
    Colors.swift
    Typography.swift
    Cards.swift

Services/
  HomeService.swift
  CircuitService.swift
  FormService.swift
  LiveService.swift
6. Screen-by-screen product spec
A. App shell
Navigation

Use TabView with 4 tabs:

Home
Circuit
Form
Live
Global state
selected season
selected weekend / session
favorite driver
favorite team
live session status
timezone/localized time formatting
B. Home tab
Purpose

Show the current or next Grand Prix and all session times in the user’s local timezone.

UI sections
- Hero card
- GP name
- circuit name
- country
- countdown to next session
- current weekend status: upcoming / live / completed
Weekend schedule
- FP1
- FP2
- FP3
- Qualifying
- Race
- Sprint weekend sessions if applicable
- each shown in local device time
Quick actions
- Open circuit guide
- View live session
- View driver form
- Favorite card
- favorite driver and team shortcuts
States
- loading
- no network
- no upcoming race found
- sprint weekend variant

Backend response needed
{
  "grandPrix": {
    "id": "2026-japanese-grand-prix",
    "name": "Japanese Grand Prix",
    "circuitName": "Suzuka Circuit",
    "country": "Japan",
    "round": 4
  },
  "nextSession": {
    "id": "2026-japanese-grand-prix-qualifying",
    "name": "Qualifying",
    "startTimeUtc": "2026-04-05T06:00:00Z",
    "endTimeUtc": "2026-04-05T07:00:00Z",
    "status": "upcoming"
  },
  "sessions": [...]
}
C. Circuit tab
Purpose

Teach the user the track fast.

UI sections
- Circuit header
- circuit name
- location
- lap length
- laps
- race distance
- DRS zones count
- quick blurb
Track map
- static SVG or image
- tappable numbered corner hotspots layered on top
Corner detail drawer/card
- corner name/number
- short description
- overtaking likelihood
- notable braking zone / high-speed / technical
Track insights
t- ire degradation profile
- overtaking spots
- safety car probability placeholder if you want later
- sector characteristics

Interaction
- tap a corner marker to highlight it
- pinch-to-zoom optional later, not required for MVP
- horizontal card carousel for corners also acceptable

Data approach

For MVP, do static SVG/image files and a corner metadata JSON file you own. This is faster and cleaner than trying to dynamically generate maps.

Backend response needed
{
  "circuit": {
    "id": "suzuka",
    "name": "Suzuka Circuit",
    "location": "Suzuka, Japan",
    "lapLengthKm": 5.807,
    "raceLaps": 53,
    "raceDistanceKm": 307.471,
    "drsZones": 1,
    "trackMapAssetUrl": "https://.../suzuka.svg"
  },
  "corners": [
    {
      "id": "suzuka-t1",
      "number": 1,
      "name": "Turn 1",
      "x": 0.61,
      "y": 0.22,
      "type": "high-speed",
      "description": "Fast sweeping entry that begins the Esses flow.",
      "overtakeRating": 2
    }
  ]
}
D. Form tab
Purpose

Show recent race and qualifying form clearly.

UI sections
Driver selector
- horizontal chips or searchable picker
- favorites shown first
Driver summary card
- driver name
- team
- current points
- season standing
- teammate
Last 5 race results
- finishing position
- GP abbreviation
- points scored
- DNF indicator
Last 5 qualifying results
- quali position
- GP abbreviation
- Q3/Q2/Q1 indicator optional
Form insights
- average race finish in last 5
- average quali in last 5
- gained/lost positions trend
MVP note

Do not over-chart this at first. A clean card/list layout is enough.

Backend response needed
{
  "driver": {
    "id": "max_verstappen",
    "name": "Max Verstappen",
    "team": "Red Bull Racing",
    "points": 62,
    "standing": 2
  },
  "recentRaceResults": [
    {
      "grandPrix": "Australia",
      "position": 1,
      "points": 25,
      "status": "Finished"
    }
  ],
  "recentQualifyingResults": [
    {
      "grandPrix": "Australia",
      "position": 2,
      "session": "Q3"
    }
  ],
  "insights": {
    "avgRaceFinishLast5": 2.2,
    "avgQualiLast5": 2.6,
    "avgPositionsGained": 1.4
  }
}
E. Live tab
Purpose

This is the core differentiator. It should feel like a race-day command center.

Layout

Use segmented control or sub-tabs inside Live:

- Feed
- Tires
- Pit Stops
- Radio

This is cleaner than one giant scrolling page.

E1. Feed
Shows
- race control messages
- overtakes if derivable later
- incidents
- yellow flag / VSC / safety car
- pit in / pit out summary events
- session status events
Sort

Reverse chronological, newest first.

Feed item examples
- “Lap 23 — Safety Car deployed”
- “Lap 24 — Hamilton pits for Medium”
- “Lap 31 — Track clear, green flag”
Data source

OpenF1 race control + derived events from timing/pit/radio context. OpenF1 explicitly lists race control among supported data types and positions itself for real-time and historical F1 data access.

Response needed
{
  "session": {
    "id": "2026-japanese-grand-prix-race",
    "status": "live",
    "lap": 24
  },
  "events": [
    {
      "id": "evt_123",
      "type": "safety_car",
      "lap": 23,
      "timestampUtc": "2026-04-05T07:12:11Z",
      "title": "Safety Car deployed",
      "subtitle": "Incident in Sector 2"
    }
  ]
}
E2. Tires
MVP detail level

Shows
- driver row
- current compound
- stint history
- lap span per stint
- optional age of current tires
UI

A vertical list of drivers, each with:

- driver abbreviation
- current position
- small colored compound badge
- horizontal bar segments labeled S / M / H / I / W
Data source

OpenF1 timing/tire-related session data, normalized by backend into stints.

Response needed
{
  "sessionId": "2026-japanese-grand-prix-race",
  "drivers": [
    {
      "driverId": "norris",
      "driverCode": "NOR",
      "position": 1,
      "currentCompound": "MEDIUM",
      "stints": [
        { "compound": "SOFT", "lapStart": 1, "lapEnd": 14 },
        { "compound": "MEDIUM", "lapStart": 15, "lapEnd": 38 }
      ]
    }
  ]
}
E3. Pit Stops
Shows
- pit stop list by driver
- stop lap
- duration
- compound switched to
- fastest stop highlight

UI
Card list:
- driver
- lap
- stop time
- from -> to compound
Nice extra
- Top card: “Fastest stop: McLaren, 2.18s”

Data source

OpenF1 pit stop data. OpenF1 states it provides pit stop data among its supported live and historical datasets.

Response needed
{
  "fastestStop": {
    "driverCode": "NOR",
    "lap": 22,
    "durationSeconds": 2.18
  },
  "stops": [
    {
      "driverId": "norris",
      "driverCode": "NOR",
      "lap": 22,
      "durationSeconds": 2.18,
      "fromCompound": "SOFT",
      "toCompound": "MEDIUM"
    }
  ]
}
E4. Radio
MVP scope

Shows
- radio clip list
- driver
- lap / timestamp
- short transcript or label if available
- play/pause control
                                
UI
List of audio cards with:
- driver code/team
- lap
- clip title
- play button
- waveform placeholder optional
Audio
Use AVPlayer
- one active clip at a time
- background audio optional later
- no clip download requirement in MVP
Data source

OpenF1 includes team radio data.

Response needed
{
  "clips": [
    {
      "id": "radio_001",
      "driverId": "hamilton",
      "driverCode": "HAM",
      "lap": 18,
      "timestampUtc": "2026-04-05T07:02:01Z",
      "title": "Hamilton on front tire temps",
      "audioUrl": "https://...",
      "transcript": "Front tires are gone."
    }
  ]
}
7. Backend schema

This is the MVP schema to use in Supabase.

create table seasons (
  id uuid primary key default gen_random_uuid(),
  year int not null unique
);

create table teams (
  id uuid primary key default gen_random_uuid(),
  external_id text unique,
  name text not null,
  short_name text,
  color_hex text
);

create table drivers (
  id uuid primary key default gen_random_uuid(),
  external_id text unique,
  first_name text not null,
  last_name text not null,
  code text,
  number int,
  nationality text,
  team_id uuid references teams(id)
);

create table circuits (
  id uuid primary key default gen_random_uuid(),
  external_id text unique,
  name text not null,
  location text,
  country text,
  lap_length_km numeric,
  race_laps int,
  race_distance_km numeric,
  drs_zones int,
  track_map_asset_url text
);

create table circuit_corners (
  id uuid primary key default gen_random_uuid(),
  circuit_id uuid references circuits(id) on delete cascade,
  corner_number int,
  name text,
  x numeric not null,
  y numeric not null,
  corner_type text,
  description text,
  overtake_rating int
);

create table grand_prix_weekends (
  id uuid primary key default gen_random_uuid(),
  season_id uuid references seasons(id),
  round int not null,
  name text not null,
  country text,
  circuit_id uuid references circuits(id),
  start_date date,
  end_date date,
  unique (season_id, round)
);

create table sessions (
  id uuid primary key default gen_random_uuid(),
  external_id text unique,
  weekend_id uuid references grand_prix_weekends(id) on delete cascade,
  name text not null,
  session_type text not null, -- fp1, fp2, fp3, sprint_shootout, sprint, qualifying, race
  start_time_utc timestamptz not null,
  end_time_utc timestamptz,
  status text default 'scheduled'
);

create table driver_results (
  id uuid primary key default gen_random_uuid(),
  session_id uuid references sessions(id) on delete cascade,
  driver_id uuid references drivers(id),
  team_id uuid references teams(id),
  position int,
  points numeric,
  status text,
  grid_position int,
  positions_gained int
);

create table live_events (
  id uuid primary key default gen_random_uuid(),
  session_id uuid references sessions(id) on delete cascade,
  external_id text unique,
  event_type text not null,
  lap int,
  timestamp_utc timestamptz not null,
  title text not null,
  subtitle text,
  payload jsonb default '{}'::jsonb
);

create table tire_stints (
  id uuid primary key default gen_random_uuid(),
  session_id uuid references sessions(id) on delete cascade,
  driver_id uuid references drivers(id),
  stint_number int,
  compound text not null,
  lap_start int not null,
  lap_end int,
  is_current boolean default false
);

create table pit_stops (
  id uuid primary key default gen_random_uuid(),
  session_id uuid references sessions(id) on delete cascade,
  driver_id uuid references drivers(id),
  lap int not null,
  duration_seconds numeric,
  from_compound text,
  to_compound text,
  timestamp_utc timestamptz
);

create table radio_clips (
  id uuid primary key default gen_random_uuid(),
  session_id uuid references sessions(id) on delete cascade,
  driver_id uuid references drivers(id),
  external_id text unique,
  lap int,
  timestamp_utc timestamptz,
  title text,
  transcript text,
  audio_url text not null
);

create table user_preferences (
  id uuid primary key default gen_random_uuid(),
  device_install_id text unique not null,
  favorite_driver_id uuid references drivers(id),
  favorite_team_id uuid references teams(id),
  preferred_timezone text,
  created_at timestamptz default now(),
  updated_at timestamptz default now()
);

8. API mapping

Use Jolpica for:
- season schedule
- race weekends
- session dates/times
- driver standings
- race results
- qualifying results

Use OpenF1 for:
- session live status
- race control feed
- pit stops
- team radio
- timing-derived stint data

That split aligns with how the two services present themselves: Jolpica is the Ergast-compatible historical/results layer, while OpenF1 focuses on live and historical operational race data like telemetry, race control, lap times, and team radio.

Internal backend endpoints your iOS app should call
                
GET /api/home/current-weekend
GET /api/weekends/:weekendId/circuit
GET /api/drivers/:driverId/form
GET /api/live/:sessionId/feed
GET /api/live/:sessionId/tires
GET /api/live/:sessionId/pit-stops
GET /api/live/:sessionId/radio
GET /api/preferences/:deviceInstallId
POST /api/preferences
Recommended provider mapping
GET /api/home/current-weekend
  -> Jolpica schedule endpoint(s)
  -> backend computes next session and local-ready payload

GET /api/drivers/:driverId/form
  -> Jolpica recent race results
  -> Jolpica recent qualifying results
  -> backend calculates averages and trends

GET /api/live/:sessionId/feed
  -> OpenF1 race control
  -> OpenF1 session/timing context
  -> backend derives normalized event cards

GET /api/live/:sessionId/tires
  -> OpenF1 stint/tire-related data
  -> backend groups by driver and compound

GET /api/live/:sessionId/pit-stops
  -> OpenF1 pit stops
  -> backend enriches with compounds and fastest stop

GET /api/live/:sessionId/radio
  -> OpenF1 team radio
  -> backend normalizes metadata and audio URLs
                
9. Backend jobs and data flow
A. Nightly sync job

Purpose:
- sync season schedule
- sync drivers, teams, circuits
- sync completed session results
- prewarm upcoming weekend data
                
B. Live polling job
Runs only during active session windows.

Purpose:
- poll OpenF1 every few seconds
- write new live events
- update tire stints
- update pit stops
- write new radio clips

Because OpenF1 real-time is available through supporter access, your backend should assume that live polling is a privileged server-side operation rather than something the client does directly.

C. Live normalization rules

Examples:
- race control message “SAFETY CAR DEPLOYED” -> event_type = safety_car
- pit stop insertion -> also create feed event “Driver pits for Medium”
- radio clip insertion -> radio tab only, optionally also feed if important later
                
10. Recommended build order
Phase 1 — App shell + mocks

Build this first.
- TabView shell
- app theme
- core models
- mock JSON files
- mock services
- empty/loading/error components
                
Phase 2 — Home
- current weekend card
- next session countdown
- weekend schedule list
- local time formatting
Phase 3 — Circuit
- static track asset rendering
- hotspot overlay system
- corner detail cards
Phase 4 — Form
- driver selector
- race/quali result cards
- form insight calculations
Phase 5 — Live UI with mock data
- segmented Live tab
- feed list
- tire timeline rows
- pit stop list
- radio list
- AVPlayer audio playback
Phase 6 — Backend
- lightweight Node backend
- Jolpica integration
- OpenF1 integration
- normalized endpoints
- Supabase schema and migrations
Phase 7 — Real data hookup
- swap mock services for real services
- keep mock fallback path for previews/tests
Phase 8 — polish
- dark mode polish
- loading transitions
- skeleton states
- edge cases for sprint weekends
- network failure handling
                
11. Backend implementation spec

- Node + TypeScript
- Express or Fastify
- Supabase JS client
- cron jobs or serverless scheduled jobs
                
Backend modules
providers/
  jolpicaProvider.ts
  openF1Provider.ts

mappers/
  weekendMapper.ts
  circuitMapper.ts
  formMapper.ts
  liveMapper.ts

services/
  homeService.ts
  circuitService.ts
  formService.ts
  liveService.ts
  syncService.ts
                
Important backend rule
Never expose raw provider responses directly to the iOS client. Always normalize them.

That way:
- your app models stay stable
- you can swap providers later
- you can cache aggressively
- your UI stays clean
                
12. Key SwiftUI components to build
GrandPrixHeroCard
SessionCountdownView
WeekendScheduleRow
TrackMapView
CornerMarkerView
CornerDetailCard
DriverPickerView
DriverSummaryCard
RecentResultRow
InsightPill
LiveSegmentedHeader
EventFeedRow
TireTimelineRow
CompoundBadge
PitStopRow
FastestPitStopCard
RadioClipRow
AudioPlayerBar
LoadingStateView
ErrorStateView
EmptyStateView
                
13. Important product decisions already made
- native iOS only
- SwiftUI
- true live support targeted
- hybrid backend
- static circuit maps with tappable corner overlays
- tire timeline rows, not just current compounds
- race + qualifying form
- radio playback included
- local preferences only
- polished demo quality, not just rough prototype
                
14. Risks and mitigation
Risk: live API instability or rate limits

Mitigation:
- poll server-side only
- cache aggressively
s- how “last updated” timestamp in Live tab
                
Risk: circuit map asset work takes too long

Mitigation:
- ship first with 3–5 circuits if needed
- use simple SVG/image plus JSON hotspots
                
Risk: live screen becomes cluttered

Mitigation:

- segmented layout inside Live tab
- strict visual hierarchy
                
Risk: radio playback edge cases

Mitigation:

- one active player globally
- no advanced queueing in MVP
