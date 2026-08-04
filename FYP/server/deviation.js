const EARTH_RADIUS_METERS = 6371000;

function calculatePointToPolylineDistance(point, polyline) {
  if (!Array.isArray(polyline) || polyline.length < 2) {
    return null;
  }

  let bestMatch = null;

  for (let index = 0; index < polyline.length - 1; index += 1) {
    const segmentMatch = calculatePointToSegmentDistance(
      point,
      polyline[index],
      polyline[index + 1]
    );

    if (!bestMatch || segmentMatch.distanceMeters < bestMatch.distanceMeters) {
      bestMatch = {
        ...segmentMatch,
        segmentIndex: index
      };
    }
  }

  return bestMatch;
}

function calculatePointToSegmentDistance(point, start, end) {
  const originLatRad = toRadians(point.lat);
  const p = project(point, originLatRad);
  const a = project(start, originLatRad);
  const b = project(end, originLatRad);
  const ab = {
    x: b.x - a.x,
    y: b.y - a.y
  };
  const ap = {
    x: p.x - a.x,
    y: p.y - a.y
  };
  const abLengthSquared = ab.x * ab.x + ab.y * ab.y;
  const projection = abLengthSquared === 0
    ? 0
    : clamp((ap.x * ab.x + ap.y * ab.y) / abLengthSquared, 0, 1);
  const closest = {
    x: a.x + ab.x * projection,
    y: a.y + ab.y * projection
  };
  const delta = {
    x: p.x - closest.x,
    y: p.y - closest.y
  };

  return {
    distanceMeters: Math.sqrt(delta.x * delta.x + delta.y * delta.y),
    closestPoint: unproject(closest, originLatRad),
    projection
  };
}

function project(point, originLatRad) {
  return {
    x: toRadians(point.lng) * EARTH_RADIUS_METERS * Math.cos(originLatRad),
    y: toRadians(point.lat) * EARTH_RADIUS_METERS
  };
}

function unproject(point, originLatRad) {
  return {
    lat: toDegrees(point.y / EARTH_RADIUS_METERS),
    lng: toDegrees(point.x / (EARTH_RADIUS_METERS * Math.cos(originLatRad)))
  };
}

function clamp(value, min, max) {
  return Math.min(Math.max(value, min), max);
}

function toRadians(value) {
  return (value * Math.PI) / 180;
}

function toDegrees(value) {
  return (value * 180) / Math.PI;
}

module.exports = {
  calculatePointToPolylineDistance,
  calculatePointToSegmentDistance
};
