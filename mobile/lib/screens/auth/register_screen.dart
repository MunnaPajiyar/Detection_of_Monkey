import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/custom_text_field.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullName = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _username = TextEditingController();
  final _password = TextEditingController();
  final _confirmPassword = TextEditingController();
  final _farmName = TextEditingController();
  final _address = TextEditingController();
  final _province = TextEditingController();
  final _district = TextEditingController();
  final _municipality = TextEditingController();
  final _ward = TextEditingController();

  bool _submitting = false;

  @override
  void dispose() {
    for (final c in [_fullName, _phone, _email, _username, _password, _confirmPassword, _farmName, _address, _province, _district, _municipality, _ward]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    if (!_formKey.currentState!.validate()) return;
    if (_password.text != _confirmPassword.text) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.errorPasswordMismatch)));
      return;
    }
    setState(() => _submitting = true);
    final success = await context.read<AuthProvider>().register(
          fullName: _fullName.text.trim(),
          phoneNumber: _phone.text.trim(),
          username: _username.text.trim(),
          password: _password.text,
          confirmPassword: _confirmPassword.text,
          farmName: _farmName.text.trim(),
          email: _email.text.trim(),
          address: _address.text.trim(),
          province: _province.text.trim(),
          district: _district.text.trim(),
          municipality: _municipality.text.trim(),
          ward: _ward.text.trim(),
        );
    if (!mounted) return;
    setState(() => _submitting = false);

    if (success) {
      showDialog(
        context: context,
        builder: (dialogContext) => AlertDialog(
          title: Text(l10n.register),
          content: Text(l10n.registrationPending),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(dialogContext);
                Navigator.pop(context);
              },
              child: Text(l10n.ok),
            ),
          ],
        ),
      );
    } else {
      final message = context.read<AuthProvider>().errorMessage ?? l10n.errorGeneric;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  String? _required(String? v) => (v == null || v.trim().isEmpty) ? AppLocalizations.of(context).errorRequired : null;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.createAccount)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                CustomTextField(controller: _fullName, label: l10n.fullName, prefixIcon: Icons.person_outline_rounded, validator: _required),
                const SizedBox(height: 14),
                CustomTextField(controller: _phone, label: l10n.phoneNumber, prefixIcon: Icons.phone_outlined, keyboardType: TextInputType.phone, validator: _required),
                const SizedBox(height: 14),
                CustomTextField(controller: _email, label: l10n.email, prefixIcon: Icons.email_outlined, keyboardType: TextInputType.emailAddress),
                const SizedBox(height: 14),
                CustomTextField(controller: _username, label: l10n.username, prefixIcon: Icons.alternate_email_rounded, validator: _required),
                const SizedBox(height: 14),
                CustomTextField(controller: _password, label: l10n.password, prefixIcon: Icons.lock_outline_rounded, obscureText: true, validator: _required),
                const SizedBox(height: 14),
                CustomTextField(controller: _confirmPassword, label: l10n.confirmPassword, prefixIcon: Icons.lock_outline_rounded, obscureText: true, validator: _required),
                const Divider(height: 32),
                CustomTextField(controller: _farmName, label: l10n.farmName, prefixIcon: Icons.agriculture_rounded, validator: _required),
                const SizedBox(height: 14),
                CustomTextField(controller: _address, label: l10n.address, prefixIcon: Icons.location_on_outlined),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: CustomTextField(controller: _province, label: l10n.province)),
                    const SizedBox(width: 12),
                    Expanded(child: CustomTextField(controller: _district, label: l10n.district)),
                  ],
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(child: CustomTextField(controller: _municipality, label: l10n.municipality)),
                    const SizedBox(width: 12),
                    Expanded(child: CustomTextField(controller: _ward, label: l10n.ward, keyboardType: TextInputType.number)),
                  ],
                ),
                const SizedBox(height: 28),
                CustomButton(label: l10n.submitRegistration, isLoading: _submitting, onPressed: _submit),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
