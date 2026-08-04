const fs = require("node:fs");
const path = require("node:path");
const { DatabaseSync } = require("node:sqlite");

const DEFAULT_DB_PATH = path.join(__dirname, "..", "data", "location-history.sqlite");

function createLocationStore(dbPath = process.env.LOCATION_DB_PATH || DEFAULT_DB_PATH) {
  const resolvedDbPath = path.resolve(dbPath);
  fs.mkdirSync(path.dirname(resolvedDbPath), { recursive: true });

  const db = new DatabaseSync(resolvedDbPath);

  db.exec(`
    PRAGMA journal_mode = WAL;

    CREATE TABLE IF NOT EXISTS location_history (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      route_id TEXT NOT NULL,
      vehicle_id TEXT NOT NULL,
      booking_id TEXT,
      lat REAL NOT NULL,
      lng REAL NOT NULL,
      heading REAL,
      speed_kph REAL,
      sequence INTEGER,
      source TEXT NOT NULL,
      emitted_at TEXT NOT NULL,
      received_at TEXT NOT NULL
    );

    CREATE INDEX IF NOT EXISTS idx_location_history_vehicle_time
      ON location_history (vehicle_id, emitted_at DESC);

    CREATE INDEX IF NOT EXISTS idx_location_history_route_time
      ON location_history (route_id, emitted_at DESC);

    CREATE INDEX IF NOT EXISTS idx_location_history_booking
      ON location_history (booking_id, emitted_at DESC);

    CREATE TABLE IF NOT EXISTS route_plans (
      route_id TEXT PRIMARY KEY,
      polyline_json TEXT NOT NULL,
      source TEXT NOT NULL,
      updated_at TEXT NOT NULL
    );

    CREATE TABLE IF NOT EXISTS notifications (
      id INTEGER PRIMARY KEY AUTOINCREMENT,
      type TEXT NOT NULL,
      severity TEXT NOT NULL,
      title TEXT NOT NULL,
      message TEXT NOT NULL,
      route_id TEXT,
      vehicle_id TEXT,
      lat REAL,
      lng REAL,
      distance_meters REAL,
      threshold_meters REAL,
      created_at TEXT NOT NULL,
      acknowledged_at TEXT
    );

    CREATE INDEX IF NOT EXISTS idx_notifications_created
      ON notifications (created_at DESC);

    CREATE INDEX IF NOT EXISTS idx_notifications_vehicle
      ON notifications (vehicle_id, created_at DESC);
  `);

  const insertLocationStatement = db.prepare(`
    INSERT INTO location_history (
      route_id,
      vehicle_id,
      booking_id,
      lat,
      lng,
      heading,
      speed_kph,
      sequence,
      source,
      emitted_at,
      received_at
    )
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  `);

  const getByIdStatement = db.prepare(`
    SELECT *
    FROM location_history
    WHERE id = ?
  `);

  const getLatestStatement = db.prepare(`
    SELECT *
    FROM location_history
    ORDER BY emitted_at DESC, id DESC
    LIMIT 1
  `);

  const getLatestByVehicleStatement = db.prepare(`
    SELECT *
    FROM location_history
    WHERE vehicle_id = ?
    ORDER BY emitted_at DESC, id DESC
    LIMIT 1
  `);

  const getLatestByBookingStatement = db.prepare(`
    SELECT *
    FROM location_history
    WHERE booking_id = ?
    ORDER BY emitted_at DESC, id DESC
    LIMIT 1
  `);

  const getRecentStatement = db.prepare(`
    SELECT *
    FROM location_history
    ORDER BY emitted_at DESC, id DESC
    LIMIT ?
  `);

  const getRecentByVehicleStatement = db.prepare(`
    SELECT *
    FROM location_history
    WHERE vehicle_id = ?
    ORDER BY emitted_at DESC, id DESC
    LIMIT ?
  `);

  const upsertRoutePlanStatement = db.prepare(`
    INSERT INTO route_plans (
      route_id,
      polyline_json,
      source,
      updated_at
    )
    VALUES (?, ?, ?, ?)
    ON CONFLICT(route_id) DO UPDATE SET
      polyline_json = excluded.polyline_json,
      source = excluded.source,
      updated_at = excluded.updated_at
  `);

  const getRoutePlanStatement = db.prepare(`
    SELECT *
    FROM route_plans
    WHERE route_id = ?
  `);

  const insertNotificationStatement = db.prepare(`
    INSERT INTO notifications (
      type,
      severity,
      title,
      message,
      route_id,
      vehicle_id,
      lat,
      lng,
      distance_meters,
      threshold_meters,
      created_at
    )
    VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
  `);

  const getNotificationByIdStatement = db.prepare(`
    SELECT *
    FROM notifications
    WHERE id = ?
  `);

  const getRecentNotificationsStatement = db.prepare(`
    SELECT *
    FROM notifications
    ORDER BY created_at DESC, id DESC
    LIMIT ?
  `);

  const acknowledgeNotificationStatement = db.prepare(`
    UPDATE notifications
    SET acknowledged_at = ?
    WHERE id = ?
  `);

  return {
    dbPath: resolvedDbPath,
    insertLocation(location) {
      const receivedAt = location.receivedAt || new Date().toISOString();
      const emittedAt = location.emittedAt || receivedAt;
      const result = insertLocationStatement.run(
        location.routeId,
        location.vehicleId,
        location.bookingId ?? null,
        location.lat,
        location.lng,
        location.heading ?? null,
        location.speedKph ?? null,
        location.sequence ?? null,
        location.source || "unknown",
        emittedAt,
        receivedAt
      );

      return rowToLocation(getByIdStatement.get(result.lastInsertRowid));
    },
    getLatestLocation(vehicleId) {
      const row = vehicleId
        ? getLatestByVehicleStatement.get(vehicleId)
        : getLatestStatement.get();

      return row ? rowToLocation(row) : null;
    },
    getLatestLocationByBooking(bookingId) {
      const row = getLatestByBookingStatement.get(bookingId);
      return row ? rowToLocation(row) : null;
    },
    getRecentLocations({ vehicleId, limit = 50 } = {}) {
      const normalizedLimit = clampLimit(limit);
      const rows = vehicleId
        ? getRecentByVehicleStatement.all(vehicleId, normalizedLimit)
        : getRecentStatement.all(normalizedLimit);

      return rows.map(rowToLocation);
    },
    getRecentLocationsByVehicle(vehicleId, limit = 20) {
      return getRecentByVehicleStatement
        .all(vehicleId, clampLimit(limit))
        .map(rowToLocation);
    },
    upsertRoutePlan(routePlan) {
      const updatedAt = routePlan.updatedAt || new Date().toISOString();
      upsertRoutePlanStatement.run(
        routePlan.routeId,
        JSON.stringify(routePlan.polyline),
        routePlan.source || "unknown",
        updatedAt
      );

      return rowToRoutePlan(getRoutePlanStatement.get(routePlan.routeId));
    },
    getRoutePlan(routeId) {
      const row = getRoutePlanStatement.get(routeId);
      return row ? rowToRoutePlan(row) : null;
    },
    insertNotification(notification) {
      const createdAt = notification.createdAt || new Date().toISOString();
      const result = insertNotificationStatement.run(
        notification.type,
        notification.severity,
        notification.title,
        notification.message,
        notification.routeId || null,
        notification.vehicleId || null,
        notification.lat ?? null,
        notification.lng ?? null,
        notification.distanceMeters ?? null,
        notification.thresholdMeters ?? null,
        createdAt
      );

      return rowToNotification(getNotificationByIdStatement.get(result.lastInsertRowid));
    },
    getRecentNotifications({ limit = 20 } = {}) {
      return getRecentNotificationsStatement.all(clampLimit(limit)).map(rowToNotification);
    },
    acknowledgeNotification(id) {
      acknowledgeNotificationStatement.run(new Date().toISOString(), id);
      const row = getNotificationByIdStatement.get(id);
      return row ? rowToNotification(row) : null;
    },
    close() {
      db.close();
    }
  };
}

function clampLimit(value) {
  const limit = Number(value);

  if (!Number.isFinite(limit)) {
    return 50;
  }

  return Math.min(Math.max(Math.trunc(limit), 1), 500);
}

function rowToLocation(row) {
  return {
    id: row.id,
    routeId: row.route_id,
    vehicleId: row.vehicle_id,
    bookingId: row.booking_id,
    lat: row.lat,
    lng: row.lng,
    heading: row.heading,
    speedKph: row.speed_kph,
    sequence: row.sequence,
    source: row.source,
    emittedAt: row.emitted_at,
    receivedAt: row.received_at
  };
}

function rowToRoutePlan(row) {
  return {
    routeId: row.route_id,
    polyline: JSON.parse(row.polyline_json),
    source: row.source,
    updatedAt: row.updated_at
  };
}

function rowToNotification(row) {
  return {
    id: row.id,
    type: row.type,
    severity: row.severity,
    title: row.title,
    message: row.message,
    routeId: row.route_id,
    vehicleId: row.vehicle_id,
    lat: row.lat,
    lng: row.lng,
    distanceMeters: row.distance_meters,
    thresholdMeters: row.threshold_meters,
    createdAt: row.created_at,
    acknowledgedAt: row.acknowledged_at
  };
}

module.exports = {
  createLocationStore
};