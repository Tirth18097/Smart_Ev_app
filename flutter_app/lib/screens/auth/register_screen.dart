import 'package:flutter/material.dart';
import '../../services/api_service.dart';
import '../../utils/constants.dart';
import '../../widgets/ev_widgets.dart';
import '../home/main_shell.dart';
import 'vehicle_setup_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameC  = TextEditingController();
  final _emailC = TextEditingController();
  final _passC  = TextEditingController();
  bool _loading = false, _obscure = true;

  Future<void> _register() async {
    if (_nameC.text.isEmpty || _emailC.text.isEmpty || _passC.text.isEmpty) return;
    setState(() => _loading = true);
    try {
      await ApiService.register(_nameC.text.trim(), _emailC.text.trim(), _passC.text);
      if (!mounted) return;
      Navigator.pushReplacement(context,
          MaterialPageRoute(builder: (_) => const VehicleSetupScreen(isFirstTime: true)));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString()), backgroundColor: kDanger));
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Create Account')),
    body: SingleChildScrollView(
      padding: const EdgeInsets.all(kPadLg),
      child: Column(children: [
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: kPrimaryGrad,
            borderRadius: BorderRadius.circular(kRadiusLg),
          ),
          child: const Icon(Icons.person_add, color: kBg, size: 36),
        ),
        const SizedBox(height: 24),
        GlowCard(child: Column(children: [
          const Text('Join SmartEV', style: kTitle),
          const SizedBox(height: 20),
          TextField(controller: _nameC, style: const TextStyle(color: kTextPrimary),
            decoration: const InputDecoration(labelText: 'Full Name',
                prefixIcon: Icon(Icons.person_outline))),
          const SizedBox(height: 12),
          TextField(controller: _emailC, keyboardType: TextInputType.emailAddress,
            style: const TextStyle(color: kTextPrimary),
            decoration: const InputDecoration(labelText: 'Email',
                prefixIcon: Icon(Icons.email_outlined))),
          const SizedBox(height: 12),
          TextField(controller: _passC, obscureText: _obscure,
            style: const TextStyle(color: kTextPrimary),
            decoration: InputDecoration(
              labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(
                icon: Icon(_obscure ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    color: kTextSecondary),
                onPressed: () => setState(() => _obscure = !_obscure),
              ),
            )),
          const SizedBox(height: 20),
          GradientButton(label: 'Create Account', onTap: _register,
              loading: _loading, icon: Icons.electric_car),
        ])),
        const SizedBox(height: 20),
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Text('Already have an account? ', style: TextStyle(color: kTextSecondary)),
          GestureDetector(onTap: () => Navigator.pop(context),
            child: const Text('Sign In',
                style: TextStyle(color: kPrimary, fontWeight: FontWeight.w700))),
        ]),
      ]),
    ),
  );
}
