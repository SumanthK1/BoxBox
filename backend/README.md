# BoxBox Backend

Lightweight Node + TypeScript backend that normalizes Jolpica and OpenF1 into stable app-facing endpoints for the BoxBox iOS client.

## Local Setup

1. Install dependencies:

```bash
npm install
```

2. Copy the environment template:

```bash
cp .env.example .env
```

3. Start the backend in watch mode:

```bash
npm run dev
```

4. The server runs on `http://localhost:4000` by default.

Health check:

```bash
curl http://localhost:4000/health
```

## Environment Variables

- `NODE_ENV`: runtime environment, usually `development` locally.
- `PORT`: server port. Railway injects this automatically in production.
- `JOLPICA_BASE_URL`: Jolpica base URL.
- `OPENF1_BASE_URL`: OpenF1 base URL.
- `BOXBOX_LIVE_SESSION_ID`: optional manual session override for debugging a specific OpenF1 session.
- `CORS_ALLOWED_ORIGINS`: optional comma-separated browser origins allowed in production, for example `https://boxbox-web.example.com,https://staging-boxbox.example.com`
- `SUPABASE_URL`: Supabase project URL.
- `SUPABASE_SERVICE_ROLE_KEY`: backend-only service-role key for preferences persistence.

If Supabase variables are not configured, the backend still runs. Preferences fall back to in-memory storage so local development is not blocked.

Example `.env`:

```env
NODE_ENV=development
PORT=4000
JOLPICA_BASE_URL=https://api.jolpi.ca/ergast/f1
OPENF1_BASE_URL=https://api.openf1.org/v1
BOXBOX_LIVE_SESSION_ID=
CORS_ALLOWED_ORIGINS=http://localhost:3000,http://127.0.0.1:3000,http://localhost:5173,http://127.0.0.1:5173
SUPABASE_URL=https://your-project.supabase.co
SUPABASE_SERVICE_ROLE_KEY=your-service-role-key
```

## Production Runtime Notes

- The server listens on `process.env.PORT`, so Railway can assign the runtime port automatically.
- Production startup uses the compiled entrypoint: `npm run build` then `npm run start`, which runs `node dist/server.js`.
- Startup logs include the environment, provider base URLs, Supabase readiness, live-session override status, and CORS mode.
- Request logs include request id, method, path, status code, and duration so deployed debugging stays lightweight.
- `/health` returns a small readiness payload with `environment`, `timestamp`, and `uptimeSeconds`.

## CORS Behavior

- Native iOS app requests do not require browser CORS headers, so requests without an `Origin` header are always allowed.
- In local development, common localhost web origins are allowed automatically for browser testing.
- In production, browser origins should be explicitly configured with `CORS_ALLOWED_ORIGINS`.
- If `CORS_ALLOWED_ORIGINS` is empty in production, browser cross-origin requests are denied while native app and server-to-server requests still work.

## Railway Deployment Checklist

1. Connect the GitHub repo to Railway and create a service from the `backend/` subdirectory.
2. Confirm Railway uses the backend root directory, not the repo root.
3. Set the build command to `npm run build`.
4. Set the start command to `npm run start`.
5. Add these Railway environment variables:
   - `JOLPICA_BASE_URL=https://api.jolpi.ca/ergast/f1`
   - `OPENF1_BASE_URL=https://api.openf1.org/v1`
   - `SUPABASE_URL=...`
   - `SUPABASE_SERVICE_ROLE_KEY=...`
   - `BOXBOX_LIVE_SESSION_ID=current` if you want a manual override
   - `CORS_ALLOWED_ORIGINS=...` for any browser clients you want to allow
6. Do not set a fixed production port. Railway injects `PORT` automatically.
7. Deploy and verify:
   - `GET /health`
   - `GET /api/home/current-weekend`
   - `GET /api/drivers/max_verstappen/form`
   - `GET /api/live/current/feed`
8. Update the iOS app’s `BOXBOX_API_BASE_URL` to the Railway service URL and keep `BOXBOX_DATA_MODE=api`.

## Railway Environment Variables

- `JOLPICA_BASE_URL`
- `OPENF1_BASE_URL`
- `SUPABASE_URL`
- `SUPABASE_SERVICE_ROLE_KEY`
- `BOXBOX_LIVE_SESSION_ID` (optional override)

Recommended production additions:

- `NODE_ENV=production`
- `CORS_ALLOWED_ORIGINS=<comma-separated browser origins>`

## Supabase Setup

Minimum required table:

```sql
create table if not exists public.user_preferences (
  device_install_id text primary key,
  favorite_driver_id text,
  favorite_team_id text,
  preferred_timezone text,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.set_updated_at()
returns trigger
language plpgsql
as $$
begin
  new.updated_at = now();
  return new;
end;
$$;

drop trigger if exists user_preferences_set_updated_at on public.user_preferences;

create trigger user_preferences_set_updated_at
before update on public.user_preferences
for each row
execute function public.set_updated_at();
```

Preferences endpoints:

- `GET /api/preferences/:deviceInstallId`
- `POST /api/preferences`

## iOS App Configuration

The iOS app supports both mock mode and API mode.

Runtime keys:

- `BOXBOX_DATA_MODE`: `mock` or `api`
- `BOXBOX_API_BASE_URL`: backend base URL, for example `http://localhost:4000/`
- `BOXBOX_LIVE_SESSION_ID`: optional manual OpenF1 session key override for local debugging

These values can be supplied through:

- process environment
- `UserDefaults`
- app `Info.plist` values with the same keys

For simulator local development on Apple Silicon, a typical base URL is:

```text
http://127.0.0.1:4000/
```

For a deployed Railway backend, use the Railway HTTPS domain instead:

```text
https://your-boxbox-backend.up.railway.app/
```

You can switch cleanly between:

- `BOXBOX_DATA_MODE=mock` for previews and offline UI work
- `BOXBOX_DATA_MODE=api` with `BOXBOX_API_BASE_URL=http://127.0.0.1:4000/` for local backend work
- `BOXBOX_DATA_MODE=api` with `BOXBOX_API_BASE_URL=https://your-boxbox-backend.up.railway.app/` for deployed backend testing

The backend now supports automatic live session discovery. It can:

- use `current`, `latest`, `auto`, or `live` as a session identifier
- map app-style session ids like `2026-miami-grand-prix-race` to the correct OpenF1 `session_key`
- fall back to `BOXBOX_LIVE_SESSION_ID` when you want to force a specific session locally

## API Behavior

- All route errors use a shared JSON error shape:

```json
{
  "error": {
    "code": "NOT_FOUND",
    "message": "API route not found."
  },
  "message": "API route not found.",
  "requestId": "..."
}
```

- Every request gets an `x-request-id` header.
- Requests are logged with method, path, status code, and duration.
- `/health` returns a lightweight readiness payload for local debugging.

Useful local checks:

```bash
curl http://localhost:4000/health
curl http://localhost:4000/api/home/current-weekend
curl http://localhost:4000/api/drivers
curl http://localhost:4000/api/drivers/max_verstappen/form
curl http://localhost:4000/api/live/current/feed
```

## Data Reality Matrix

Use this section as the quick audit for what is fully real, partially derived, or fallback-only in BoxBox today.

### Fully Real or Real-Backed

- `GET /api/home/current-weekend`
  - real source: Jolpica current-season schedule
  - derived fields: session end times and live/upcoming/completed status
  - fallback: sample weekend only if Jolpica fails completely

- `GET /api/drivers`
  - real source: Jolpica current driver standings
  - derived fields: driver code when Jolpica omits it
  - fallback: backend returns an empty list so the iOS app can fall back to its bundled picker catalog

- `GET /api/drivers/:driverId/form`
  - real source: Jolpica standings, race results, and qualifying results
  - derived fields: averages, teammate resolution, Grand Prix labels
  - fallback: sample driver form only if Jolpica data is unavailable or unusable

- `GET /api/weekends/:weekendId/circuit`
  - real source: current Jolpica weekend identifier matching
  - curated static data: circuit metadata, map asset paths, and corner hotspots from the backend catalog
  - fallback: none beyond the curated catalog; missing catalog coverage returns `404`

- `GET /api/preferences/:deviceInstallId` and `POST /api/preferences`
  - real source: Supabase `user_preferences`
  - fallback: in-memory only when Supabase is not configured locally

### Semi-Real / Derived

- `GET /api/live/:sessionId/feed`
  - real source: OpenF1 race control
  - derived fields: event type normalization and session header status/lap shaping
  - fallback chain: cached normalized response, then sample feed

- `GET /api/live/:sessionId/pit-stops`
  - real source: OpenF1 pit data
  - derived fields: fastest-stop selection, stable UI ordering, placeholder compounds where OpenF1 is incomplete
  - fallback chain: cached normalized response, then sample pit stops

- `GET /api/live/:sessionId/radio`
  - real source: OpenF1 team radio clips
  - derived fields: clip titles, placeholder transcript text, no guessed lap number
  - fallback chain: cached normalized response, then sample radio clips

- `GET /api/live/:sessionId/tires`
  - real source: OpenF1 stints
  - derived fields: current compound, open-stint lap closure, stable position ordering, fallback driver labels when metadata is missing
  - fallback chain: cached normalized response, then sample tire strategy

### iOS Fallback Notes

- In API mode, the Form driver picker now requests `GET /api/drivers`.
- If that lightweight endpoint fails, the iOS app falls back to bundled `drivers.json` so the Form tab remains usable while the real form payload still comes from the backend.
- Mock mode remains the default for previews and fully offline UI work.

## Current Persistence / Real Data Status

- Home, Circuit, Form, and Live endpoints are normalized backend endpoints intended for the iOS client.
- Preferences persist to Supabase when credentials are configured.
- Preferences fall back to in-memory storage only when Supabase is intentionally absent in local development.
- Automatic OpenF1 session discovery is enabled, including support for `current`, `latest`, `auto`, and app-style session ids.
- Supabase-backed caching beyond user preferences is not implemented yet.

## Known Limitations

- OpenF1 rate limits can still push Live endpoints onto cached or sample fallback paths.
- Circuit guides depend on curated catalog coverage; unknown weekends correctly return `404`.
- Home session end times are estimated because Jolpica provides start times but not official end timestamps.
- Team radio transcripts and some tire/pit metadata remain derived or placeholder when OpenF1 omits those fields.

## Manual Setup Still Required

- Railway deployment itself must be created in the Railway dashboard or CLI.
- Railway service variables must be entered manually and kept out of git.
- Supabase table creation and access policy decisions are still external setup steps.
- The iOS app still expects environment values, `UserDefaults`, or `Info.plist` keys for choosing mock vs local vs deployed backend mode.

## Useful Commands

```bash
npm run dev
npm run typecheck
npm run build
npm run start
```
