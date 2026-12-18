import 'package:flutter_test/flutter_test.dart';
import 'package:agrimove_frontend/models/trip.dart';

void main() {
  test('Trip handles unpopulated references', () {
    final trip = Trip.fromJson({
      '_id': 'trip-1',
      'vehicleId': 'vehicle-1',
      'driverId': 'driver-1',
      'farmerId': 'farmer-1',
      'requestId': 'request-1',
      'bookingId': 'booking-1',
      'providerId': 'provider-1',
      'status': 'IN_PROGRESS',
    });
    expect(trip.id, 'trip-1');
    expect(trip.requestId, 'request-1');
    expect(trip.bookingId, 'booking-1');
    expect(trip.isActive, isTrue);
  });

  test('Trip reads populated references', () {
    final trip = Trip.fromJson({
      '_id': 'trip-2',
      'vehicleId': {'vehicleType': 'TRUCK', 'registrationNumber': 'KA01'},
      'providerId': {'companyName': 'Demo Fleet'},
      'requestId': {
        '_id': 'request-2',
        'cropName': 'Tomato',
        'quantityTonnes': 4
      },
      'status': 'ASSIGNED',
    });
    expect(trip.vehicleType, 'TRUCK');
    expect(trip.companyName, 'Demo Fleet');
    expect(trip.cropName, 'Tomato');
    expect(trip.quantityTonnes, 4);
  });
}
