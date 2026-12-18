'use strict';

const { VEHICLE_TYPES, VEHICLE_BASE_RATES } = require('../constants/vehicleTypes.constants');

const BASE_FARE = 100;
// Planning speeds, in km/h. Road routing supplies a car-route duration.
const VEHICLE_SPEEDS = Object.freeze({
  TRUCK: 45, MINI_TRUCK: 50, PICKUP_VAN: 55, TEMPO: 40,
  CONTAINER_TRUCK: 40, REFRIGERATED_TRUCK: 40,
});

const calculateFare = (distanceKm, vehicleType, quantityTonnes = 1, configuredRate) => {
  if (!Number.isFinite(distanceKm) || distanceKm <= 0) throw new Error('Distance must be greater than zero.');
  if (!Number.isFinite(quantityTonnes) || quantityTonnes <= 0) throw new Error('Cargo quantity must be greater than zero.');
  if (!Object.values(VEHICLE_TYPES).includes(vehicleType)) throw new Error('Unsupported vehicle type.');
  const rate = Number.isFinite(configuredRate) && configuredRate > 0
    ? configuredRate : VEHICLE_BASE_RATES[vehicleType];
  const distanceCharge = distanceKm * rate * quantityTonnes;
  return {
    distanceKm, vehicleType, quantityTonnes, baseFare: BASE_FARE,
    ratePerKmPerTonne: rate,
    distanceCharge: Number(distanceCharge.toFixed(2)),
    totalFare: Number((BASE_FARE + distanceCharge).toFixed(2)),
    currency: 'INR',
  };
};

const estimateDurationSeconds = (distanceKm, vehicleType, roadSeconds) => {
  const speed = VEHICLE_SPEEDS[vehicleType];
  if (!speed || !Number.isFinite(distanceKm) || distanceKm <= 0) throw new Error('Invalid route or vehicle.');
  return Math.ceil(Math.max(distanceKm / speed * 3600,
    Number.isFinite(roadSeconds) && roadSeconds > 0 ? roadSeconds : 0));
};

module.exports = { calculateFare, estimateDurationSeconds };
