import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/ev_widgets.dart';
import 'register_screen.dart';
import '../home/main_shell.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> with SingleTickerProviderStateMixin {
  final _emailC = TextEditingController();
  final _passC  = TextEditingController();
  bool _loading = false, _obscure = true;
  late AnimationController _anim;
  late Animation<double> _fade;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    _fade = CurvedAnimation(parent: _anim, curve: Curves.easeOut);
    _anim.forward();
  }

  @override void dispose() { _anim.dispose(); super.dispose(); }

  Future<void> _login() async {
    if (_emailC.text.isEmpty || _passC.text.isEmpty) return;
    setState(() => _loading = true);
    try {
      await ApiService.login(_emailC.text.trim(), _passC.text);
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
    body: FadeTransition(
      opacity: _fade,
      child: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(kPadLg),
          child: Column(children: [
            const SizedBox(height: 48),
            // Logo
            Container(
              width: 80, height: 80,
              decoration: BoxDecoration(
                gradient: kPrimaryGrad,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [BoxShadow(color: kPrimary.withOpacity(0.4), blurRadius: 20)],
              ),
              child: const Icon(Icons.electric_car, color: kBg, size: 44),
            ),
            const SizedBox(height: 24),
            ShaderMask(
              shaderCallback: (b) => kPrimaryGrad.createShader(b),
              child: const Text('SmartEV', style: TextStyle(
                fontSize: 36, fontWeight: FontWeight.w900,
                color: Colors.white, letterSpacing: 2)),
            ),
            const Text('Charge Smart. Drive Further.',
                style: TextStyle(color: kTextSecondary, fontSize: 14)),
            const SizedBox(height: 48),

            GlowCard(child: Column(children: [
              const Text('Welcome Back', style: kTitle),
              const SizedBox(height: 4),
              const Text('Sign in to your account', style: TextStyle(color: kTextSecondary, fontSize: 13)),
              const SizedBox(height: 24),
              TextField(
                controller: _emailC,
                keyboardType: TextInputType.emailAddress,
                style: const TextStyle(color: kTextPrimary),
                decoration: const InputDecoration(
                  labelText: 'Email', prefixIcon: Icon(Icons.email_outlined)),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _passC, obscureText: _obscure,
                style: const TextStyle(color: kTextPrimary),
                decoration: InputDecoration(
                  labelText: 'Password',
                  prefixIcon: const Icon(Icons.lock_outline),
                  suffixIcon: IconButton(
                    icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                        color: kTextSecondary),
                    onPressed: () => setState(() => _obscure = !_obscure),
                  ),
                ),
                onSubmitted: (_) => _login(),
              ),
              const SizedBox(height: 24),
              GradientButton(label: 'Sign In', onTap: _login,
                  loading: _loading, icon: Icons.login),
            ])),

            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Text("Don't have an account? ", style: TextStyle(color: kTextSecondary)),
              GestureDetector(
                onTap: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => const RegisterScreen())),
                child: const Text('Register', style: TextStyle(
                    color: kPrimary, fontWeight: FontWeight.w700)),
              ),
            ]),
          ]),
        ),
      ),
    ),
  );
}
