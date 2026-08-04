const DEFAULT_COOLDOWN_MS = 60000;

function createNotificationService({ store, io, cooldownMs = DEFAULT_COOLDOWN_MS }) {
  const recentAlerts = new Map();

  return {
    maybeTriggerDeviationAlert({ location, deviation }) {
      const alertKey = `${location.routeId}:${location.vehicleId}:route_deviation`;
      const now = Date.now();
      const previousAlertAt = recentAlerts.get(alertKey) || 0;

      if (now - previousAlertAt < cooldownMs) {
        return null;
      }

      recentAlerts.set(alertKey, now);

      const roundedDistance = Math.round(deviation.distanceMeters);
      const roundedThreshold = Math.round(deviation.thresholdMeters);
      const notification = store.insertNotification({
        type: "route_deviation",
        severity: roundedDistance >= roundedThreshold * 2 ? "critical" : "warning",
        title: "Route deviation",
        message: `${location.vehicleId} is ${roundedDistance} m from the planned route.`,
        routeId: location.routeId,
        vehicleId: location.vehicleId,
        lat: location.lat,
        lng: location.lng,
        distanceMeters: deviation.distanceMeters,
        thresholdMeters: deviation.thresholdMeters,
        createdAt: new Date().toISOString()
      });

      io.emit("notification:new", notification);
      return notification;
    }
  };
}

module.exports = {
  createNotificationService
};
