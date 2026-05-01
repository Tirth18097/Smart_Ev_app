import 'package:flutter/material.dart';

// ── API ──────────────────────────────────────────────────────────────
// const String kBaseUrl = 'http://10.0.2.2:8000'; // emulator
const String kBaseUrl = 'http://localhost:8000'; // web/chrome
// const String kBaseUrl = 'http://YOUR_IP:8000'; // real device

// ── Brand Colors ─────────────────────────────────────────────────────
const Color kPrimary      = Color(0xFF00E5FF);   // electric cyan
const Color kPrimaryDark  = Color(0xFF00B8D4);
const Color kAccent       = Color(0xFF69FF47);   // neon green
const Color kWarning      = Color(0xFFFFD600);   // amber
const Color kDanger       = Color(0xFFFF1744);   // red
const Color kBg           = Color(0xFF0A0E1A);   // deep navy
const Color kSurface      = Color(0xFF111827);   // dark card
const Color kSurface2     = Color(0xFF1A2235);   // lighter card
const Color kBorder       = Color(0xFF1E2D40);
const Color kTextPrimary  = Color(0xFFE8F4FD);
const Color kTextSecondary= Color(0xFF7B8FA6);

// ── Gradients ────────────────────────────────────────────────────────
const LinearGradient kPrimaryGrad = LinearGradient(
  colors: [Color(0xFF00E5FF), Color(0xFF0077FF)],
  begin: Alignment.topLeft, end: Alignment.bottomRight,
);
const LinearGradient kGreenGrad = LinearGradient(
  colors: [Color(0xFF69FF47), Color(0xFF00E5FF)],
  begin: Alignment.topLeft, end: Alignment.bottomRight,
);
const LinearGradient kDangerGrad = LinearGradient(
  colors: [Color(0xFFFF1744), Color(0xFFFF6D00)],
  begin: Alignment.topLeft, end: Alignment.bottomRight,
);

// ── Text Styles ──────────────────────────────────────────────────────
const TextStyle kHeadline = TextStyle(
  fontFamily: 'Rajdhani', fontSize: 28,
  fontWeight: FontWeight.w700, color: kTextPrimary, letterSpacing: 1.0,
);
const TextStyle kTitle = TextStyle(
  fontFamily: 'Rajdhani', fontSize: 20,
  fontWeight: FontWeight.w600, color: kTextPrimary,
);
const TextStyle kBody = TextStyle(
  fontSize: 14, color: kTextPrimary, height: 1.5,
);
const TextStyle kCaption = TextStyle(
  fontSize: 12, color: kTextSecondary,
);

// ── Radius ───────────────────────────────────────────────────────────
const double kRadius    = 16;
const double kRadiusLg  = 24;
const double kRadiusSm  =  8;

// ── Spacing ──────────────────────────────────────────────────────────
const double kPad   = 16;
const double kPadLg = 24;
const double kPadSm =  8;

// ── Charger Types ────────────────────────────────────────────────────
const Map<String, Map<String, dynamic>> kChargerTypes = {
  'AC_slow':  {'label': 'AC Slow',  'speed': '3.3 kW',  'icon': '🔌', 'color': Color(0xFF69FF47)},
  'AC_fast':  {'label': 'AC Fast',  'speed': '7.2 kW',  'icon': '⚡', 'color': Color(0xFFFFD600)},
  'DC_fast':  {'label': 'DC Fast',  'speed': '50+ kW',  'icon': '🚀', 'color': Color(0xFFFF6D00)},
};

// ── EV Models ────────────────────────────────────────────────────────
const List<Map<String,dynamic>> kEvModels = [
  {'model':'Tata Nexon EV (40.5 kWh)',  'battery':40.5, 'range':312},
  {'model':'Tata Nexon EV Max (60 kWh)','battery':60.0, 'range':437},
  {'model':'Tata Tiago EV (24 kWh)',    'battery':24.0, 'range':315},
  {'model':'MG ZS EV (50.3 kWh)',       'battery':50.3, 'range':461},
  {'model':'Ather 450X',                'battery':3.7,  'range':146},
  {'model':'Ola S1 Pro',                'battery':4.0,  'range':181},
  {'model':'Hyundai IONIQ 5',           'battery':72.6, 'range':631},
  {'model':'BYD Atto 3',               'battery':60.5, 'range':521},
];
