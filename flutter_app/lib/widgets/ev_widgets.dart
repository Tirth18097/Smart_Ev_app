import 'package:flutter/material.dart';
import '../utils/constants.dart';

// ── Glowing Card ─────────────────────────────────────────────────────
class GlowCard extends StatelessWidget {
  final Widget child;
  final Color glowColor;
  final double glowRadius;
  final EdgeInsets? padding;
  const GlowCard({super.key, required this.child,
    this.glowColor = kPrimary, this.glowRadius = 8, this.padding});

  @override
  Widget build(BuildContext context) => Container(
    padding: padding ?? const EdgeInsets.all(kPad),
    decoration: BoxDecoration(
      color: kSurface, borderRadius: BorderRadius.circular(kRadius),
      border: Border.all(color: kBorder),
      boxShadow: [BoxShadow(color: glowColor.withOpacity(0.15),
          blurRadius: glowRadius, spreadRadius: 1)],
    ),
    child: child,
  );
}

// ── Stat Tile ────────────────────────────────────────────────────────
class StatTile extends StatelessWidget {
  final String label, value;
  final String? unit;
  final Color color;
  final IconData icon;
  const StatTile({super.key, required this.label, required this.value,
    this.unit, this.color = kPrimary, required this.icon});

  @override
  Widget build(BuildContext context) => GlowCard(
    glowColor: color, padding: const EdgeInsets.all(kPad),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Icon(icon, color: color, size: 18),
        const SizedBox(width: 6),
        Text(label, style: kCaption),
      ]),
      const SizedBox(height: 8),
      RichText(text: TextSpan(children: [
        TextSpan(text: value, style: TextStyle(
          fontSize: 22, fontWeight: FontWeight.w800, color: color)),
        if (unit != null) TextSpan(text: ' $unit',
            style: const TextStyle(fontSize: 12, color: kTextSecondary)),
      ])),
    ]),
  );
}

// ── Section Header ───────────────────────────────────────────────────
class SectionHeader extends StatelessWidget {
  final String title;
  final Widget? action;
  const SectionHeader({super.key, required this.title, this.action});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: kPadSm),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: kTitle),
        if (action != null) action!,
      ],
    ),
  );
}

// ── Gradient Button ──────────────────────────────────────────────────
class GradientButton extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Gradient gradient;
  final bool loading;
  final IconData? icon;
  const GradientButton({super.key, required this.label,
    required this.onTap, this.gradient = kPrimaryGrad,
    this.loading = false, this.icon});

  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: loading ? null : onTap,
    child: Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        gradient: gradient, borderRadius: BorderRadius.circular(kRadius),
      ),
      child: loading
          ? const Center(child: SizedBox(width: 22, height: 22,
              child: CircularProgressIndicator(color: kBg, strokeWidth: 2.5)))
          : Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              if (icon != null) ...[Icon(icon, color: kBg, size: 20), const SizedBox(width: 8)],
              Text(label, style: const TextStyle(
                color: kBg, fontSize: 16, fontWeight: FontWeight.w700)),
            ]),
    ),
  );
}

// ── SOC Arc ──────────────────────────────────────────────────────────
class SocArcWidget extends StatelessWidget {
  final double soc;
  final double size;
  const SocArcWidget({super.key, required this.soc, this.size = 120});

  Color get _color {
    if (soc > 60) return kAccent;
    if (soc > 30) return kWarning;
    return kDanger;
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    width: size, height: size,
    child: Stack(alignment: Alignment.center, children: [
      CircularProgressIndicator(
        value: soc / 100, strokeWidth: 10,
        backgroundColor: kBorder,
        valueColor: AlwaysStoppedAnimation(_color),
      ),
      Column(mainAxisSize: MainAxisSize.min, children: [
        Text('${soc.toInt()}%', style: TextStyle(
          fontSize: size * 0.22, fontWeight: FontWeight.w800, color: _color)),
        Text('SOC', style: kCaption.copyWith(fontSize: 10)),
      ]),
    ]),
  );
}

// ── Chip Badge ───────────────────────────────────────────────────────
class EvChip extends StatelessWidget {
  final String label;
  final Color color;
  const EvChip({super.key, required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withOpacity(0.15),
      borderRadius: BorderRadius.circular(kRadiusSm),
      border: Border.all(color: color.withOpacity(0.4)),
    ),
    child: Text(label, style: TextStyle(color: color,
        fontSize: 11, fontWeight: FontWeight.w600)),
  );
}

// ── Loading Shimmer ──────────────────────────────────────────────────
class ShimmerBox extends StatelessWidget {
  final double w, h;
  const ShimmerBox({super.key, required this.w, required this.h});

  @override
  Widget build(BuildContext context) => Container(
    width: w, height: h,
    decoration: BoxDecoration(
      color: kSurface2, borderRadius: BorderRadius.circular(kRadiusSm)),
  );
}

// ── Info Row ─────────────────────────────────────────────────────────
class InfoRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color? valueColor;
  const InfoRow({super.key, required this.icon,
    required this.label, required this.value, this.valueColor});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 6),
    child: Row(children: [
      Icon(icon, size: 16, color: kTextSecondary),
      const SizedBox(width: 10),
      Expanded(child: Text(label, style: kCaption)),
      Text(value, style: TextStyle(
        color: valueColor ?? kTextPrimary,
        fontWeight: FontWeight.w600, fontSize: 13)),
    ]),
  );
}
