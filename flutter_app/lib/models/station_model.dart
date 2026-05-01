class StationModel {
  final int id;
  final String name, address, chargerTypes;
  final double lat, lng, pricePerKwh, greenScore, rating;
  final int totalSlots, availableSlots;
  final double? distanceKm;
  final int? travelMinutes;

  StationModel({
    required this.id, required this.name, required this.address,
    required this.chargerTypes, required this.lat, required this.lng,
    required this.pricePerKwh, required this.greenScore,
    required this.rating, required this.totalSlots, required this.availableSlots,
    this.distanceKm, this.travelMinutes,
  });

  factory StationModel.fromJson(Map<String, dynamic> j) => StationModel(
    id: j['id'], name: j['name'], address: j['address'] ?? '',
    chargerTypes: j['charger_types'] ?? '',
    lat: (j['lat'] as num).toDouble(), lng: (j['lng'] as num).toDouble(),
    pricePerKwh: (j['price_per_kwh'] as num).toDouble(),
    greenScore: (j['green_score'] as num).toDouble(),
    rating: (j['rating'] as num).toDouble(),
    totalSlots: j['total_slots'], availableSlots: j['available_slots'],
    distanceKm: j['distance_km'] != null ? (j['distance_km'] as num).toDouble() : null,
    travelMinutes: j['travel_minutes'],
  );

  List<String> get chargerList => chargerTypes.split(',');
  bool get hasDcFast => chargerTypes.contains('DC_fast');
  double get occupancyRate => 1 - (availableSlots / (totalSlots == 0 ? 1 : totalSlots));
}
