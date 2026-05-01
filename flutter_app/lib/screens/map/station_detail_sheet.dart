import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/ev_widgets.dart';
import '../../models/station_model.dart';

class StationDetailSheet extends StatefulWidget {
  final StationModel station;
  const StationDetailSheet({super.key, required this.station});
  @override State<StationDetailSheet> createState() => _StationDetailSheetState();
}

class _StationDetailSheetState extends State<StationDetailSheet> {
  Map<String, dynamic>? _detail;
  bool _loading = true;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    try {
      final d = await ApiService.getStationDetail(widget.station.id);
      setState(() { _detail = d; _loading = false; });
    } catch (_) { setState(() => _loading = false); }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.station;
    final avail = s.availableSlots; final total = s.totalSlots;
    final availColor = avail == 0 ? kDanger : avail < total / 2 ? kWarning : kAccent;

    return Container(
      height: MediaQuery.of(context).size.height * 0.75,
      decoration: const BoxDecoration(color: kSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(kRadiusLg))),
      child: Column(children: [
        // Handle
        const SizedBox(height: 8),
        Container(width: 40, height: 4, decoration: BoxDecoration(
            color: kBorder, borderRadius: BorderRadius.circular(2))),
        const SizedBox(height: 12),

        Expanded(child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: kPadLg),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            // Header
            Text(s.name, style: kTitle),
            Text(s.address, style: kCaption),
            const SizedBox(height: 16),

            // Slots
            GlowCard(glowColor: availColor, child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                Column(children: [
                  Text('$avail', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: availColor)),
                  const Text('Available', style: kCaption),
                ]),
                Container(width: 1, height: 50, color: kBorder),
                Column(children: [
                  Text('$total', style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w900, color: kTextPrimary)),
                  const Text('Total Slots', style: kCaption),
                ]),
                Container(width: 1, height: 50, color: kBorder),
                Column(children: [
                  Text('${s.rating}⭐', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: kWarning)),
                  const Text('Rating', style: kCaption),
                ]),
              ],
            )),
            const SizedBox(height: 12),

            // Info
            GlowCard(child: Column(children: [
              InfoRow(icon: Icons.payments_outlined, label: 'Price',
                  value: '₹${s.pricePerKwh}/kWh', valueColor: kAccent),
              InfoRow(icon: Icons.eco_outlined, label: 'Green Score',
                  value: '${s.greenScore.toInt()}%', valueColor: kAccent),
              InfoRow(icon: Icons.directions_car, label: 'Distance',
                  value: s.distanceKm != null ? '${s.distanceKm!.toStringAsFixed(1)} km' : '—',
                  valueColor: kPrimary),
              InfoRow(icon: Icons.timer_outlined, label: 'Travel Time',
                  value: s.travelMinutes != null ? '~${s.travelMinutes} min' : '—',
                  valueColor: kPrimary),
            ])),
            const SizedBox(height: 12),

            // Charger types
            const Text('Charger Types', style: kTitle),
            const SizedBox(height: 8),
            Wrap(spacing: 8, children: s.chargerList.map((ct) {
              final info = kChargerTypes[ct.trim()];
              if (info == null) return const SizedBox();
              return EvChip(label: '${info['icon']} ${info['label']} (${info['speed']})',
                  color: info['color'] as Color);
            }).toList()),
            const SizedBox(height: 16),

            // 24hr Congestion Chart
            if (!_loading && _detail?['hourly_congestion'] != null) ...[
              const Text('24hr Congestion Forecast', style: kTitle),
              const SizedBox(height: 4),
              const Text('Based on historical usage patterns', style: kCaption),
              const SizedBox(height: 12),
              SizedBox(height: 140, child: BarChart(_congestionChart(
                  List<double>.from(_detail!['hourly_congestion'])))),
            ] else if (_loading)
              const Center(child: CircularProgressIndicator(color: kPrimary)),

            const SizedBox(height: 24),
          ]),
        )),

        // Navigate button
        Padding(padding: const EdgeInsets.all(kPadLg),
          child: GradientButton(
            label: '🗺 Get Directions in Google Maps',
            icon: Icons.navigation_outlined,
            onTap: () async {
              final s = widget.station;
              final uri = Uri.parse(
                'https://www.google.com/maps/dir/?api=1'
                '&destination=${s.lat},${s.lng}'
                '&travelmode=driving',
              );
              if (await canLaunchUrl(uri)) {
                await launchUrl(uri, mode: LaunchMode.externalApplication);
              }
            },
          )),
      ]),
    );
  }

  BarChartData _congestionChart(List<double> hours) => BarChartData(
    alignment: BarChartAlignment.spaceAround,
    maxY: 1.0,
    barTouchData: BarTouchData(enabled: false),
    titlesData: FlTitlesData(
      bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 20,
        getTitlesWidget: (v, _) => v.toInt() % 6 == 0
          ? Text('${v.toInt()}h', style: kCaption.copyWith(fontSize: 9))
          : const SizedBox())),
      leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
      rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
    ),
    gridData: const FlGridData(show: false),
    borderData: FlBorderData(show: false),
    barGroups: hours.asMap().entries.map((e) => BarChartGroupData(
      x: e.key,
      barRods: [BarChartRodData(
        toY: e.value,
        color: e.value > 0.7 ? kDanger : e.value > 0.4 ? kWarning : kAccent,
        width: 8, borderRadius: BorderRadius.circular(3),
      )],
    )).toList(),
  );
}
