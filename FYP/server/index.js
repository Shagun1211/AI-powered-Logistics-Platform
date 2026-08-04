const http = require("node:http");
const path = require("node:path");

const dotenv = require("dotenv");
const express = require("express");
const cors = require("cors");
const { Server } = require("socket.io");

const { calculatePointToPolylineDistance } = require("./deviation");
const { createLocationStore } = require("./locationStore");
const { createNotificationService } = require("./notifications");
const { calculateEta } = require("./etaService");
const { reverseGeocode } = require("./geocodingService");

dotenv.config({ path: path.join(__dirname, "..", ".env") });

const PORT = Number(process.env.PORT || 3000);
const PUBLIC_DIR = path.join(__dirname, "..", "public");
const DEVIATION_THRESHOLD_METERS = Number(process.env.DEVIATION_THRESHOLD_METERS || 120);
const NOTIFICATION_COOLDOWN_MS = Number(process.env.NOTIFICATION_COOLDOWN_MS || 60000);
const STALE_DATA_TIMEOUT_MS = Number(process.env.STALE_DATA_TIMEOUT_MS || 30000);
const STALE_CHECK_INTERVAL_MS = 15000;

const route = {
  id: "demo-connaught-place-india-gate",
  origin: {
    label: "Connaught Place",
    position: { lat: 28.6315, lng: 77.2167 }
  },
  destination: {
    label: "India Gate",
    position: { lat: 28.6129, lng: 77.2295 }
  },
  simulationPath: [
    { lat: 28.6315, lng: 77.2167 },
    { lat: 28.6279, lng: 77.2199 },
    { lat: 28.6239, lng: 77.2223 },
    { lat: 28.6191, lng: 77.226 },
    { lat: 28.6129, lng: 77.2295 }
  ]
};

const app = express();
const server = http.createServer(app);
const io = new Server(server, {
  cors: {
    origin: "*"
  }
});
const locationStore = createLocationStore();
const notificationService = createNotificationService({
  store: locationStore,
  io,
  cooldownMs: NOTIFICATION_COOLDOWN_MS
});

// Track stale state per vehicle
const vehicleStaleState = new Map();

locationStore.upsertRoutePlan({
  routeId: route.id,
  polyline: route.simulationPath,
  source: "default-simulation-path"
});

app.use(cors());
app.use(express.json({ limit: "32kb" }));

app.get("/api/config", (_req, res) => {
  res.json({
    hasPositionstackKey: !!process.env.POSITIONSTACK_API_KEY,
    route,
    locationHistory: {
      enabled: true
    },
    deviation: {
      thresholdMeters: DEVIATION_THRESHOLD_METERS
    },
    notifications: {
      enabled: true
    },
    eta: {
      enabled: true,
      refreshOnEveryUpdate: true
    },
    staleData: {
      timeoutMs: STALE_DATA_TIMEOUT_MS,
      checkIntervalMs: STALE_CHECK_INTERVAL_MS
    }
  });
});

app.get("/api/geocode/reverse", async (req, res) => {
  const lat = Number(req.query.lat);
  const lng = Number(req.query.lng);

  if (!Number.isFinite(lat) || !Number.isFinite(lng)) {
    res.status(400).json({ error: "lat and lng query parameters are required and must be numbers." });
    return;
  }

  const address = await reverseGeocode(lat, lng);
  res.json({ address });
});

app.get("/api/locations", (req, res) => {
  const locations = locationStore.getRecentLocations({
    vehicleId: req.query.vehicleId,
    limit: req.query.limit
  });

  res.json({ locations });
});

app.get("/api/routes/:routeId/planned-polyline", (req, res) => {
  const routePlan = locationStore.getRoutePlan(req.params.routeId);

  if (!routePlan) {
    res.status(404).json({ error: "Planned route not found." });
    return;
  }

  res.json({ routePlan });
});

app.post("/api/routes/:routeId/planned-polyline", (req, res) => {
  const normalizedPolyline = normalizePolyline(req.body.polyline);

  if (normalizedPolyline.error) {
    res.status(400).json({ error: normalizedPolyline.error });
    return;
  }

  const routePlan = locationStore.upsertRoutePlan({
    routeId: req.params.routeId,
    polyline: normalizedPolyline.polyline,
    source: String(req.body.source || "manual").slice(0, 64)
  });

  io.emit("route:planned:update", { routePlan });
  res.status(201).json({ routePlan });
});

app.get("/api/notifications", (req, res) => {
  const notifications = locationStore.getRecentNotifications({
    limit: req.query.limit
  });

  res.json({ notifications });
});

app.post("/api/notifications/:notificationId/acknowledge", (req, res) => {
  const notification = locationStore.acknowledgeNotification(
    Number(req.params.notificationId)
  );

  if (!notification) {
    res.status(404).json({ error: "Notification not found." });
    return;
  }

  res.json({ notification });
});

// ── ETA endpoint ────────────────────────────────────────────────
app.get("/api/eta/:routeId/:vehicleId", (req, res) => {
  const { routeId, vehicleId } = req.params;
  const routePlan = locationStore.getRoutePlan(routeId);

  if (!routePlan) {
    res.status(404).json({ error: "Planned route not found." });
    return;
  }

  const latestLocation = locationStore.getLatestLocation(vehicleId);

  if (!latestLocation) {
    res.status(404).json({ error: "No location data for this vehicle." });
    return;
  }

  const deviation = computeDeviation(latestLocation, routePlan);
  const recentLocations = locationStore.getRecentLocationsByVehicle(vehicleId, 20);

  const eta = calculateEta({
    location: latestLocation,
    deviation,
    polyline: routePlan.polyline,
    recentLocations
  });

  if (!eta) {
    res.status(422).json({ error: "Unable to compute ETA." });
    return;
  }

  res.json({
    vehicleId,
    routeId,
    ...eta
  });
});

// ── Booking-specific tracking endpoint ─────────────────────────
app.get("/api/tracking/:bookingId", (req, res) => {
  const { bookingId } = req.params;
  const latestLocation = locationStore.getLatestLocationByBooking(bookingId);

  if (!latestLocation) {
    res.status(404).json({ error: "No tracking data for this booking yet." });
    return;
  }

  const trackedLocation = enrichWithDeviationAndEta(latestLocation, { emitAlert: false });
  res.json({ location: trackedLocation });
});

app.post("/api/drivers/:driverId/locations", (req, res) => {
  const location = normalizeLocation(req.body, req.params.driverId);

  if (location.error) {
    res.status(400).json({ error: location.error });
    return;
  }

  const savedLocation = locationStore.insertLocation(location);
  const trackedLocation = enrichWithDeviationAndEta(savedLocation, { emitAlert: true });

  // Check for signal recovery
  const vehicleId = savedLocation.vehicleId;
  if (vehicleStaleState.get(vehicleId)) {
    vehicleStaleState.set(vehicleId, false);
    io.emit("signal:recovered", {
      vehicleId,
      recoveredAt: new Date().toISOString()
    });
  }

  io.emit("location:update", trackedLocation);

  if (trackedLocation.bookingId) {
    io.to(`booking:${trackedLocation.bookingId}`).emit("location:update", trackedLocation);
  }

  res.status(201).json({ location: trackedLocation });
});

app.use(express.static(PUBLIC_DIR));

io.on("connection", (socket) => {
  socket.on("subscribe:booking", (bookingId) => {
    if (bookingId) {
      socket.join(`booking:${bookingId}`);
    }
  });

  const latestLocation = locationStore.getLatestLocation();
  socket.emit(
    "location:update",
    latestLocation
      ? enrichWithDeviationAndEta(latestLocation, { emitAlert: false })
      : buildInitialLocation()
  );
});

// ── Stale data watchdog ─────────────────────────────────────────
setInterval(() => {
  const latestLocation = locationStore.getLatestLocation();

  if (!latestLocation) {
    return;
  }

  const vehicleId = latestLocation.vehicleId;
  const emittedAt = new Date(latestLocation.emittedAt || latestLocation.receivedAt).getTime();
  const age = Date.now() - emittedAt;

  if (age > STALE_DATA_TIMEOUT_MS && !vehicleStaleState.get(vehicleId)) {
    vehicleStaleState.set(vehicleId, true);
    io.emit("signal:stale", {
      vehicleId,
      lastSeenAt: latestLocation.emittedAt || latestLocation.receivedAt,
      ageMs: age,
      timeoutMs: STALE_DATA_TIMEOUT_MS
    });
  }
}, STALE_CHECK_INTERVAL_MS);

server.listen(PORT, () => {
  console.log(`Phase 4 live tracking running at http://localhost:${PORT}`);
  console.log(`Location history database: ${locationStore.dbPath}`);
  console.log(`Deviation threshold: ${DEVIATION_THRESHOLD_METERS} m`);
  console.log(`Stale data timeout: ${STALE_DATA_TIMEOUT_MS} ms`);
  console.log(`ETA prediction: enabled`);
});

// ── Helpers ─────────────────────────────────────────────────────

function computeDeviation(location, routePlan) {
  if (!routePlan || routePlan.polyline.length < 2) {
    return null;
  }

  const distance = calculatePointToPolylineDistance(location, routePlan.polyline);

  if (!distance) {
    return null;
  }

  return {
    isDeviating: distance.distanceMeters > DEVIATION_THRESHOLD_METERS,
    distanceMeters: Number(distance.distanceMeters.toFixed(2)),
    thresholdMeters: DEVIATION_THRESHOLD_METERS,
    closestPoint: {
      lat: Number(distance.closestPoint.lat.toFixed(6)),
      lng: Number(distance.closestPoint.lng.toFixed(6))
    },
    segmentIndex: distance.segmentIndex,
    routePlanSource: routePlan.source
  };
}

function enrichWithDeviationAndEta(location, { emitAlert }) {
  const routePlan = locationStore.getRoutePlan(location.routeId);

  const deviation = computeDeviation(location, routePlan);

  if (emitAlert && deviation && deviation.isDeviating) {
    notificationService.maybeTriggerDeviationAlert({ location, deviation });
  }

  // Calculate ETA
  let eta = null;
  if (routePlan && routePlan.polyline.length >= 2) {
    const recentLocations = locationStore.getRecentLocationsByVehicle(
      location.vehicleId,
      20
    );

    eta = calculateEta({
      location,
      deviation,
      polyline: routePlan.polyline,
      recentLocations
    });
  }

  return {
    ...location,
    deviation: deviation || null,
    eta: eta || null
  };
}

function normalizeLocation(payload = {}, driverId) {
  const vehicleId = String(payload.vehicleId || driverId || "").trim();
  const routeId = String(payload.routeId || route.id).trim();
  const bookingId = payload.bookingId ? String(payload.bookingId).trim() : null;
  const lat = Number(payload.lat);
  const lng = Number(payload.lng);
  const heading = normalizeOptionalNumber(payload.heading);
  const speedKph = normalizeOptionalNumber(payload.speedKph);
  const sequence = normalizeOptionalInteger(payload.sequence);
  const emittedAt = normalizeIsoDate(payload.emittedAt) || new Date().toISOString();

  if (!vehicleId) {
    return { error: "vehicleId is required." };
  }

  if (!routeId) {
    return { error: "routeId is required." };
  }

  if (!Number.isFinite(lat) || lat < -90 || lat > 90) {
    return { error: "lat must be a number between -90 and 90." };
  }

  if (!Number.isFinite(lng) || lng < -180 || lng > 180) {
    return { error: "lng must be a number between -180 and 180." };
  }

  return {
    routeId,
    vehicleId,
    bookingId,
    lat,
    lng,
    heading: heading === null ? null : normalizeHeading(heading),
    speedKph,
    sequence,
    source: String(payload.source || "ingest").slice(0, 64),
    emittedAt,
    receivedAt: new Date().toISOString()
  };
}

function normalizePolyline(polyline) {
  if (!Array.isArray(polyline) || polyline.length < 2) {
    return { error: "polyline must contain at least two points." };
  }

  if (polyline.length > 5000) {
    return { error: "polyline cannot contain more than 5000 points." };
  }

  const normalized = [];

  for (const point of polyline) {
    const lat = Number(point.lat);
    const lng = Number(point.lng);

    if (!Number.isFinite(lat) || lat < -90 || lat > 90) {
      return { error: "Each polyline point needs a valid lat value." };
    }

    if (!Number.isFinite(lng) || lng < -180 || lng > 180) {
      return { error: "Each polyline point needs a valid lng value." };
    }

    normalized.push({
      lat: Number(lat.toFixed(6)),
      lng: Number(lng.toFixed(6))
    });
  }

  return { polyline: normalized };
}

function buildInitialLocation() {
  const origin = route.origin.position;
  const destination = route.destination.position;

  return {
    routeId: route.id,
    vehicleId: "DEMO-VEHICLE-01",
    lat: origin.lat,
    lng: origin.lng,
    heading: Number(calculateHeading(origin, destination).toFixed(0)),
    speedKph: 0,
    sequence: 0,
    source: "initial",
    emittedAt: new Date().toISOString(),
    receivedAt: new Date().toISOString()
  };
}

function normalizeOptionalNumber(value) {
  if (value === undefined || value === null || value === "") {
    return null;
  }

  const number = Number(value);
  return Number.isFinite(number) ? number : null;
}

function normalizeOptionalInteger(value) {
  if (value === undefined || value === null || value === "") {
    return null;
  }

  const number = Number(value);
  return Number.isFinite(number) ? Math.trunc(number) : null;
}

function normalizeIsoDate(value) {
  if (!value) {
    return null;
  }

  const timestamp = Date.parse(value);
  return Number.isFinite(timestamp) ? new Date(timestamp).toISOString() : null;
}

function normalizeHeading(value) {
  return ((value % 360) + 360) % 360;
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

function toRadians(value) {
  return (value * Math.PI) / 180;
}

function toDegrees(value) {
  return (value * 180) / Math.PI;
}