const DEFAULT_SERVER_URL = "http://localhost:3000";
const DEFAULT_VEHICLE_ID = "DEMO-VEHICLE-01";

const options = parseArgs(process.argv.slice(2));

run().catch((error) => {
  console.error(error.message);
  process.exitCode = 1;
});

async function run() {
  const config = await fetchJson(`${options.serverUrl}/api/config`);
  const route = config.route;
  const path = densifyPath(route.simulationPath || [
    route.origin.position,
    route.destination.position
  ]);

  if (path.length < 2) {
    throw new Error("Simulation route must contain at least two GPS points.");
  }

  console.log(
    `Simulating ${options.vehicleId} on ${route.id} through ${options.serverUrl}`
  );

  if (options.pauseAtStep !== null) {
    console.log(
      `Will pause for ${options.pauseDurationMs / 1000}s at step ${options.pauseAtStep} (simulates GPS loss)`
    );
  }

  let sequence = 0;
  let lap = 0;

  while (lap < options.laps && sequence < options.count) {
    for (let index = 0; index < path.length && sequence < options.count; index += 1) {
      // ── Pause simulation (GPS loss test) ────────────────────────
      if (options.pauseAtStep !== null && sequence === options.pauseAtStep) {
        console.log(
          `\n⏸  PAUSING at step ${sequence} for ${options.pauseDurationMs / 1000}s (simulating GPS signal loss)…`
        );
        await wait(options.pauseDurationMs);
        console.log(`▶  RESUMING transmission\n`);
      }

      const current = path[index];
      const next = path[index + 1] || path[index];

      let position = { lat: current.lat, lng: current.lng };
      if (options.offRoute) {
        position = jitterOffRoute(position, sequence, options.offRouteAfter);
      }

      const location = {
        routeId: route.id,
        vehicleId: options.vehicleId,
        bookingId: options.bookingId,
        lat: Number(position.lat.toFixed(6)),
        lng: Number(position.lng.toFixed(6)),
        heading: Number(calculateHeading(current, next).toFixed(0)),
        speedKph: buildSpeed(sequence),
        sequence,
        source: "simulator",
        emittedAt: new Date().toISOString()
      };

      const result = await postJson(
        `${options.serverUrl}/api/drivers/${encodeURIComponent(
          options.vehicleId
        )}/locations`,
        location
      );

      const tag = options.offRoute && sequence >= options.offRouteAfter ? " OFF-ROUTE" : "";
      const etaTag = result.location && result.location.eta
        ? ` ETA=${result.location.eta.etaSeconds}s`
        : "";
      console.log(
        `${sequence.toString().padStart(4, "0")} ${location.lat},${location.lng} ${location.speedKph} km/h${tag}${etaTag}`
      );

      sequence += 1;

      if (sequence < options.count) {
        await wait(options.intervalMs);
      }
    }

    lap += 1;
  }

  console.log(`\nSimulation complete. ${sequence} points sent.`);
}

function jitterOffRoute(position, sequence, after) {
  if (sequence < after) {
    return position;
  }

  const drift = Math.min((sequence - after) * 0.4, 8);
  const offsetLat = (Math.random() - 0.5) * 0.003 * drift;
  const offsetLng = (Math.random() - 0.5) * 0.003 * drift;
  return {
    lat: position.lat + offsetLat,
    lng: position.lng + offsetLng
  };
}

function parseArgs(args) {
  const options = {
    serverUrl: DEFAULT_SERVER_URL,
    vehicleId: DEFAULT_VEHICLE_ID,
    bookingId: null,
    intervalMs: 1000,
    laps: Number.POSITIVE_INFINITY,
    count: Number.POSITIVE_INFINITY,
    offRoute: false,
    offRouteAfter: 30,
    pauseAtStep: null,
    pauseDurationMs: 45000
  };

  for (const arg of args) {
    const [name, value] = arg.split("=");

    if (name === "--server") {
      options.serverUrl = value || DEFAULT_SERVER_URL;
    }

    if (name === "--vehicle") {
      options.vehicleId = value || DEFAULT_VEHICLE_ID;
    }

    if (name === "--booking") {
      options.bookingId = value || null;
    }

    if (name === "--interval") {
      options.intervalMs = clampNumber(value, 1000, 100);
    }

    if (name === "--laps") {
      options.laps = clampNumber(value, 1, 1);
    }

    if (name === "--count") {
      options.count = clampNumber(value, 1, 1);
    }

    if (name === "--off-route") {
      options.offRoute = true;
      options.offRouteAfter = clampNumber(value, 30, 1);
    }

    if (name === "--pause") {
      options.pauseAtStep = clampNumber(value, 15, 1);
    }

    if (name === "--pause-duration") {
      options.pauseDurationMs = clampNumber(value, 45000, 5000);
    }
  }

  options.serverUrl = options.serverUrl.replace(/\/+$/, "");
  return options;
}

function clampNumber(value, fallback, min) {
  const number = Number(value || fallback);

  if (!Number.isFinite(number)) {
    return fallback;
  }

  return Math.max(number, min);
}

async function fetchJson(url) {
  const response = await fetch(url, {
    headers: { Accept: "application/json" }
  });

  if (!response.ok) {
    throw new Error(`GET ${url} failed with ${response.status}`);
  }

  return response.json();
}

async function postJson(url, body) {
  const response = await fetch(url, {
    method: "POST",
    headers: {
      Accept: "application/json",
      "Content-Type": "application/json"
    },
    body: JSON.stringify(body)
  });

  if (!response.ok) {
    const message = await response.text();
    throw new Error(`POST ${url} failed with ${response.status}: ${message}`);
  }

  return response.json();
}

function densifyPath(routePath) {
  const points = [];

  for (let index = 0; index < routePath.length - 1; index += 1) {
    const start = routePath[index];
    const end = routePath[index + 1];
    const distanceMeters = calculateDistanceMeters(start, end);
    const steps = Math.max(Math.ceil(distanceMeters / 35), 1);

    for (let step = 0; step < steps; step += 1) {
      const progress = step / steps;
      points.push({
        lat: interpolate(start.lat, end.lat, progress),
        lng: interpolate(start.lng, end.lng, progress)
      });
    }
  }

  points.push(routePath[routePath.length - 1]);
  return points;
}

function buildSpeed(sequence) {
  const wave = Math.sin(sequence / 8) * 5;
  return Number((30 + wave).toFixed(1));
}

function calculateDistanceMeters(start, end) {
  const earthRadiusMeters = 6371000;
  const startLat = toRadians(start.lat);
  const endLat = toRadians(end.lat);
  const deltaLat = toRadians(end.lat - start.lat);
  const deltaLng = toRadians(end.lng - start.lng);
  const a =
    Math.sin(deltaLat / 2) * Math.sin(deltaLat / 2) +
    Math.cos(startLat) *
      Math.cos(endLat) *
      Math.sin(deltaLng / 2) *
      Math.sin(deltaLng / 2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));

  return earthRadiusMeters * c;
}

function calculateHeading(start, end) {
  const startLat = toRadians(start.lat);
  const endLat = toRadians(end.lat);
  const deltaLng = toRadians(end.lng - start.lng);
  const y = Math.sin(deltaLng) * Math.cos(endLat);
  const x =
    Math.cos(startLat) * Math.sin(endLat) -
    Math.sin(startLat) * Math.cos(endLat) * Math.cos(deltaLng);

  return (toDegrees(Math.atan2(y, x)) + 360) % 360;
}

function interpolate(start, end, progress) {
  return start + (end - start) * progress;
}

function toRadians(value) {
  return (value * Math.PI) / 180;
}

function toDegrees(value) {
  return (value * 180) / Math.PI;
}

function wait(ms) {
  return new Promise((resolve) => {
    setTimeout(resolve, ms);
  });
}
