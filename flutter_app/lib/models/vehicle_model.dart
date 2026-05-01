class VehicleModel {
  final int id, userId;
  final String brand, model;
  final double batteryKwh, ratedRangeKm, startOdometer, currentOdometer;
  final double initialSoc, lastKnownSoc;
  final String purchaseDate;
  final String? carBluetoothName;

  VehicleModel({
    required this.id, required this.userId,
    required this.brand, required this.model,
    required this.batteryKwh, required this.ratedRangeKm,
    required this.startOdometer, required this.currentOdometer,
    required this.initialSoc, required this.lastKnownSoc,
    required this.purchaseDate, this.carBluetoothName,
  });

  factory VehicleModel.fromJson(Map<String, dynamic> j) => VehicleModel(
    id: j['id'], userId: j['user_id'],
    brand: j['brand'], model: j['model'],
    batteryKwh: (j['battery_kwh'] as num).toDouble(),
    ratedRangeKm: (j['rated_range_km'] as num).toDouble(),
    startOdometer: (j['start_odometer'] as num).toDouble(),
    currentOdometer: (j['current_odometer'] as num).toDouble(),
    initialSoc: (j['initial_soc'] as num).toDouble(),
    lastKnownSoc: (j['last_known_soc'] as num).toDouble(),
    purchaseDate: j['purchase_date'],
    carBluetoothName: j['car_bluetooth_name'],
  );

  double get estimatedCurrentRange => (lastKnownSoc / 100) * ratedRangeKm;
}
