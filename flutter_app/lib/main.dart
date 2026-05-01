import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'utils/app_theme.dart';
import 'utils/constants.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/main_shell.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  runApp(const SmartEvApp());
}

class SmartEvApp extends StatelessWidget {
  const SmartEvApp({super.key});

  @override
  Widget build(BuildContext context) {
    final app = MaterialApp(
      title: 'SmartEV',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      home: const SplashScreen(),
    );

    // On web: wrap in a phone-sized frame centered on screen
    if (kIsWeb) {
      return MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData(scaffoldBackgroundColor: const Color(0xFF050810)),
        home: Scaffold(
          backgroundColor: const Color(0xFF050810),
          body: Center(
            child: Container(
              width: 390,
              height: double.infinity,
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(0),
                boxShadow: [
                  BoxShadow(
                    color: kPrimary.withOpacity(0.3),
                    blurRadius: 40,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: app,
            ),
          ),
        ),
      );
    }

    return app;
  }
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});
  @override State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late Animation<double> _scale, _fade;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1200));
    _scale = Tween<double>(begin: 0.5, end: 1.0)
        .animate(CurvedAnimation(parent: _ctrl, curve: Curves.elasticOut));
    _fade = CurvedAnimation(parent: _ctrl, curve: Curves.easeIn);
    _ctrl.forward();
    _navigate();
  }

  @override void dispose() { _ctrl.dispose(); super.dispose(); }

  Future<void> _navigate() async {
    await Future.delayed(const Duration(seconds: 2));
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('token');
    if (!mounted) return;
    Navigator.pushReplacement(context, MaterialPageRoute(
      builder: (_) => token != null ? const MainShell() : const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: kBg,
    body: Center(child: FadeTransition(
      opacity: _fade,
      child: ScaleTransition(
        scale: _scale,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 100, height: 100,
            decoration: BoxDecoration(
              gradient: kPrimaryGrad, borderRadius: BorderRadius.circular(28),
              boxShadow: [BoxShadow(color: kPrimary.withOpacity(0.5), blurRadius: 30, spreadRadius: 5)],
            ),
            child: const Icon(Icons.electric_car, color: kBg, size: 56)),
          const SizedBox(height: 20),
          ShaderMask(
            shaderCallback: (b) => kPrimaryGrad.createShader(b),
            child: const Text('SmartEV', style: TextStyle(
              fontSize: 42, fontWeight: FontWeight.w900,
              color: Colors.white, letterSpacing: 3)),
          ),
          const SizedBox(height: 6),
          const Text('Charge Smart. Drive Further.',
              style: TextStyle(color: kTextSecondary, fontSize: 14, letterSpacing: 1)),
          const SizedBox(height: 40),
          const SizedBox(width: 24, height: 24,
            child: CircularProgressIndicator(color: kPrimary, strokeWidth: 2)),
        ]),
      ),
    )),
  );
}
