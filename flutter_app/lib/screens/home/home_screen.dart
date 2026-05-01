import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../services/location_service.dart';
import '../../services/trip_tracker.dart';
import '../../utils/constants.dart';
import '../../widgets/ev_widgets.dart';
import '../battery/charge_log_sheet.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Map<String, dynamic>? _vehicle, _health;
  double _currentSoc = 80;
  bool _loading = true;
  double _temperature = 28;
  final _tracker = TripTracker();

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final v = await ApiService.getMyVehicle();
      final h = await ApiService.getBatteryHealth();
      setState(() {
        _vehicle = v; _health = h;
        _currentSoc = (v['last_known_soc'] as num).toDouble();
        _loading = false;
      });
    } catch (_) { setState(() => _loading = false); }
  }

  void _toggleTrip() async {
    if (_tracker.isTracking) {
      final result = await _tracker.stopTrip(_currentSoc, _temperature);
      if (result != null && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('✅ Trip saved!'), backgroundColor: kAccent));
        _load();
      }
    } else {
      _tracker.startTrip(_currentSoc);
      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('🚗 Trip tracking started'), backgroundColor: kPrimary));
    }
  }

  void _showChargeLog() => showModalBottomSheet(
    context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
    builder: (_) => ChargeLogSheet(currentSoc: _currentSoc, onLogged: _load));

  @override
  Widget build(BuildContext context) {
    final soh = _health?['soh_percent'] ?? 100.0;
    final sohColor = soh >= 85 ? kAccent : soh >= 70 ? kWarning : kDanger;

    return Scaffold(
      body: SafeArea(
        child: _loading
          ? const Center(child: CircularProgressIndicator(color: kPrimary))
          : RefreshIndicator(color: kPrimary, onRefresh: _load,
              child: ListView(padding: const EdgeInsets.all(kPadLg), children: [
                // Header
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    ShaderMask(shaderCallback: (b) => kPrimaryGrad.createShader(b),
                      child: const Text('SmartEV', style: TextStyle(
                        fontSize: 24, fontWeight: FontWeight.w900, color: Colors.white))),
                    Text(_vehicle?['model'] ?? 'Setup your vehicle',
                        style: kCaption),
                  ]),
                  GestureDetector(
                    onTap: _showChargeLog,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(gradient: kPrimaryGrad,
                          borderRadius: BorderRadius.circular(kRadius)),
                      child: const Row(children: [
                        Icon(Icons.add, color: kBg, size: 16),
                        SizedBox(width: 4),
                        Text('Log Charge', style: TextStyle(
                            color: kBg, fontSize: 12, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  ),
                ]),
                const SizedBox(height: 20),

                // Main SOC + Health Card
                GlowCard(glowColor: kPrimary, glowRadius: 20, child: Column(children: [
                  Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                    SocArcWidget(soc: _currentSoc, size: 110),
                    Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text('Battery Health', style: kCaption),
                      Text('${soh.toStringAsFixed(1)}%',
                          style: TextStyle(fontSize: 32, fontWeight: FontWeight.w900, color: sohColor)),
                      EvChip(label: _health?['health_status'] ?? 'N/A', color: sohColor),
                      const SizedBox(height: 8),
                      Text('Range: ${_health?['current_range_km'] ?? '—'} km',
                          style: const TextStyle(color: kTextSecondary, fontSize: 13)),
                    ]),
                  ]),
                  const SizedBox(height: 16),
                  // SOC Slider
                  Row(children: [
                    const Icon(Icons.battery_full, color: kTextSecondary, size: 16),
                    Expanded(child: Slider(
                      value: _currentSoc, min: 0, max: 100, divisions: 100,
                      activeColor: _currentSoc > 50 ? kAccent : _currentSoc > 20 ? kWarning : kDanger,
                      inactiveColor: kBorder,
                      onChanged: (v) => setState(() => _currentSoc = v),
                    )),
                    Text('${_currentSoc.toInt()}%', style: const TextStyle(
                        color: kTextPrimary, fontWeight: FontWeight.w600)),
                  ]),
                  Text('Adjust your current battery level', style: kCaption.copyWith(fontSize: 11)),
                ])),
                const SizedBox(height: 16),

                // Stats Row
                Row(children: [
                  Expanded(child: StatTile(label: 'Cycles', icon: Icons.refresh,
                      value: '${_health?['total_cycles'] ?? 0}',
                      unit: '/ 1500', color: kPrimary)),
                  const SizedBox(width: 12),
                  Expanded(child: StatTile(label: 'Total KM', icon: Icons.speed,
                      value: '${((_health?['total_km'] ?? 0) as num).toInt()}',
                      unit: 'km', color: kAccent)),
                ]),
                const SizedBox(height: 12),
                Row(children: [
                  Expanded(child: StatTile(label: 'Est. Life Left', icon: Icons.schedule,
                      value: '${_health?['years_remaining'] ?? '—'}',
                      unit: 'yrs', color: kWarning)),
                  const SizedBox(width: 12),
                  Expanded(child: StatTile(label: 'Driving Score', icon: Icons.emoji_events,
                      value: '${((_health?['avg_driving_score'] ?? 85) as num).toInt()}',
                      unit: '/ 100', color: kPrimary)),
                ]),
                const SizedBox(height: 20),

                // Trip Tracking Card
                GlowCard(glowColor: _tracker.isTracking ? kAccent : kBorder, child: Column(children: [
                  Row(children: [
                    Container(width: 10, height: 10, decoration: BoxDecoration(
                      color: _tracker.isTracking ? kAccent : kTextSecondary,
                      shape: BoxShape.circle)),
                    const SizedBox(width: 8),
                    Text(_tracker.isTracking ? 'Trip In Progress' : 'GPS Trip Tracker',
                        style: kTitle.copyWith(fontSize: 16)),
                  ]),
                  const SizedBox(height: 12),
                  if (_tracker.isTracking) ...[
                    Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                      Column(children: [
                        Text('${_tracker.distanceKm.toStringAsFixed(1)} km',
                            style: const TextStyle(color: kAccent, fontSize: 20, fontWeight: FontWeight.w800)),
                        const Text('Distance', style: kCaption),
                      ]),
                      Column(children: [
                        Text('${_tracker.drivingScore.toStringAsFixed(0)}',
                            style: const TextStyle(color: kPrimary, fontSize: 20, fontWeight: FontWeight.w800)),
                        const Text('Drive Score', style: kCaption),
                      ]),
                    ]),
                    const SizedBox(height: 12),
                  ] else
                    const Text('Start tracking to automatically log distance, speed & driving style.',
                        style: TextStyle(color: kTextSecondary, fontSize: 13)),
                  const SizedBox(height: 12),
                  GradientButton(
                    label: _tracker.isTracking ? '⏹ Stop Trip' : '▶ Start Trip',
                    onTap: _toggleTrip,
                    gradient: _tracker.isTracking ? kDangerGrad : kGreenGrad,
                  ),
                ])),
                const SizedBox(height: 20),

                // Degradation Factors
                if (_health != null) ...[
                  const SectionHeader(title: '⚡ Degradation Factors'),
                  const SizedBox(height: 8),
                  GlowCard(child: Column(children: [
                    _factorRow('Cycle Aging', _health!['degradation_factors']['cycle_aging'], kPrimary),
                    _factorRow('Calendar Aging', _health!['degradation_factors']['calendar_aging'], kWarning),
                    _factorRow('Fast Charging Stress', _health!['degradation_factors']['fast_charging'], kDanger),
                    _factorRow('Temperature Stress', _health!['degradation_factors']['temperature_stress'], Colors.orange),
                    _factorRow('Driving Style', _health!['degradation_factors']['driving_style'], kAccent),
                  ])),
                ],
              ])),
      ),
    );
  }

  Widget _factorRow(String label, dynamic value, Color color) {
    final val = (value as num).toDouble();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: kCaption),
          Text('${val.toStringAsFixed(1)}%', style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
        ]),
        const SizedBox(height: 4),
        LinearProgressIndicator(value: (val / 10).clamp(0, 1),
          backgroundColor: kBorder, valueColor: AlwaysStoppedAnimation(color),
          minHeight: 5, borderRadius: BorderRadius.circular(4)),
      ]),
    );
  }
}
