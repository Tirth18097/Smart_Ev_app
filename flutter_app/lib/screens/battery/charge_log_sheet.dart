import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/ev_widgets.dart';

class ChargeLogSheet extends StatefulWidget {
  final double currentSoc;
  final VoidCallback onLogged;
  const ChargeLogSheet({super.key, required this.currentSoc, required this.onLogged});
  @override State<ChargeLogSheet> createState() => _ChargeLogSheetState();
}

class _ChargeLogSheetState extends State<ChargeLogSheet> {
  double _socAfter = 80;
  String _chargerType = 'AC_slow';
  bool _loading = false;

  Future<void> _submit() async {
    setState(() => _loading = true);
    try {
      await ApiService.logCharge({
        'soc_before': widget.currentSoc,
        'soc_after': _socAfter,
        'charger_type': _chargerType,
      });
      if (!mounted) return;
      Navigator.pop(context);
      widget.onLogged();
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('✅ Charge session logged!'), backgroundColor: kAccent));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: kDanger));
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: kSurface, borderRadius: BorderRadius.vertical(top: Radius.circular(kRadiusLg))),
    padding: EdgeInsets.fromLTRB(kPadLg, kPadLg, kPadLg,
        MediaQuery.of(context).viewInsets.bottom + kPadLg),
    child: Column(mainAxisSize: MainAxisSize.min, children: [
      Container(width: 40, height: 4, decoration: BoxDecoration(
          color: kBorder, borderRadius: BorderRadius.circular(2))),
      const SizedBox(height: 16),
      const Text('Log Charging Session', style: kTitle),
      const SizedBox(height: 4),
      const Text('2 taps — takes 5 seconds', style: TextStyle(color: kTextSecondary, fontSize: 12)),
      const SizedBox(height: 24),

      Row(children: [
        Expanded(child: Column(children: [
          Text('Before', style: kCaption),
          Text('${widget.currentSoc.toInt()}%',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: kDanger)),
        ])),
        const Icon(Icons.arrow_forward, color: kTextSecondary),
        Expanded(child: Column(children: [
          Text('After', style: kCaption),
          Text('${_socAfter.toInt()}%',
              style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w800, color: kAccent)),
        ])),
      ]),
      const SizedBox(height: 12),

      // SOC After Slider
      Text('Charged to: ${_socAfter.toInt()}%',
          style: const TextStyle(color: kTextSecondary, fontSize: 13)),
      Slider(value: _socAfter, min: 20, max: 100, divisions: 16,
        activeColor: kAccent, inactiveColor: kBorder,
        onChanged: (v) => setState(() => _socAfter = v)),
      const SizedBox(height: 16),

      // Charger Type
      const Align(alignment: Alignment.centerLeft,
          child: Text('Charger Type Used:', style: TextStyle(color: kTextSecondary, fontSize: 13))),
      const SizedBox(height: 10),
      Row(children: kChargerTypes.entries.map((e) {
        final selected = _chargerType == e.key;
        final color = e.value['color'] as Color;
        return Expanded(child: GestureDetector(
          onTap: () => setState(() => _chargerType = e.key),
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: selected ? color.withOpacity(0.2) : kSurface2,
              borderRadius: BorderRadius.circular(kRadius),
              border: Border.all(color: selected ? color : kBorder, width: selected ? 2 : 1),
            ),
            child: Column(children: [
              Text(e.value['icon'] as String, style: const TextStyle(fontSize: 20)),
              const SizedBox(height: 4),
              Text(e.value['label'] as String,
                  style: TextStyle(color: selected ? color : kTextSecondary,
                      fontSize: 11, fontWeight: FontWeight.w600)),
              Text(e.value['speed'] as String,
                  style: const TextStyle(color: kTextSecondary, fontSize: 10)),
            ]),
          ),
        ));
      }).toList()),
      const SizedBox(height: 24),

      GradientButton(label: 'Save Session', onTap: _submit, loading: _loading,
          icon: Icons.save_outlined, gradient: kGreenGrad),
    ]),
  );
}
