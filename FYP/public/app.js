

const ui = {
  map: document.getElementById("map"),
  mapNotice: document.getElementById("mapNotice"),
  socketStatus: document.getElementById("socketStatus"),
  routeStatus: document.getElementById("routeStatus"),
  speed: document.getElementById("speed"),
  lastUpdate: document.getElementById("lastUpdate"),
  deviationStatus: document.getElementById("deviationStatus"),
  originLabel: document.getElementById("originLabel"),
  destinationLabel: document.getElementById("destinationLabel"),
  directionsSummary: document.getElementById("directionsSummary"),
  vehicleId: document.getElementById("vehicleId"),
  coordinates: document.getElementById("coordinates"),
  addressText: document.getElementById("addressText"),
  notificationCount: document.getElementById("notificationCount"),
  notificationList: document.getElementById("notificationList"),
  etaCountdown: document.getElementById("etaCountdown"),
  etaArrivalTime: document.getElementById("etaArrivalTime"),
  etaDistance: document.getElementById("etaDistance"),
  etaAvgSpeed: document.getElementById("etaAvgSpeed"),
  etaConfidence: document.getElementById("etaConfidence"),
  signalQuality: document.getElementById("signalQuality"),
  signalLostOverlay: document.getElementById("signalLostOverlay"),
  signalLostDetail: document.getElementById("signalLostDetail"),
  autoPanToggle: document.getElementById("autoPanToggle")
};

const fallbackRoute = {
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

const mapState = {
  map: null,
  vehicleMarker: null,
  vehicleTrail: null,
  directRouteLine: null,
  plannedRouteLine: null,
  deviationLine: null,
  plannedRouteLoaded: false,
  pendingLocation: null,
  currentPosition: null,
  animationFrame: null,
  lastAnimationAt: 0,
  notifications: [],
  autoPan: true,
  lastEta: null,
  etaCountdownInterval: null,
  lastLocationReceivedAt: 0,
  lastGeocodedAt: 0,
  lastGeocodedPos: null,
  signalLost: false,
  staleDataTimeoutMs: 30000,
  clientStaleTimer: null
};

const socket = io();

bindSocket();
init().catch((error) => {
  console.error(error);
  showMapNotice("The map could not be started. Check the console for details.");
});

// ── Auto-pan toggle ─────────────────────────────────────────────
ui.autoPanToggle.addEventListener("click", () => {
  mapState.autoPan = !mapState.autoPan;
  ui.autoPanToggle.classList.toggle("active", mapState.autoPan);
});
ui.autoPanToggle.classList.add("active");

async function init() {
  const config = await fetchConfig();
  const route = config.route || fallbackRoute;

  if (config.staleData && config.staleData.timeoutMs) {
    mapState.staleDataTimeoutMs = config.staleData.timeoutMs;
  }

  updateRouteLabels(route);
  await loadNotifications();

  initializeMap(route);

  if (mapState.pendingLocation) {
    applyLocationUpdate(mapState.pendingLocation);
  }

  // Start client-side stale watchdog
  startClientStaleTimer();
}

function bindSocket() {
  socket.on("connect", () => {
    ui.socketStatus.textContent = "Connected";
    updateSignalQuality("strong");
  });

  socket.on("disconnect", () => {
    ui.socketStatus.textContent = "Disconnected";
    updateSignalQuality("lost");
  });

  socket.on("connect_error", () => {
    ui.socketStatus.textContent = "Retrying";
    updateSignalQuality("weak");
  });

  socket.on("location:update", (payload) => {
    mapState.lastLocationReceivedAt = Date.now();

    // If we were in signal-lost state, recover
    if (mapState.signalLost) {
      handleSignalRecovered();
    }

    updateTelemetry(payload);
    updateEta(payload.eta);
    maybeGeocodeAddress(payload.lat, payload.lng);

    if (!mapState.map) {
      mapState.pendingLocation = payload;
      return;
    }

    applyLocationUpdate(payload);
  });

  socket.on("notification:new", (notification) => {
    prependNotification(notification);
  });

  // Signal state changes
  socket.on("signal:stale", (payload) => {
    handleSignalLost(payload);
  });

  socket.on("signal:recovered", () => {
    handleSignalRecovered();
  });
}

/* ── Signal management ─────────────────────────────────────────── */

function handleSignalLost(payload) {
  mapState.signalLost = true;
  ui.signalLostOverlay.hidden = false;
  updateSignalQuality("lost");

  if (payload && payload.lastSeenAt) {
    const ago = Math.round((Date.now() - new Date(payload.lastSeenAt).getTime()) / 1000);
    ui.signalLostDetail.textContent = `Last signal ${ago}s ago`;
  } else {
    ui.signalLostDetail.textContent = "Waiting for GPS data…";
  }
}

function handleSignalRecovered() {
  mapState.signalLost = false;
  ui.signalLostOverlay.hidden = true;
  updateSignalQuality("strong");
}

function updateSignalQuality(strength) {
  ui.signalQuality.dataset.strength = strength;
}

function startClientStaleTimer() {
  if (mapState.clientStaleTimer) {
    clearInterval(mapState.clientStaleTimer);
  }

  mapState.clientStaleTimer = setInterval(() => {
    if (mapState.lastLocationReceivedAt === 0) {
      return;
    }

    const age = Date.now() - mapState.lastLocationReceivedAt;

    if (age > mapState.staleDataTimeoutMs && !mapState.signalLost) {
      handleSignalLost({
        lastSeenAt: new Date(mapState.lastLocationReceivedAt).toISOString()
      });
    } else if (age > mapState.staleDataTimeoutMs * 0.6 && !mapState.signalLost) {
      updateSignalQuality("weak");
    } else if (age > mapState.staleDataTimeoutMs * 0.3 && !mapState.signalLost) {
      updateSignalQuality("medium");
    }
  }, 5000);
}

/* ── ETA management ────────────────────────────────────────────── */

function updateEta(eta) {
  if (!eta) {
    ui.etaCountdown.textContent = "--:--";
    ui.etaArrivalTime.textContent = "—";
    ui.etaDistance.textContent = "—";
    ui.etaAvgSpeed.textContent = "—";
    ui.etaConfidence.textContent = "—";
    ui.etaConfidence.dataset.level = "";
    ui.etaCountdown.classList.remove("arriving");
    mapState.lastEta = null;
    stopEtaCountdown();
    return;
  }

  mapState.lastEta = {
    etaSeconds: eta.etaSeconds,
    receivedAt: Date.now()
  };

  if (eta.etaTimestamp) {
    ui.etaArrivalTime.textContent = formatTimeShort(eta.etaTimestamp);
  }

  if (typeof eta.remainingDistanceMeters === "number") {
    ui.etaDistance.textContent = eta.remainingDistanceMeters >= 1000
      ? `${(eta.remainingDistanceMeters / 1000).toFixed(1)} km`
      : `${Math.round(eta.remainingDistanceMeters)} m`;
  }

  if (typeof eta.averageSpeedKph === "number") {
    ui.etaAvgSpeed.textContent = `${eta.averageSpeedKph.toFixed(1)} km/h`;
  }

  if (typeof eta.confidence === "number") {
    const pct = Math.round(eta.confidence * 100);
    ui.etaConfidence.textContent = `${pct}%`;

    if (eta.confidence >= 0.7) {
      ui.etaConfidence.dataset.level = "high";
    } else if (eta.confidence >= 0.4) {
      ui.etaConfidence.dataset.level = "medium";
    } else {
      ui.etaConfidence.dataset.level = "low";
    }
  }

  ui.etaCountdown.classList.toggle("arriving", eta.etaSeconds < 60);

  startEtaCountdown();
}

function startEtaCountdown() {
  stopEtaCountdown();
  renderEtaCountdownValue();
  mapState.etaCountdownInterval = setInterval(renderEtaCountdownValue, 1000);
}

function stopEtaCountdown() {
  if (mapState.etaCountdownInterval) {
    clearInterval(mapState.etaCountdownInterval);
    mapState.etaCountdownInterval = null;
  }
}

function renderEtaCountdownValue() {
  if (!mapState.lastEta) {
    ui.etaCountdown.textContent = "--:--";
    return;
  }

  const elapsed = (Date.now() - mapState.lastEta.receivedAt) / 1000;
  const remaining = Math.max(0, mapState.lastEta.etaSeconds - elapsed);

  ui.etaCountdown.textContent = formatDuration(remaining);
  ui.etaCountdown.classList.toggle("arriving", remaining < 60);
}

function formatDuration(totalSeconds) {
  const hours = Math.floor(totalSeconds / 3600);
  const minutes = Math.floor((totalSeconds % 3600) / 60);
  const seconds = Math.floor(totalSeconds % 60);

  if (hours > 0) {
    return `${hours}:${String(minutes).padStart(2, "0")}:${String(seconds).padStart(2, "0")}`;
  }
  return `${String(minutes).padStart(2, "0")}:${String(seconds).padStart(2, "0")}`;
}

function formatTimeShort(value) {
  if (!value) return "—";
  return new Intl.DateTimeFormat(undefined, {
    hour: "2-digit",
    minute: "2-digit"
  }).format(new Date(value));
}

/* ── Geocoding Proxy call ──────────────────────────────────────── */

async function maybeGeocodeAddress(lat, lng) {
  const now = Date.now();
  // Geocode every 15 seconds, or if the driver moves significantly (>50m)
  if (mapState.lastGeocodedAt > 0 && now - mapState.lastGeocodedAt < 15000) {
    if (mapState.lastGeocodedPos) {
      const distance = calculateDistanceMeters(mapState.lastGeocodedPos, { lat, lng });
      if (distance < 50) return;
    }
  }

  mapState.lastGeocodedAt = now;
  mapState.lastGeocodedPos = { lat, lng };

  try {
    const response = await fetch(`/api/geocode/reverse?lat=${lat}&lng=${lng}`);
    if (response.ok) {
      const data = await response.json();
      if (data.address) {
        ui.addressText.textContent = data.address;
        return;
      }
    }
    ui.addressText.textContent = "Address resolved";
  } catch (error) {
    console.error("Geocoding failed:", error);
    ui.addressText.textContent = "Address unavailable";
  }
}

/* ── Map initialization (Leaflet) ───────────────────────────────── */

function initializeMap(route) {
  const origin = [route.origin.position.lat, route.origin.position.lng];
  const destination = [route.destination.position.lat, route.destination.position.lng];

  // Initialize Leaflet map with dark tiles matching our premium theme
  mapState.map = L.map(ui.map, {
    zoomControl: false,
    attributionControl: false
  }).setView(origin, 14);

  L.tileLayer("https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png", {
    maxZoom: 20
  }).addTo(mapState.map);

  L.control.zoom({ position: "topright" }).addTo(mapState.map);

  // Markers
  const iconA = L.divIcon({
    html: `<div class="leaflet-marker-glow" style="background:#638cff; color:#fff; width:28px; height:28px; border-radius:50%; border:3px solid #0b0f1a; display:flex; align-items:center; justify-content:center; font-weight:800; font-size:12px;">A</div>`,
    className: "custom-leaflet-marker",
    iconSize: [28, 28],
    iconAnchor: [14, 14]
  });

  const iconB = L.divIcon({
    html: `<div class="leaflet-marker-glow" style="background:#34d399; color:#fff; width:28px; height:28px; border-radius:50%; border:3px solid #0b0f1a; display:flex; align-items:center; justify-content:center; font-weight:800; font-size:12px;">B</div>`,
    className: "custom-leaflet-marker",
    iconSize: [28, 28],
    iconAnchor: [14, 14]
  });

  L.marker(origin, { icon: iconA, title: route.origin.label }).addTo(mapState.map);
  L.marker(destination, { icon: iconB, title: route.destination.label }).addTo(mapState.map);

  // Lines
  mapState.directRouteLine = L.polyline([origin, destination], {
    color: "#638cff",
    opacity: 0.4,
    weight: 4
  }).addTo(mapState.map);

  mapState.plannedRouteLine = L.polyline([], {
    color: "#34d399",
    opacity: 0.8,
    weight: 5
  }).addTo(mapState.map);

  mapState.deviationLine = L.polyline([], {
    color: "#f87171",
    opacity: 0.8,
    weight: 2,
    dashArray: "5, 10"
  }).addTo(mapState.map);

  // Vehicle trail
  mapState.vehicleTrail = L.polyline([], {
    color: "#fb923c",
    opacity: 0.85,
    weight: 4
  }).addTo(mapState.map);

  // Vehicle Marker (SVG Arrow rotated with heading)
  const vehicleSvg = `<div id="vehicle-arrow-wrapper" style="transform: rotate(0deg); transition: transform 0.25s ease; display:flex; align-items:center; justify-content:center; width:30px; height:30px;">
    <svg width="30" height="30" viewBox="0 0 24 24" fill="none">
      <path d="M12 2L2 22L12 17L22 22L12 2Z" fill="#fb923c" stroke="#0b0f1a" stroke-width="2.5" stroke-linejoin="round"/>
    </svg>
  </div>`;

  const vehicleIcon = L.divIcon({
    html: vehicleSvg,
    className: "vehicle-marker-icon",
    iconSize: [30, 30],
    iconAnchor: [15, 15]
  });

  mapState.vehicleMarker = L.marker(origin, { icon: vehicleIcon, zIndexOffset: 1000 }).addTo(mapState.map);

  // Bounds fitting
  const bounds = L.latLngBounds([origin, destination]);
  mapState.map.fitBounds(bounds, { padding: [50, 50] });

  ui.routeStatus.textContent = "Direct line";
  renderDirections(route);
  loadPlannedRoute(route.id);
}

/* ── Fetch OSRM Directions ──────────────────────────────────────── */

async function renderDirections(route) {
  const origin = route.origin.position;
  const destination = route.destination.position;
  
  const url = `https://router.project-osrm.org/route/v1/driving/${origin.lng},${origin.lat};${destination.lng},${destination.lat}?overview=full&geometries=geojson`;

  try {
    const response = await fetch(url);
    if (!response.ok) throw new Error("OSRM driving directions failed");
    
    const data = await response.json();
    if (data.code === "Ok" && data.routes && data.routes[0]) {
      const roadRoute = data.routes[0];
      const coordinates = roadRoute.geometry.coordinates.map(coord => ({
        lat: coord[1],
        lng: coord[0]
      }));

      // Render Planned Route Line
      const leafletCoords = coordinates.map(c => [c.lat, c.lng]);
      mapState.plannedRouteLine.setLatLngs(leafletCoords);
      
      // Hide direct line
      if (mapState.directRouteLine) {
        mapState.map.removeLayer(mapState.directRouteLine);
      }

      ui.routeStatus.textContent = "Directions";

      // Display distance / duration
      const dist = (roadRoute.distance / 1000).toFixed(1);
      const dur = Math.round(roadRoute.duration / 60);
      ui.directionsSummary.textContent = `${dist} km, ${dur} mins`;

      // Upload route path to server (sync it)
      syncPlannedRoute(route.id, coordinates, "osrm-driving-route");
      return;
    }
  } catch (error) {
    console.error("OSRM Routing error:", error);
    ui.routeStatus.textContent = "Direct line";
    ui.directionsSummary.textContent = `Directions unavailable (fallback active)`;
    
    // Sync fallback route
    const fallbackPath = route.simulationPath || [origin, destination];
    syncPlannedRoute(route.id, fallbackPath, "static-fallback");
  }
}

async function loadPlannedRoute(routeId) {
  try {
    const response = await fetch(
      `/api/routes/${encodeURIComponent(routeId)}/planned-polyline`,
      { headers: { Accept: "application/json" } }
    );

    if (!response.ok) return;

    const data = await response.json();
    if (data.routePlan && data.routePlan.polyline && data.routePlan.polyline.length >= 2) {
      const leafletPath = data.routePlan.polyline.map(pt => [pt.lat, pt.lng]);
      mapState.plannedRouteLine.setLatLngs(leafletPath);
      mapState.plannedRouteLoaded = true;
    }
  } catch (err) {
    console.error("Failed to load planned route path:", err);
  }
}

async function syncPlannedRoute(routeId, polyline, source) {
  if (!routeId || !Array.isArray(polyline) || polyline.length < 2) return;

  try {
    await fetch(`/api/routes/${encodeURIComponent(routeId)}/planned-polyline`, {
      method: "POST",
      headers: {
        Accept: "application/json",
        "Content-Type": "application/json"
      },
      body: JSON.stringify({ polyline, source })
    });
  } catch (error) {
    console.error("Sync route failed:", error);
  }
}

/* ── Vehicle movement & animation ──────────────────────────────── */

function applyLocationUpdate(payload) {
  const position = {
    lat: Number(payload.lat),
    lng: Number(payload.lng)
  };

  if (!Number.isFinite(position.lat) || !Number.isFinite(position.lng)) return;

  animateVehicleTo(position, Number(payload.heading || 0));
}

function animateVehicleTo(targetPosition, heading) {
  const startPosition = mapState.currentPosition || targetPosition;
  const now = performance.now();
  const elapsedSinceLastUpdate = mapState.lastAnimationAt
    ? now - mapState.lastAnimationAt
    : 900;
  
  // Tweening animation
  const duration = Math.min(Math.max(elapsedSinceLastUpdate * 0.82, 350), 1200);

  if (mapState.animationFrame) {
    cancelAnimationFrame(mapState.animationFrame);
  }

  mapState.lastAnimationAt = now;

  if (!mapState.currentPosition) {
    moveVehicle(targetPosition, heading);
    appendTrailPoint(targetPosition);
    return;
  }

  const startTime = now;

  const frame = (timestamp) => {
    const progress = Math.min((timestamp - startTime) / duration, 1);
    const easedProgress = easeInOutCubic(progress);
    const nextPosition = {
      lat: interpolate(startPosition.lat, targetPosition.lat, easedProgress),
      lng: interpolate(startPosition.lng, targetPosition.lng, easedProgress)
    };

    moveVehicle(nextPosition, heading);

    if (progress < 1) {
      mapState.animationFrame = requestAnimationFrame(frame);
      return;
    }

    appendTrailPoint(targetPosition);
    mapState.animationFrame = null;
  };

  mapState.animationFrame = requestAnimationFrame(frame);
}

function moveVehicle(position, heading) {
  mapState.currentPosition = position;
  
  if (mapState.vehicleMarker) {
    mapState.vehicleMarker.setLatLng([position.lat, position.lng]);
    
    // Rotate the SVG wrapper inside the Leaflet custom icon
    const el = document.getElementById("vehicle-arrow-wrapper");
    if (el) {
      el.style.transform = `rotate(${heading}deg)`;
    }
  }

  if (mapState.autoPan && mapState.map) {
    mapState.map.panTo([position.lat, position.lng]);
  }
}

function appendTrailPoint(position) {
  if (!mapState.vehicleTrail) return;
  const latLngs = mapState.vehicleTrail.getLatLngs();
  latLngs.push([position.lat, position.lng]);

  while (latLngs.length > 80) {
    latLngs.shift();
  }

  mapState.vehicleTrail.setLatLngs(latLngs);
}

/* ── Telemetry updates ─────────────────────────────────────────── */

function updateTelemetry(payload) {
  ui.vehicleId.textContent = payload.vehicleId || "DEMO-VEHICLE-01";
  ui.speed.textContent = `${payload.speedKph || 0} km/h`;
  ui.coordinates.textContent = `${Number(payload.lat).toFixed(5)}, ${Number(
    payload.lng
  ).toFixed(5)}`;
  ui.lastUpdate.textContent = formatTime(payload.emittedAt);
  updateDeviationStatus(payload.deviation);
  updateDeviationLine(payload.deviation);
  updateSignalQuality("strong");
}

function updateDeviationLine(deviation) {
  if (!mapState.map || !mapState.deviationLine || !mapState.currentPosition) return;

  if (!deviation || !deviation.closestPoint) {
    mapState.deviationLine.setLatLngs([]);
    return;
  }

  mapState.deviationLine.setLatLngs([
    [mapState.currentPosition.lat, mapState.currentPosition.lng],
    [deviation.closestPoint.lat, deviation.closestPoint.lng]
  ]);
}

function updateRouteLabels(route) {
  ui.originLabel.textContent = route.origin.label;
  ui.destinationLabel.textContent = route.destination.label;
}

/* ── Alerts & Notifications ────────────────────────────────────── */

async function loadNotifications() {
  try {
    const response = await fetch("/api/notifications?limit=5", {
      headers: { Accept: "application/json" }
    });

    if (!response.ok) throw new Error("Notifications request failed");

    const data = await response.json();
    mapState.notifications = data.notifications || [];
    renderNotifications();
  } catch (error) {
    console.error(error);
    renderNotifications();
  }
}

function prependNotification(notification) {
  mapState.notifications = [
    notification,
    ...mapState.notifications.filter((item) => item.id !== notification.id)
  ].slice(0, 5);
  renderNotifications();
}

function renderNotifications() {
  ui.notificationList.textContent = "";
  ui.notificationCount.textContent = String(mapState.notifications.length);

  if (mapState.notifications.length === 0) {
    const empty = document.createElement("p");
    empty.className = "notification-empty";
    empty.textContent = "No alerts";
    ui.notificationList.appendChild(empty);
    return;
  }

  for (const notification of mapState.notifications) {
    ui.notificationList.appendChild(createNotificationItem(notification));
  }
}

function createNotificationItem(notification) {
  const item = document.createElement("article");
  item.className = "notification-item";
  item.dataset.severity = notification.severity || "warning";

  const type = document.createElement("span");
  type.textContent = notification.severity || "Alert";

  const message = document.createElement("strong");
  message.textContent = notification.message || notification.title || "Alert";

  const time = document.createElement("time");
  time.dateTime = notification.createdAt || "";
  time.textContent = formatTime(notification.createdAt);

  item.append(type, message, time);
  return item;
}

function updateDeviationStatus(deviation) {
  if (!deviation) {
    ui.deviationStatus.textContent = "-";
    ui.deviationStatus.dataset.state = "";
    return;
  }

  if (deviation.isDeviating) {
    ui.deviationStatus.textContent = `${Math.round(deviation.distanceMeters)} m`;
    ui.deviationStatus.dataset.state = "deviating";
    return;
  }

  ui.deviationStatus.textContent = "On route";
  ui.deviationStatus.dataset.state = "on-route";
}

/* ── Utilities ─────────────────────────────────────────────────── */

function fetchConfig() {
  return fetch("/api/config", {
    headers: { Accept: "application/json" }
  }).then(res => {
    if (!res.ok) throw new Error("Config request failed");
    return res.json();
  });
}

function calculateDistanceMeters(p1, p2) {
  const R = 6371000; // earth radius
  const dLat = (p2.lat - p1.lat) * Math.PI / 180;
  const dLng = (p2.lng - p1.lng) * Math.PI / 180;
  const a = Math.sin(dLat/2) * Math.sin(dLat/2) +
            Math.cos(p1.lat * Math.PI / 180) * Math.cos(p2.lat * Math.PI / 180) *
            Math.sin(dLng/2) * Math.sin(dLng/2);
  const c = 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1-a));
  return R * c;
}

function interpolate(start, end, progress) {
  return start + (end - start) * progress;
}

function easeInOutCubic(value) {
  return value < 0.5
    ? 4 * value * value * value
    : 1 - Math.pow(-2 * value + 2, 3) / 2;
}

function formatTime(value) {
  if (!value) return "-";
  return new Intl.DateTimeFormat(undefined, {
    hour: "2-digit",
    minute: "2-digit",
    second: "2-digit"
  }).format(new Date(value));
}

function showMapNotice(message) {
  ui.mapNotice.textContent = message;
  ui.mapNotice.hidden = false;
}
