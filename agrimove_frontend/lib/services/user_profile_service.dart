import '../core/api_client.dart';

class UserProfileService {
  static Future<Map<String, dynamic>> getProfile() =>
      ApiClient.get('/users/me');

  static Future<Map<String, dynamic>> updateProfile(
          Map<String, dynamic> fields) =>
      ApiClient.patch('/users/me', body: fields);

  static Future<Map<String, dynamic>> updateAddress(
          Map<String, dynamic> fields) =>
      ApiClient.patch('/users/me/address', body: fields);
}
