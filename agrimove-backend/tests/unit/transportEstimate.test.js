'use strict';

const { calculateFare, estimateDurationSeconds } = require('../../src/services/pricingService');
const { quoteRequestSchema } = require('../../src/modules/transportRequests/transportRequest.validator');

describe('transport estimates', () => {
  test('prices by distance, cargo and vehicle type', () => {
    expect(calculateFare(100, 'TRUCK', 2).totalFare).toBe(2500);
    expect(calculateFare(100, 'TEMPO', 2).totalFare).toBe(1500);
    expect(calculateFare(100, 'TRUCK', 2, 20).totalFare).toBe(4100);
  });

  test('uses the slower of road duration and vehicle planning speed', () => {
    expect(estimateDurationSeconds(90, 'TRUCK', 3600)).toBe(7200);
    expect(estimateDurationSeconds(90, 'TRUCK', 9000)).toBe(9000);
    expect(() => estimateDurationSeconds(90, 'UNKNOWN', 0)).toThrow();
  });

  test('rejects incomplete or invalid quote inputs', () => {
    const input = {
      pickupLocation: { address: 'Kolar' }, destination: { address: 'Bengaluru' },
      preferredVehicleType: 'TRUCK', quantityTonnes: 0.001,
    };
    expect(quoteRequestSchema.safeParse(input).success).toBe(true);
    expect(quoteRequestSchema.safeParse({ ...input, quantityTonnes: 0 }).success).toBe(false);
    expect(quoteRequestSchema.safeParse({ ...input, preferredVehicleType: 'UNKNOWN' }).success).toBe(false);
    expect(quoteRequestSchema.safeParse({ ...input, destination: { address: '' } }).success).toBe(false);
  });
});
