import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/ev_widgets.dart';
import '../home/main_shell.dart';

class VehicleSetupScreen extends StatefulWidget {
  final bool isFirstTime;
  const VehicleSetupScreen({super.key, this.isFirstTime = false});
  @override State<VehicleSetupScreen> createState() => _VehicleSetupScreenState();
}

class _VehicleSetupScreenState extends State<VehicleSetupScreen> {
  String? _selectedModel;
  double _batteryKwh = 40.5, _rangeKm = 312;
  double _odometer = 0, _initialSoc = 80;
  DateTime _purchaseDate = DateTime(2023, 1, 1);
  bool _loading = false;

  Future<void> _pickDate() async {
    final d = await showDatePicker(context: context,
      initialDate: _purchaseDate,
      firstDate: DateTime(2015), lastDate: DateTime.now(),
      builder: (ctx, child) => Theme(data: ThemeData.dark().copyWith(
        colorScheme: const ColorScheme.dark(primary: kPrimary, surface: kSurface)), child: child!),
    );
    if (d != null) setState(() => _purchaseDate = d);
  }

  Future<void> _submit() async {
    if (_selectedModel == null) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Please select your EV model')));
      return;
    }
    setState(() => _loading = true);
    try {
      final parts = _selectedModel!.split(' ');
      await ApiService.setupVehicle({
        'brand': parts[0],
        'model': _selectedModel,
        'battery_kwh': _batteryKwh,
        'rated_range_km': _rangeKm,
        'purchase_date': _purchaseDate.toIso8601String().split('T')[0],
        'start_odometer': _odometer,
        'initial_soc': _initialSoc,
      });
      if (!mounted) return;
      Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MainShell()));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: kDanger));
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.isFirstTime ? 'Setup Your EV' : 'Add Vehicle'),
        automaticallyImplyLeading: !widget.isFirstTime),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(kPadLg),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (widget.isFirstTime) ...[
          GlowCard(glowColor: kAccent, child: Row(children: [
            const Icon(Icons.info_outline, color: kAccent),
            const SizedBox(width: 10),
            Expanded(child: Text("Let's set up your vehicle once. Your app will track everything automatically after this.",
                style: kCaption.copyWith(fontSize: 13))),
          ])),
          const SizedBox(height: 20),
        ],

        // Model picker
        const SectionHeader(title: '🚗 Select EV Model'),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(color: kSurface2,
            borderRadius: BorderRadius.circular(kRadius),
            border: Border.all(color: kBorder)),
          child: DropdownButton<String>(
            isExpanded: true, value: _selectedModel,
            dropdownColor: kSurface2, underline: const SizedBox(),
            hint: const Text('Choose your EV model', style: TextStyle(color: kTextSecondary)),
            style: const TextStyle(color: kTextPrimary),
            items: kEvModels.map((m) => DropdownMenuItem(
              value: m['model'] as String,
              child: Text(m['model'] as String),
            )).toList(),
            onChanged: (v) {
              final model = kEvModels.firstWhere((m) => m['model'] == v);
              setState(() {
                _selectedModel = v;
                _batteryKwh = model['battery'] as double;
                _rangeKm = (model['range'] as int).toDouble();
              });
            },
          ),
        ),

        if (_selectedModel != null) ...[
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: GlowCard(glowColor: kPrimary, padding: const EdgeInsets.all(12), child: Column(children: [
              Text('${_batteryKwh} kWh', style: const TextStyle(color: kPrimary, fontSize: 18, fontWeight: FontWeight.w700)),
              const Text('Battery', style: kCaption),
            ]))),
            const SizedBox(width: 12),
            Expanded(child: GlowCard(glowColor: kAccent, padding: const EdgeInsets.all(12), child: Column(children: [
              Text('${_rangeKm.toInt()} km', style: const TextStyle(color: kAccent, fontSize: 18, fontWeight: FontWeight.w700)),
              const Text('Range', style: kCaption),
            ]))),
          ]),
        ],

        const SizedBox(height: 20),
        // Purchase Date
        const SectionHeader(title: '📅 Purchase Date'),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: _pickDate,
          child: GlowCard(padding: const EdgeInsets.all(kPad), child: Row(children: [
            const Icon(Icons.calendar_today, color: kPrimary, size: 20),
            const SizedBox(width: 12),
            Text('${_purchaseDate.day}/${_purchaseDate.month}/${_purchaseDate.year}',
                style: const TextStyle(color: kTextPrimary, fontWeight: FontWeight.w600)),
            const Spacer(),
            const Icon(Icons.chevron_right, color: kTextSecondary),
          ])),
        ),

        const SizedBox(height: 20),
        // Odometer
        SectionHeader(title: '🛣️ Current Odometer: ${_odometer.toInt()} km'),
        Slider(value: _odometer, min: 0, max: 100000,
          divisions: 1000, activeColor: kPrimary, inactiveColor: kBorder,
          onChanged: (v) => setState(() => _odometer = v)),

        const SizedBox(height: 8),
        // Initial SOC
        SectionHeader(title: '🔋 Current Battery Level: ${_initialSoc.toInt()}%'),
        Slider(value: _initialSoc, min: 5, max: 100,
          divisions: 19, activeColor: kAccent, inactiveColor: kBorder,
          onChanged: (v) => setState(() => _initialSoc = v)),

        const SizedBox(height: 32),
        GradientButton(label: widget.isFirstTime ? 'Complete Setup ✓' : 'Save Vehicle',
            onTap: _submit, loading: _loading, icon: Icons.check_circle_outline),
        const SizedBox(height: 20),
      ]),
    ),
  );
}
