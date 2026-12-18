'use strict';

// Public OSM services are intended for light local/demo use. Requests are
// serialized and spaced apart, and results are cached to reduce repeat calls.
const CACHE_TTL = 24 * 60 * 60 * 1000;
const cache = new Map();
let queue = Promise.resolve();
let lastRequestAt = 0;
const userAgent = 'AgriMove-Local/1.0 (+https://github.com/chiruu-git/dynamic_agri)';

const cached = async (key, load) => {
  const entry = cache.get(key);
  if (entry && Date.now() - entry.at < CACHE_TTL) return entry.value;
  const value = await load();
  if (cache.size >= 500) cache.delete(cache.keys().next().value);
  cache.set(key, { at: Date.now(), value });
  return value;
};

const publicFetch = (url) => {
  const task = queue.then(async () => {
    const delay = Math.max(0, 1100 - (Date.now() - lastRequestAt));
    if (delay) await new Promise((resolve) => setTimeout(resolve, delay));
    lastRequestAt = Date.now();
    const response = await fetch(url, {
      headers: { 'User-Agent': userAgent, Accept: 'application/json' },
      signal: AbortSignal.timeout(12000),
    });
    if (!response.ok) throw new Error('The public routing service is unavailable. Try again later.');
    return response.json();
  });
  queue = task.catch(() => {});
  return task;
};

const waypoint = (location) => {
  const coordinates = location?.coordinates;
  if (Array.isArray(coordinates) && coordinates.length === 2 &&
      coordinates.every(Number.isFinite) &&
      Math.abs(coordinates[0]) <= 180 && Math.abs(coordinates[1]) <= 90) {
    return { coordinates, label: location.address || coordinates.join(', ') };
  }
  if (typeof location?.address !== 'string' || !location.address.trim()) {
    throw new Error('Enter a pickup and destination address.');
  }
  return null;
};

const geocode = async (location) => {
  const point = waypoint(location);
  if (point) return point;
  const address = location.address.trim();
  return cached('geo:' + address.toLowerCase(), async () => {
    const url = new URL('https://nominatim.openstreetmap.org/search');
    url.search = new URLSearchParams({ q: address, format: 'jsonv2', limit: '1', countrycodes: 'in' });
    const results = await publicFetch(url);
    if (!Array.isArray(results) || !results[0]) {
      throw new Error('Address not found. Include the village or city and state.');
    }
    const coordinates = [Number(results[0].lon), Number(results[0].lat)];
    if (!coordinates.every(Number.isFinite)) throw new Error('Invalid address result.');
    return { coordinates, label: results[0].display_name || address };
  });
};

const googleWaypoint = (location) => {
  const point = waypoint(location);
  if (point) {
    const [longitude, latitude] = point.coordinates;
    return { location: { latLng: { latitude, longitude } } };
  }
  return { address: location.address.trim() };
};

const getRoadDistanceKm = async (pickup, destination) => {
  if (process.env.GOOGLE_MAPS_API_KEY) {
    const response = await fetch('https://routes.googleapis.com/directions/v2:computeRoutes', {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'X-Goog-Api-Key': process.env.GOOGLE_MAPS_API_KEY,
        'X-Goog-FieldMask': 'routes.distanceMeters,routes.duration',
      },
      body: JSON.stringify({
        origin: googleWaypoint(pickup), destination: googleWaypoint(destination),
        travelMode: 'DRIVE', routingPreference: 'TRAFFIC_UNAWARE',
      }),
      signal: AbortSignal.timeout(15000),
    });
    if (!response.ok) throw new Error('The configured routing service is unavailable.');
    const route = (await response.json()).routes?.[0];
    if (!route || !Number.isFinite(route.distanceMeters)) throw new Error('No driving route was found.');
    return {
      distanceKm: Number((route.distanceMeters / 1000).toFixed(2)),
      durationSeconds: Number.parseFloat(route.duration) || null,
      pickupLabel: pickup.address, destinationLabel: destination.address, source: 'Google Routes',
    };
  }

  const origin = await geocode(pickup);
  const target = await geocode(destination);
  const coordinates = origin.coordinates.join(',') + ';' + target.coordinates.join(',');
  const route = await cached('route:' + coordinates, async () => {
    const result = await publicFetch(
      'https://router.project-osrm.org/route/v1/driving/' + coordinates + '?overview=false'
    );
    if (result.code !== 'Ok' || !Number.isFinite(result.routes?.[0]?.distance)) {
      throw new Error('No driving route was found between these addresses.');
    }
    return result.routes[0];
  });
  return {
    distanceKm: Number((route.distance / 1000).toFixed(2)),
    durationSeconds: Math.round(route.duration),
    pickupLabel: origin.label, destinationLabel: target.label,
    source: 'OpenStreetMap / OSRM',
  };
};

module.exports = { getRoadDistanceKm };
