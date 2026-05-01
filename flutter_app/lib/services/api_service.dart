import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/constants.dart';

class ApiService {
  static String? _token;

  static Future<String?> getToken() async {
    _token ??= (await SharedPreferences.getInstance()).getString('token');
    return _token;
  }

  static Future<void> saveToken(String token) async {
    _token = token;
    (await SharedPreferences.getInstance()).setString('token', token);
  }

  static Future<void> clearToken() async {
    _token = null;
    (await SharedPreferences.getInstance()).remove('token');
  }

  static Future<Map<String, String>> _headers() async {
    final t = await getToken();
    return {
      'Content-Type': 'application/json',
      if (t != null) 'Authorization': 'Bearer $t',
    };
  }

  static Future<dynamic> get(String path) async {
    final res = await http.get(Uri.parse('$kBaseUrl$path'), headers: await _headers());
    return _handle(res);
  }

  static Future<dynamic> post(String path, Map<String, dynamic> body) async {
    final res = await http.post(Uri.parse('$kBaseUrl$path'),
        headers: await _headers(), body: jsonEncode(body));
    return _handle(res);
  }

  static dynamic _handle(http.Response res) {
    final data = jsonDecode(res.body);
    if (res.statusCode >= 200 && res.statusCode < 300) {
      if (data is Map) return Map<String, dynamic>.from(data);
      return data;
    }
    throw Exception(data is Map ? data['detail'] ?? 'Request failed (${res.statusCode})' : 'Request failed (${res.statusCode})');
  }

  // ── Auth ──────────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> register(String name, String email, String pass) async {
    final r = await post('/auth/register', {'name': name, 'email': email, 'password': pass});
    await saveToken(r['access_token']); return r;
  }

  static Future<Map<String, dynamic>> login(String email, String pass) async {
    final r = await post('/auth/login', {'email': email, 'password': pass});
    await saveToken(r['access_token']); return r;
  }

  static Future<Map<String, dynamic>> getMe() async => await get('/auth/me');

  // ── Vehicle ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getMyVehicle() async => await get('/vehicle/my');

  static Future<Map<String, dynamic>> setupVehicle(Map<String, dynamic> data) async =>
      await post('/vehicle/setup', data);

  static Future<Map<String, dynamic>> logTrip(Map<String, dynamic> data) async =>
      await post('/vehicle/trip/log', data);

  static Future<Map<String, dynamic>> getTrips() async => await get('/vehicle/trips');

  // ── Battery ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getBatteryHealth() async => await get('/battery/health');

  static Future<Map<String, dynamic>> logCharge(Map<String, dynamic> data) async =>
      await post('/battery/log', data);

  static Future<Map<String, dynamic>> getBatteryTips() async => await get('/battery/tips');

  static Future<Map<String, dynamic>> getChargeSessions() async => await get('/battery/sessions');

  // ── Stations ──────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getAllStations() async => await get('/stations/all');

  static Future<Map<String, dynamic>> getNearbyStations(double lat, double lng) async =>
      await get('/stations/nearby?lat=$lat&lng=$lng&radius_km=30');

  static Future<Map<String, dynamic>> getStationDetail(int id) async => await get('/stations/$id');

  // ── Routing ───────────────────────────────────────────────────────
  static Future<Map<String, dynamic>> getBestStations(double lat, double lng, double soc) async =>
      await get('/routing/best-stations?lat=$lat&lng=$lng&soc=$soc');

  static Future<Map<String, dynamic>> getRouteToStation(
      double fromLat, double fromLng, double toLat, double toLng, double soc) async =>
      await get('/routing/route-to-station?from_lat=$fromLat&from_lng=$fromLng&to_lat=$toLat&to_lng=$toLng&soc=$soc');
}
