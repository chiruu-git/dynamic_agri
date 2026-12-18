'use strict';

// Match the booked vehicle to its recorded recommendation. Missing ranks
// cannot establish whether the first recommendation was accepted.
const bookedVehicleRanks = (bookings) => bookings.flatMap((booking) => {
  const matches = Array.isArray(booking.matching_results) ? booking.matching_results : [];
  const match = matches.find((entry) => {
    const id = entry?.vehicleId?._id || entry?.vehicleId?.id || entry?.vehicleId;
    return id != null && String(id) === String(booking.vehicle_id);
  });
  const rank = Number(match?.rank);
  return Number.isInteger(rank) && rank > 0 ? [rank] : [];
});

const buildEvaluationSummary = (results) => {
  const multi = results.B3_MULTIFACTOR;
  const lines = [];
  if (multi.bookingCount) {
    lines.push(`Multi-factor matching was used for ${multi.bookingCount} completed booking(s).`);
    if (multi.avgMatchingScore.count) lines.push(`Average matching score: ${multi.avgMatchingScore.mean}/100.`);
    if (multi.rankedBookingCount) {
      lines.push(`The top recommendation was booked in ${multi.recommendationAcceptanceRate} of ${multi.rankedBookingCount} bookings with a recorded rank.`);
    }
  }
  if (results.B1_NEAREST.bookingCount) {
    lines.push(`Nearest-vehicle baseline was used for ${results.B1_NEAREST.bookingCount} booking(s).`);
  }
  if (results.B2_CHEAPEST.bookingCount) {
    lines.push(`Cheapest-vehicle baseline was used for ${results.B2_CHEAPEST.bookingCount} booking(s).`);
  }
  return lines.join(' ') || 'No matching-mode data is available to summarize.';
};

module.exports = { bookedVehicleRanks, buildEvaluationSummary };
