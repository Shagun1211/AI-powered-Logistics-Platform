/**
 * ETA Prediction Service
 *
 * Calculates estimated time of arrival based on:
 *   - Remaining distance along the planned polyline from the driver's
 *     closest-segment position to the destination.
 *   - Weighted moving average of recent speeds (more recent → higher weight).
 *
 * Designed so the calculation can later be swapped for a real ML endpoint.
 */

const EARTH_RADIUS_METERS = 6371000;
const MIN_SPEED_KPH = 5;
const DEFAULT_SPEED_KPH = 25;
const SPEED_HISTORY_LIMIT = 20;
const STALE_PENALTY_SECONDS = 30;

/**
 * @param {object}   options
 * @param {object}   options.location         – latest driver location { lat, lng, speedKph, emittedAt }
 * @param {object}   options.deviation        – deviation result { segmentIndex, closestPoint, ... }
 * @param {object[]} options.polyline         – planned route polyline [{ lat, lng }, …]
 * @param {object[]} options.recentLocations  – last N location-history rows (newest first)
 * @returns {{ etaSeconds, etaTimestamp, remainingDistanceMeters, averageSpeedKph, confidence }}
 */
function calculateEta({ location, deviation, polyline, recentLocations }) {
  if (!polyline || polyline.length < 2) {
    return null;
  }

  const segmentIndex = deviation && typeof deviation.segmentIndex === "number"
    ? deviation.segmentIndex
    : findClosestSegmentIndex(location, polyline);

  const closestPoint = deviation && deviation.closestPoint
    ? deviation.closestPoint
    : location;

  // ── Remaining distance ────────────────────────────────────────
  const remainingDistanceMeters = calculateRemainingDistance(
    closestPoint,
    polyline,
    segmentIndex
  );

  // ── Average speed (weighted) ──────────────────────────────────
  const averageSpeedKph = calculateWeightedAverageSpeed(
    recentLocations,
    location
  );

  const speedMps = Math.max(averageSpeedKph, MIN_SPEED_KPH) / 3.6;

  // ── ETA ───────────────────────────────────────────────────────
  const etaSeconds = Math.round(remainingDistanceMeters / speedMps);

  const now = new Date();
  const etaTimestamp = new Date(now.getTime() + etaSeconds * 1000).toISOString();

  // ── Confidence ────────────────────────────────────────────────
  const confidence = calculateConfidence(
    recentLocations,
    averageSpeedKph,
    remainingDistanceMeters
  );

  return {
    etaSeconds,
    etaTimestamp,
    remainingDistanceMeters: Number(remainingDistanceMeters.toFixed(1)),
    averageSpeedKph: Number(averageSpeedKph.toFixed(1)),
    confidence
  };
}

/* ── Remaining distance along polyline ─────────────────────────── */

function calculateRemainingDistance(closestPoint, polyline, segmentIndex) {
  // Distance from closest point to the end of the current segment
  let total = haversineMeters(closestPoint, polyline[segmentIndex + 1]);

  // Sum of all subsequent segments
  for (let i = segmentIndex + 1; i < polyline.length - 1; i += 1) {
    total += haversineMeters(polyline[i], polyline[i + 1]);
  }

  return total;
}

/* ── Weighted average speed ────────────────────────────────────── */

function calculateWeightedAverageSpeed(recentLocations, currentLocation) {
  const speeds = [];

  if (currentLocation && typeof currentLocation.speedKph === "number" && currentLocation.speedKph > 0) {
    speeds.push(currentLocation.speedKph);
  }

  if (Array.isArray(recentLocations)) {
    for (const loc of recentLocations) {
      if (typeof loc.speedKph === "number" && loc.speedKph > 0) {
        speeds.push(loc.speedKph);
      }

      if (speeds.length >= SPEED_HISTORY_LIMIT) {
        break;
      }
    }
  }

  if (speeds.length === 0) {
    return DEFAULT_SPEED_KPH;
  }

  // Weighted: index 0 (newest) gets highest weight
  let weightedSum = 0;
  let weightTotal = 0;

  for (let i = 0; i < speeds.length; i += 1) {
    const weight = speeds.length - i;
    weightedSum += speeds[i] * weight;
    weightTotal += weight;
  }

  return weightedSum / weightTotal;
}

/* ── Confidence score ──────────────────────────────────────────── */

function calculateConfidence(recentLocations, averageSpeedKph, remainingDistanceMeters) {
  let score = 1.0;

  // Penalize if speed is very low (could be stopped / stuck)
  if (averageSpeedKph < MIN_SPEED_KPH) {
    score -= 0.3;
  } else if (averageSpeedKph < 10) {
    score -= 0.15;
  }

  // Penalize for stale data gap
  if (Array.isArray(recentLocations) && recentLocations.length >= 2) {
    const newest = new Date(recentLocations[0].emittedAt).getTime();
    const secondNewest = new Date(recentLocations[1].emittedAt).getTime();
    const gapSeconds = (newest - secondNewest) / 1000;

    if (gapSeconds > STALE_PENALTY_SECONDS) {
      score -= Math.min(0.3, gapSeconds / 300);
    }
  }

  // Penalize for very short remaining distance (more noise)
  if (remainingDistanceMeters < 100) {
    score -= 0.1;
  }

  // Penalize if we have very few data points
  if (!recentLocations || recentLocations.length < 3) {
    score -= 0.2;
  }

  return Math.round(Math.max(Math.min(score, 1.0), 0.1) * 100) / 100;
}

/* ── Find closest segment when deviation data is unavailable ───── */

function findClosestSegmentIndex(point, polyline) {
  let bestIndex = 0;
  let bestDistance = Infinity;

  for (let i = 0; i < polyline.length - 1; i += 1) {
    const mid = {
      lat: (polyline[i].lat + polyline[i + 1].lat) / 2,
      lng: (polyline[i].lng + polyline[i + 1].lng) / 2
    };
    const d = haversineMeters(point, mid);

    if (d < bestDistance) {
      bestDistance = d;
      bestIndex = i;
    }
  }

  return bestIndex;
}

/* ── Haversine distance ────────────────────────────────────────── */

function haversineMeters(a, b) {
  const lat1 = toRadians(a.lat);
  const lat2 = toRadians(b.lat);
  const dLat = toRadians(b.lat - a.lat);
  const dLng = toRadians(b.lng - a.lng);

  const h =
    Math.sin(dLat / 2) * Math.sin(dLat / 2) +
    Math.cos(lat1) * Math.cos(lat2) *
    Math.sin(dLng / 2) * Math.sin(dLng / 2);

  return EARTH_RADIUS_METERS * 2 * Math.atan2(Math.sqrt(h), Math.sqrt(1 - h));
}

function toRadians(value) {
  return (value * Math.PI) / 180;
}

module.exports = {
  calculateEta,
  calculateRemainingDistance,
  calculateWeightedAverageSpeed
};
