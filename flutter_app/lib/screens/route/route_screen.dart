import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../services/location_service.dart';
import '../../utils/constants.dart';
import '../../widgets/ev_widgets.dart';

class RouteScreen extends StatefulWidget {
  const RouteScreen({super.key});
  @override State<RouteScreen> createState() => _RouteScreenState();
}

class _RouteScreenState extends State<RouteScreen> {
  double _soc = 60;
  Map<String, dynamic>? _result, _vehicle;
  bool _loading = false, _loadingVehicle = true;
  double _userLat = 19.0760, _userLng = 72.8777;

  @override void initState() { super.initState(); _init(); }

  Future<void> _init() async {
    try {
      final v = await ApiService.getMyVehicle();
      setState(() {
        _vehicle = v;
        _soc = (v['last_known_soc'] as num).toDouble();
        _loadingVehicle = false;
      });
    } catch (_) { setState(() => _loadingVehicle = false); }
    final pos = await LocationService.getCurrentLocation();
    if (pos != null) setState(() { _userLat = pos.latitude; _userLng = pos.longitude; });
  }

  Future<void> _findBestStations() async {
    setState(() { _loading = true; _result = null; });
    try {
      final data = await ApiService.getBestStations(_userLat, _userLng, _soc);
      setState(() { _result = data; _loading = false; });
    } catch (e) {
      setState(() => _loading = false);
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: kDanger));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Smart Routing')),
    body: _loadingVehicle
      ? const Center(child: CircularProgressIndicator(color: kPrimary))
      : SingleChildScrollView(
          padding: const EdgeInsets.all(kPadLg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Vehicle info
            if (_vehicle != null) GlowCard(glowColor: kPrimary, child: Row(children: [
              const Icon(Icons.electric_car, color: kPrimary, size: 32),
              const SizedBox(width: 12),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_vehicle!['model'] ?? '—', style: const TextStyle(
                    color: kTextPrimary, fontWeight: FontWeight.w700)),
                Text('Range: ${_vehicle!['rated_range_km']} km | Battery: ${_vehicle!['battery_kwh']} kWh',
                    style: kCaption),
              ])),
              SocArcWidget(soc: _soc, size: 70),
            ])),
            const SizedBox(height: 20),

            // SOC Input
            SectionHeader(title: '🔋 Current Battery: ${_soc.toInt()}%'),
            Slider(value: _soc, min: 5, max: 100, divisions: 19,
              activeColor: _soc > 50 ? kAccent : _soc > 25 ? kWarning : kDanger,
              inactiveColor: kBorder,
              onChanged: (v) => setState(() => _soc = v)),

            // Range estimate
            Container(padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(color: kSurface2, borderRadius: BorderRadius.circular(kRadiusSm)),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('Estimated range remaining:', style: kCaption),
                Text('${((_soc / 100) * ((_vehicle?['rated_range_km'] as num?)?.toDouble() ?? 300)).toStringAsFixed(0)} km',
                    style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w700)),
              ])),
            const SizedBox(height: 20),

            GradientButton(label: '⚡ Find Best Charging Stations',
              onTap: _findBestStations, loading: _loading, icon: Icons.search),
            const SizedBox(height: 24),

            if (_result != null) ...[
              // Stats row
              Row(children: [
                Expanded(child: StatTile(icon: Icons.ev_station, label: 'Reachable',
                    value: '${_result!['reachable_count']}', color: kAccent,
                    unit: '/ ${_result!['total_stations']}')),
                const SizedBox(width: 12),
                Expanded(child: StatTile(icon: Icons.straighten, label: 'Range Left',
                    value: '${_result!['remaining_range_km']}', unit: 'km', color: kPrimary)),
              ]),
              const SizedBox(height: 16),

              // Best picks
              const SectionHeader(title: '🏆 Recommended Stations'),
              const SizedBox(height: 8),
              _stationCard('⭐ Best Overall', _result!['best_overall'], kPrimary),
              _stationCard('⚡ Fastest Route', _result!['fastest'], kWarning),
              _stationCard('💰 Most Affordable', _result!['cheapest'], kAccent),
              _stationCard('🌿 Most Green', _result!['greenest'], Colors.green),

              const SizedBox(height: 16),
              const SectionHeader(title: '📋 All Reachable Stations'),
              const SizedBox(height: 8),
              ...(_result!['all_stations'] as List).map((s) => _compactCard(s)),
            ],
          ]),
        ),
  );

  Widget _stationCard(String tag, dynamic s, Color accent) {
    if (s == null) return const SizedBox();
    final canReach = s['reachable'] == true;
    return GlowCard(glowColor: accent, padding: const EdgeInsets.all(kPad),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          EvChip(label: tag, color: accent),
          EvChip(label: canReach ? '✓ Reachable' : '✗ Too Far',
              color: canReach ? kAccent : kDanger),
        ]),
        const SizedBox(height: 10),
        Text(s['name'] ?? '—', style: const TextStyle(color: kTextPrimary,
            fontWeight: FontWeight.w700, fontSize: 15)),
        Text(s['address'] ?? '', style: kCaption),
        const Divider(color: kBorder, height: 20),
        Row(children: [
          _routeStat(Icons.straighten, '${s['distance_km']} km'),
          _routeStat(Icons.drive_eta, '${s['travel_minutes']} min drive'),
          _routeStat(Icons.timer, '${s['wait_minutes']} min wait'),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          _routeStat(Icons.payments, '₹${s['price_per_kwh']}/kWh'),
          _routeStat(Icons.eco, '${s['green_score'].toStringAsFixed(0)}% green'),
          _routeStat(Icons.ev_station, '${s['available_slots']} slots free'),
        ]),
        const SizedBox(height: 12),
        GradientButton(label: 'Get Route', onTap: () {},
            gradient: LinearGradient(colors: [accent, accent.withOpacity(0.6)]),
            icon: Icons.navigation),
      ]));
  }

  Widget _compactCard(dynamic s) => Container(
    margin: const EdgeInsets.only(bottom: 8),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: kSurface2, borderRadius: BorderRadius.circular(kRadius),
        border: Border.all(color: kBorder)),
    child: Row(children: [
      Icon(Icons.ev_station, color: s['reachable'] == true ? kAccent : kTextSecondary, size: 20),
      const SizedBox(width: 10),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(s['name'] ?? '', style: const TextStyle(color: kTextPrimary,
            fontWeight: FontWeight.w600, fontSize: 13), maxLines: 1, overflow: TextOverflow.ellipsis),
        Text('${s['distance_km']} km • ${s['travel_minutes']}+${s['wait_minutes']} min • ₹${s['price_per_kwh']}/kWh',
            style: kCaption.copyWith(fontSize: 11)),
      ])),
      Text('${s['available_slots']} free',
          style: TextStyle(color: s['available_slots'] > 0 ? kAccent : kDanger,
              fontWeight: FontWeight.w600, fontSize: 12)),
    ]),
  );

  Widget _routeStat(IconData icon, String val) => Expanded(child: Row(children: [
    Icon(icon, size: 13, color: kTextSecondary), const SizedBox(width: 3),
    Flexible(child: Text(val, style: kCaption.copyWith(fontSize: 11), overflow: TextOverflow.ellipsis)),
  ]));
}
