# BoxBox

BoxBox is an iOS-first SwiftUI Formula 1 companion app backed by a lightweight Node + TypeScript API. It combines race-weekend context from Jolpica, live race data from OpenF1, curated circuit metadata, and Supabase-backed user preferences.

## Repo Layout

- `BoxBox/`: SwiftUI iOS app
- `backend/`: Express + TypeScript API
- `BOXBOX_PRODUCT_SPEC.md`: product and architecture spec used for the build

## What Works Today

- `Home`: current or next Grand Prix, session countdown, local-time weekend schedule
- `Circuit`: curated circuit metadata, map reference, and tappable corners
- `Form`: driver picker, real-backed form payloads, favorites sync
- `Live`: feed, tires, pit stops, and radio with resilient fallback behavior
- `Preferences`: Supabase-backed favorite driver/team persistence

## Quick Start

### 1. Start the backend

```bash
cd backend
npm install
cp .env.example .env
```

Fill in `backend/.env`:

```env
NODE_ENV=development
PORT=4000
JOLPICA_BASE_URL=https://api.jolpi.ca/ergast/f1
OPENF1_BASE_URL=https://api.openf1.org/v1
BOXBOX_LIVE_SESSION_ID=
SUPABASE_URL=...
SUPABASE_SERVICE_ROLE_KEY=...
```

Then run:

```bash
npm run dev
```

### 2. Open the iOS app

Open `BoxBox.xcodeproj` in Xcode and run the `BoxBox` scheme.

The app defaults to `mock` mode unless an API base URL is configured.

## iOS Runtime Configuration

The app reads these keys from Xcode scheme environment variables, `UserDefaults`, or `Info.plist`:

- `BOXBOX_DATA_MODE`: `mock` or `api`
- `BOXBOX_API_BASE_URL`: backend URL, usually `http://127.0.0.1:4000/`
- `BOXBOX_LIVE_SESSION_ID`: optional override for a specific OpenF1 session

Recommended simulator setup:

```text
BOXBOX_DATA_MODE=api
BOXBOX_API_BASE_URL=http://127.0.0.1:4000/
```

Recommended deployed-backend setup:

```text
BOXBOX_DATA_MODE=api
BOXBOX_API_BASE_URL=https://your-boxbox-backend.up.railway.app/
```

If `BOXBOX_API_BASE_URL` is missing, the app automatically stays in mock mode so previews and offline UI work remain stable.

## Supabase Setup

Create a Supabase project and run this SQL:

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

Use the Supabase service-role key only in `backend/.env`. Do not put it in the iOS app.

## Data Sources

- `Jolpica`: season schedule, standings, race results, qualifying results
- `OpenF1`: sessions, race control, pit stops, team radio, stints
- `Supabase`: persisted user preferences
- Curated backend catalog: circuit map references and corner metadata

## Known Limitations

- `Live` is resilient but still partly derived in places, especially tires, radio metadata, and pit-stop compound history.
- `Circuit` uses curated static track metadata rather than a dynamic track-asset pipeline.
- The app has no in-app settings screen yet for switching mock/API mode; that is currently environment-driven.
- OpenF1 rate limits can still push Live segments onto cached or sample fallback paths.

## Demo Path

For the cleanest demo:

1. Start the backend with Supabase configured.
2. Run the app in API mode.
3. Verify `Home`, `Form`, and `Circuit` first.
4. Open `Live` last so the most impressive real-time surface lands at the right moment.

## More Detail

See `backend/README.md` for backend routes, data-reality notes, and local API verification commands.
