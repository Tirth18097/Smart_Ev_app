import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:percent_indicator/percent_indicator.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/ev_widgets.dart';
import 'charge_log_sheet.dart';

class BatteryScreen extends StatefulWidget {
  const BatteryScreen({super.key});
  @override State<BatteryScreen> createState() => _BatteryScreenState();
}

class _BatteryScreenState extends State<BatteryScreen> with SingleTickerProviderStateMixin {
  Map<String, dynamic>? _health, _vehicle;
  List<dynamic> _tips = [];
  bool _loading = true;
  late TabController _tabs;

  @override
  void initState() {
    super.initState();
    _tabs = TabController(length: 3, vsync: this);
    _load();
  }
  @override void dispose() { _tabs.dispose(); super.dispose(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final h = await ApiService.getBatteryHealth();
      final v = await ApiService.getMyVehicle();
      final t = await ApiService.getBatteryTips();
      setState(() { _health = h; _vehicle = v;
        _tips = t['tips'] ?? []; _loading = false; });
    } catch (_) { setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final soh = (_health?['soh_percent'] ?? 100.0) as num;
    final sohColor = soh >= 85 ? kAccent : soh >= 70 ? kWarning : kDanger;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Battery Intelligence'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
          IconButton(icon: const Icon(Icons.add_circle_outline),
            onPressed: () => showModalBottomSheet(
              context: context, isScrollControlled: true, backgroundColor: Colors.transparent,
              builder: (_) => ChargeLogSheet(
                currentSoc: (_vehicle?['last_known_soc'] as num?)?.toDouble() ?? 80,
                onLogged: _load))),
        ],
        bottom: TabBar(controller: _tabs, indicatorColor: kPrimary,
          labelColor: kPrimary, unselectedLabelColor: kTextSecondary,
          tabs: const [Tab(text: 'Health'), Tab(text: 'Analytics'), Tab(text: 'Tips')]),
      ),
      body: _loading
        ? const Center(child: CircularProgressIndicator(color: kPrimary))
        : TabBarView(controller: _tabs, children: [
            _buildHealthTab(soh, sohColor),
            _buildAnalyticsTab(),
            _buildTipsTab(),
          ]),
    );
  }

  Widget _buildHealthTab(num soh, Color sohColor) => RefreshIndicator(
    color: kPrimary, onRefresh: _load,
    child: ListView(padding: const EdgeInsets.all(kPadLg), children: [
      // Big SOH Gauge
      GlowCard(glowColor: sohColor, glowRadius: 24, child: Column(children: [
        CircularPercentIndicator(
          radius: 80, lineWidth: 14, percent: soh / 100,
          center: Column(mainAxisSize: MainAxisSize.min, children: [
            Text('${soh.toStringAsFixed(1)}%',
                style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900, color: sohColor)),
            const Text('Health', style: kCaption),
          ]),
          progressColor: sohColor, backgroundColor: kBorder,
          circularStrokeCap: CircularStrokeCap.round,
          animation: true, animationDuration: 1200,
        ),
        const SizedBox(height: 12),
        EvChip(label: _health?['health_status'] ?? '—', color: sohColor),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
          _miniStat('Original Range', '${_health?['original_range_km'] ?? '—'} km', kTextSecondary),
          Container(width: 1, height: 40, color: kBorder),
          _miniStat('Current Range', '${_health?['current_range_km'] ?? '—'} km', kPrimary),
          Container(width: 1, height: 40, color: kBorder),
          _miniStat('Range Lost', '${_health?['range_lost_km'] ?? '—'} km', kDanger),
        ]),
      ])),
      const SizedBox(height: 16),

      // Cycle Progress
      GlowCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Row(children: [Icon(Icons.refresh, color: kPrimary, size: 18), SizedBox(width: 8),
          Text('Battery Cycles', style: kTitle)]),
        const SizedBox(height: 16),
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text('Used: ${_health?['total_cycles'] ?? 0}',
              style: const TextStyle(color: kTextPrimary, fontWeight: FontWeight.w700)),
          Text('Max: ${_health?['max_cycles'] ?? 1500}', style: kCaption),
        ]),
        const SizedBox(height: 8),
        LinearProgressIndicator(
          value: ((_health?['total_cycles'] ?? 0) as num) / ((_health?['max_cycles'] ?? 1500) as num),
          backgroundColor: kBorder, minHeight: 10,
          valueColor: const AlwaysStoppedAnimation(kPrimary),
          borderRadius: BorderRadius.circular(5),
        ),
        const SizedBox(height: 8),
        Text('${_health?['cycles_remaining'] ?? '—'} cycles remaining',
            style: kCaption),
      ])),
      const SizedBox(height: 12),

      // Key Stats Grid
      GridView.count(shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
        crossAxisCount: 2, mainAxisSpacing: 12, crossAxisSpacing: 12, childAspectRatio: 1.5,
        children: [
          StatTile(icon: Icons.straighten, label: 'Total KM', color: kAccent,
              value: '${((_health?['total_km'] ?? 0) as num).toInt()}', unit: 'km'),
          StatTile(icon: Icons.schedule, label: 'Est. Life Left', color: kWarning,
              value: '${_health?['years_remaining'] ?? '—'}', unit: 'yrs'),
          StatTile(icon: Icons.thermostat, label: 'Avg Temp', color: Colors.orange,
              value: '${_health?['avg_temperature'] ?? '—'}', unit: '°C'),
          StatTile(icon: Icons.bolt, label: 'Fast Charge %', color: kDanger,
              value: '${_health?['fast_charge_ratio'] ?? 0}', unit: '%'),
        ],
      ),
      const SizedBox(height: 12),

      // Habit Score
      GlowCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text('Charging Habits', style: kTitle),
          Text(_health?['habit_label'] ?? '—',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
        ]),
        const SizedBox(height: 12),
        InfoRow(icon: Icons.flash_on, label: 'DC Fast Charges',
            value: '${_health?['fast_charge_ratio'] ?? 0}%',
            valueColor: ((_health?['fast_charge_ratio'] ?? 0) as num) > 30 ? kDanger : kAccent),
        InfoRow(icon: Icons.battery_charging_full, label: 'Overcharges (>95%)',
            value: '${_health?['overcharge_count'] ?? 0}',
            valueColor: ((_health?['overcharge_count'] ?? 0) as num) > 2 ? kWarning : kAccent),
        InfoRow(icon: Icons.battery_alert, label: 'Deep Discharges (<10%)',
            value: '${_health?['deep_discharge_count'] ?? 0}',
            valueColor: ((_health?['deep_discharge_count'] ?? 0) as num) > 1 ? kDanger : kAccent),
        InfoRow(icon: Icons.drive_eta, label: 'Avg Driving Score',
            value: '${((_health?['avg_driving_score'] ?? 85) as num).toInt()}/100',
            valueColor: kPrimary),
      ])),
    ]),
  );

  Widget _buildAnalyticsTab() => ListView(padding: const EdgeInsets.all(kPadLg), children: [
    // Degradation Pie-style breakdown
    GlowCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Degradation Breakdown', style: kTitle),
      const SizedBox(height: 16),
      if (_health?['degradation_factors'] != null) ...[
        _degFactor('Cycle Aging', _health!['degradation_factors']['cycle_aging'], kPrimary),
        _degFactor('Calendar Aging', _health!['degradation_factors']['calendar_aging'], kWarning),
        _degFactor('Fast Charging', _health!['degradation_factors']['fast_charging'], kDanger),
        _degFactor('Temperature', _health!['degradation_factors']['temperature_stress'], Colors.orange),
        _degFactor('Driving Style', _health!['degradation_factors']['driving_style'], kAccent),
      ],
    ])),
    const SizedBox(height: 16),

    // Simulated efficiency chart
    GlowCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('Efficiency Trend (Wh/km)', style: kTitle),
      const SizedBox(height: 4),
      const Text('Increasing = more degradation', style: kCaption),
      const SizedBox(height: 16),
      SizedBox(height: 160, child: LineChart(_efficiencyChart())),
    ])),
    const SizedBox(height: 16),

    // Summary table
    GlowCard(child: Column(children: [
      InfoRow(icon: Icons.battery_full, label: 'Battery Capacity',
          value: '${_vehicle?['battery_kwh'] ?? '—'} kWh', valueColor: kPrimary),
      InfoRow(icon: Icons.today, label: 'Battery Age',
          value: '${_health?['battery_age_days'] ?? '—'} days', valueColor: kTextPrimary),
      InfoRow(icon: Icons.charging_station, label: 'Total Charges',
          value: '${_health?['total_charges'] ?? 0}', valueColor: kPrimary),
      InfoRow(icon: Icons.electric_car, label: 'Rated Range',
          value: '${_vehicle?['rated_range_km'] ?? '—'} km', valueColor: kAccent),
    ])),
  ]);

  Widget _buildTipsTab() => ListView(padding: const EdgeInsets.all(kPadLg), children: [
    GlowCard(glowColor: kAccent, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Row(children: [Icon(Icons.lightbulb, color: kWarning), SizedBox(width: 8),
        Text('Smart Tips', style: kTitle)]),
      const SizedBox(height: 16),
      ..._tips.map((tip) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(padding: const EdgeInsets.all(kPad),
          decoration: BoxDecoration(color: kSurface2, borderRadius: BorderRadius.circular(kRadius)),
          child: Text(tip.toString(), style: const TextStyle(color: kTextPrimary, fontSize: 14, height: 1.5))),
      )),
    ])),
    const SizedBox(height: 16),
    GlowCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('🎯 Best Practices', style: kTitle),
      const SizedBox(height: 12),
      _tipItem('Keep battery between 20% – 80%', kAccent),
      _tipItem('Use AC slow charging daily', kPrimary),
      _tipItem('Avoid extreme temperatures', kWarning),
      _tipItem('Smooth acceleration saves battery', kAccent),
      _tipItem('Full charge only for long trips', kTextSecondary),
    ])),
  ]);

  Widget _miniStat(String label, String value, Color color) => Column(children: [
    Text(value, style: TextStyle(color: color, fontSize: 16, fontWeight: FontWeight.w800)),
    Text(label, style: kCaption.copyWith(fontSize: 10)),
  ]);

  Widget _degFactor(String label, dynamic value, Color color) {
    final val = (value as num).toDouble().clamp(0, 10);
    return Padding(padding: const EdgeInsets.symmetric(vertical: 5), child:
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          Text(label, style: kCaption),
          Text('${(value as num).toStringAsFixed(2)}%',
              style: TextStyle(color: color, fontWeight: FontWeight.w600, fontSize: 12)),
        ]),
        const SizedBox(height: 4),
        LinearProgressIndicator(value: val / 10, backgroundColor: kBorder,
          valueColor: AlwaysStoppedAnimation(color), minHeight: 6,
          borderRadius: BorderRadius.circular(4)),
      ]));
  }

  Widget _tipItem(String text, Color dotColor) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(children: [
      Container(width: 8, height: 8, decoration: BoxDecoration(color: dotColor, shape: BoxShape.circle)),
      const SizedBox(width: 10),
      Expanded(child: Text(text, style: const TextStyle(color: kTextPrimary, fontSize: 13))),
    ]));

  LineChartData _efficiencyChart() {
    final points = [14.2, 14.5, 14.8, 15.1, 15.0, 15.3, 15.6, 15.9];
    return LineChartData(
      gridData: FlGridData(show: true, drawVerticalLine: false,
        getDrawingHorizontalLine: (_) => FlLine(color: kBorder, strokeWidth: 1)),
      titlesData: FlTitlesData(
        bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 28,
          getTitlesWidget: (v, _) => Text('M${v.toInt()+1}',
              style: kCaption.copyWith(fontSize: 10)))),
        leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 36,
          getTitlesWidget: (v, _) => Text('${v.toStringAsFixed(0)}',
              style: kCaption.copyWith(fontSize: 10)))),
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      ),
      borderData: FlBorderData(show: false),
      lineBarsData: [LineChartBarData(
        spots: points.asMap().entries.map((e) => FlSpot(e.key.toDouble(), e.value)).toList(),
        isCurved: true, color: kPrimary, barWidth: 3, dotData: const FlDotData(show: false),
        belowBarData: BarAreaData(show: true, color: kPrimary.withOpacity(0.1)),
      )],
    );
  }
}
