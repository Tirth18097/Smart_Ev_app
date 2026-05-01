import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/ev_widgets.dart';
import '../auth/login_screen.dart';
import '../auth/vehicle_setup_screen.dart';
import '../battery/charge_log_sheet.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? _user, _vehicle, _health;
  bool _loading = true;

  @override void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final u = await ApiService.getMe();
      final v = await ApiService.getMyVehicle();
      final h = await ApiService.getBatteryHealth();
      setState(() { _user = u; _vehicle = v; _health = h; _loading = false; });
    } catch (_) { setState(() => _loading = false); }
  }

  void _logout() async {
    await ApiService.clearToken();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(context,
        MaterialPageRoute(builder: (_) => const LoginScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Profile'), actions: [
      IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
    ]),
    body: _loading
      ? const Center(child: CircularProgressIndicator(color: kPrimary))
      : RefreshIndicator(color: kPrimary, onRefresh: _load,
          child: ListView(padding: const EdgeInsets.all(kPadLg), children: [
            // User card
            GlowCard(glowColor: kPrimary, child: Row(children: [
              Container(width: 56, height: 56,
                decoration: BoxDecoration(gradient: kPrimaryGrad, shape: BoxShape.circle),
                child: const Icon(Icons.person, color: kBg, size: 30)),
              const SizedBox(width: 16),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_user?['name'] ?? '—', style: kTitle),
                Text(_user?['email'] ?? '—', style: kCaption),
                const SizedBox(height: 4),
                Text('Member since ${(_user?['created_at'] ?? '').toString().split('T').first}',
                    style: kCaption.copyWith(fontSize: 11)),
              ])),
            ])),
            const SizedBox(height: 16),

            // Vehicle Card
            if (_vehicle != null) ...[
              const SectionHeader(title: '🚗 My Vehicle'),
              const SizedBox(height: 8),
              GlowCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                  Expanded(child: Text(_vehicle!['model'] ?? '—',
                      style: const TextStyle(color: kPrimary, fontWeight: FontWeight.w700, fontSize: 15))),
                  TextButton(onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const VehicleSetupScreen())),
                    child: const Text('Change', style: TextStyle(color: kTextSecondary, fontSize: 12))),
                ]),
                const Divider(color: kBorder),
                InfoRow(icon: Icons.battery_full, label: 'Battery Capacity',
                    value: '${_vehicle!['battery_kwh']} kWh', valueColor: kPrimary),
                InfoRow(icon: Icons.speed, label: 'Rated Range',
                    value: '${_vehicle!['rated_range_km']} km', valueColor: kAccent),
                InfoRow(icon: Icons.straighten, label: 'Total Distance',
                    value: '${(_vehicle!['current_odometer'] as num).toInt()} km', valueColor: kTextPrimary),
                InfoRow(icon: Icons.calendar_today, label: 'Purchase Date',
                    value: _vehicle!['purchase_date'], valueColor: kTextPrimary),
              ])),
              const SizedBox(height: 16),
            ],

            // Battery Health Summary
            if (_health != null) ...[
              const SectionHeader(title: '🔋 Battery Summary'),
              const SizedBox(height: 8),
              GlowCard(child: Column(children: [
                InfoRow(icon: Icons.health_and_safety, label: 'State of Health',
                    value: '${_health!['soh_percent']}%',
                    valueColor: (_health!['soh_percent'] as num) >= 85 ? kAccent
                        : (_health!['soh_percent'] as num) >= 70 ? kWarning : kDanger),
                InfoRow(icon: Icons.refresh, label: 'Charge Cycles',
                    value: '${_health!['total_cycles']} / 1500', valueColor: kPrimary),
                InfoRow(icon: Icons.schedule, label: 'Est. Life Remaining',
                    value: '${_health!['years_remaining']} years', valueColor: kWarning),
                InfoRow(icon: Icons.drive_eta, label: 'Driving Score',
                    value: '${((_health!['avg_driving_score']) as num).toInt()}/100', valueColor: kPrimary),
                InfoRow(icon: Icons.bolt, label: 'Habit Rating',
                    value: _health!['habit_label'], valueColor: kAccent),
              ])),
              const SizedBox(height: 16),
            ],

            // Quick Actions
            const SectionHeader(title: '⚡ Quick Actions'),
            const SizedBox(height: 8),
            _actionTile(Icons.battery_charging_full, 'Log Charging Session', kPrimary, () {
              showModalBottomSheet(context: context, isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => ChargeLogSheet(
                  currentSoc: (_vehicle?['last_known_soc'] as num?)?.toDouble() ?? 80,
                  onLogged: _load));
            }),
            _actionTile(Icons.directions_car, 'Change Vehicle', kAccent, () => Navigator.push(
                context, MaterialPageRoute(builder: (_) => const VehicleSetupScreen()))),
            _actionTile(Icons.info_outline, 'About SmartEV', kTextSecondary, () {
              showAboutDialog(context: context, applicationName: 'SmartEV',
                applicationVersion: '2.0.0',
                applicationLegalese: 'Shah & Anchor Kutchhi Engineering College\nMini Project - Sem 6');
            }),
            const SizedBox(height: 8),
            _actionTile(Icons.logout, 'Sign Out', kDanger, _logout),
            const SizedBox(height: 24),

            // Footer
            Center(child: Column(children: [
              const Text('SmartEV v2.0', style: kCaption),
              const Text('Shah & Anchor Kutchhi Engineering College', style: kCaption),
              const SizedBox(height: 4),
              ShaderMask(shaderCallback: (b) => kPrimaryGrad.createShader(b),
                child: const Text('Made with ❤️ by Team TY09',
                    style: TextStyle(color: Colors.white, fontSize: 12))),
            ])),
          ])),
  );

  Widget _actionTile(IconData icon, String label, Color color, VoidCallback onTap) =>
    GestureDetector(onTap: onTap, child: Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(kPad),
      decoration: BoxDecoration(color: kSurface2, borderRadius: BorderRadius.circular(kRadius),
          border: Border.all(color: kBorder)),
      child: Row(children: [
        Icon(icon, color: color, size: 20), const SizedBox(width: 14),
        Expanded(child: Text(label, style: TextStyle(color: color == kTextSecondary ? kTextPrimary : color,
            fontWeight: FontWeight.w600))),
        const Icon(Icons.chevron_right, color: kTextSecondary, size: 20),
      ]),
    ));
}
