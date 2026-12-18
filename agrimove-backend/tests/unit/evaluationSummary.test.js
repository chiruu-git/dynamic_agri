'use strict';

const { bookedVehicleRanks, buildEvaluationSummary } = require('../../src/modules/evaluation/evaluationSummary');

test('uses the booked vehicle rank and excludes missing recommendations', () => {
  expect(bookedVehicleRanks([
    { vehicle_id: 'a', matching_results: [{ vehicleId: 'b', rank: 1 }, { vehicleId: 'a', rank: 2 }] },
    { vehicle_id: 'c', matching_results: [{ vehicleId: { _id: 'c' }, rank: 1 }] },
    { vehicle_id: 'd', matching_results: [{ vehicleId: 'x', rank: 1 }] },
    { vehicle_id: 'e', matching_results: null },
  ])).toEqual([2, 1]);
});

test('summarizes coverage alongside recommendation acceptance', () => {
  const text = buildEvaluationSummary({
    B3_MULTIFACTOR: { bookingCount: 3, avgMatchingScore: { count: 2, mean: 85 },
      rankedBookingCount: 2, recommendationAcceptanceRate: '50%' },
    B1_NEAREST: { bookingCount: 1 }, B2_CHEAPEST: { bookingCount: 0 },
  });
  expect(text).toContain('50% of 2 bookings with a recorded rank');
  expect(text).toContain('Nearest-vehicle baseline');
});
