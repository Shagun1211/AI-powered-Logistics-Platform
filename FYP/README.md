# Phase 1-2 Location Foundation

This is the Week 1-2 foundation slice: a Google map with two hardcoded route points, a route line backed by the Google Directions service, a Socket.io live tracking channel, a GPS simulator, smooth marker movement, and SQLite-backed location history.

## Google Maps setup

1. Create or select a Google Cloud project.
2. Enable these APIs for the project:
   - Maps JavaScript API
   - Directions API
3. Create an API key.
4. Restrict the key before sharing or deploying it:
   - Application restriction: HTTP referrers
   - Local referrer: `http://localhost:3000/*`
   - API restriction: Maps JavaScript API and Directions API

## Local setup

```powershell
npm install
Copy-Item .env.example .env
```

Add your key to `.env`:

```text
GOOGLE_MAPS_API_KEY=your_google_maps_api_key_here
PORT=3000
LOCATION_DB_PATH=./data/location-history.sqlite
```

Run the app:

```powershell
npm run dev
```

Open `http://localhost:3000`.

In another terminal, start the simulated driver:

```powershell
npm run simulate
```

For a finite one-lap simulation:

```powershell
npm run simulate:once
```

## What is included

- `server/index.js`: Express static server, `/api/config`, `/api/locations`, location ingestion, and Socket.io broadcasting.
- `server/locationStore.js`: SQLite location history store.
- `scripts/simulate-driver.js`: Fake GPS driver that posts route points into the server.
- `public/app.js`: Google Maps loader, hardcoded markers, polyline fallback, Directions route rendering, and smooth live vehicle marker updates.
- `public/styles.css`: Responsive map plus telemetry panel.

The simulator moves `DEMO-VEHICLE-01` from Connaught Place to India Gate. The server stores every received point in SQLite and broadcasts the saved point to connected browsers.

## Useful endpoints

- `GET /api/config`: map key, route, and history metadata.
- `POST /api/drivers/:driverId/locations`: ingest one location point and broadcast it.
- `GET /api/locations?vehicleId=DEMO-VEHICLE-01&limit=50`: inspect recent stored locations.

## Simulator options

```powershell
node scripts/simulate-driver.js --server=http://localhost:3000 --vehicle=DRIVER-7 --interval=750 --laps=1
```

Use `--count=10` for a short smoke test.
[]