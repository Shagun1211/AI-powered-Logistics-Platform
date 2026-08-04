/**
 * Geocoding Service (Positionstack)
 *
 * Implements reverse geocoding with in-memory caching.
 * Rounds coordinates to 3 decimal places to reduce API queries.
 */

const cache = new Map();

/**
 * Perform reverse geocoding using Positionstack.
 * @param {number} lat - Latitude
 * @param {number} lng - Longitude
 * @returns {Promise<string|null>} Resolved address or null
 */
async function reverseGeocode(lat, lng) {
  const apiKey = process.env.POSITIONSTACK_API_KEY;
  if (!apiKey) {
    return null;
  }

  // Round to 3 decimal places (~110m grid) to hit cache for nearby points
  const cacheKey = `${lat.toFixed(3)},${lng.toFixed(3)}`;
  if (cache.has(cacheKey)) {
    return cache.get(cacheKey);
  }

  try {
    const url = `http://api.positionstack.com/v1/reverse?access_key=${encodeURIComponent(
      apiKey
    )}&query=${lat},${lng}&limit=1`;

    const response = await fetch(url);
    if (!response.ok) {
      console.error(`Positionstack request failed with status ${response.status}`);
      return null;
    }

    const data = await response.json();
    if (data && data.data && data.data[0]) {
      const address = data.data[0].label || data.data[0].name || "Unknown address";
      cache.set(cacheKey, address);
      return address;
    }
  } catch (error) {
    console.error("Error in Positionstack reverse geocode:", error.message);
  }

  return null;
}

module.exports = {
  reverseGeocode
};
