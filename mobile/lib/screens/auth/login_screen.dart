import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../themes/app_colors.dart';
import '../../widgets/common/custom_button.dart';
import '../../widgets/common/custom_text_field.dart';
import '../home_shell.dart';
import 'register_screen.dart';

enum _LoginPersona { farmer, admin }

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  _LoginPersona _persona = _LoginPersona.farmer;

  @override
  void dispose() {
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final auth = context.read<AuthProvider>();
    final success = await auth.login(_usernameController.text.trim(), _passwordController.text);
    if (!mounted) return;
    if (success) {
      Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (_) => const HomeShell()));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(auth.errorMessage ?? AppLocalizations.of(context).errorInvalidCredentials)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(color: AppColors.primaryGreen.withOpacity(0.12), shape: BoxShape.circle),
                    child: const Icon(Icons.shield_moon_rounded, size: 48, color: AppColors.primaryGreen),
                  ),
                ),
                const SizedBox(height: 16),
                Text(AppConstants.appName, style: Theme.of(context).textTheme.headlineSmall, textAlign: TextAlign.center),
                const SizedBox(height: 4),
                Text(
                  AppConstants.appTagline,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.grey),
                ),
                const SizedBox(height: 32),
                SegmentedButton<_LoginPersona>(
                  segments: [
                    ButtonSegment(value: _LoginPersona.farmer, label: Text(l10n.loginAsFarmer), icon: const Icon(Icons.agriculture_rounded)),
                    ButtonSegment(value: _LoginPersona.admin, label: Text(l10n.loginAsAdmin), icon: const Icon(Icons.admin_panel_settings_rounded)),
                  ],
                  selected: {_persona},
                  onSelectionChanged: (s) => setState(() => _persona = s.first),
                ),
                const SizedBox(height: 24),
                CustomTextField(
                  controller: _usernameController,
                  label: l10n.username,
                  prefixIcon: Icons.person_outline_rounded,
                  validator: (v) => (v == null || v.isEmpty) ? l10n.errorRequired : null,
                ),
                const SizedBox(height: 16),
                CustomTextField(
                  controller: _passwordController,
                  label: l10n.password,
                  prefixIcon: Icons.lock_outline_rounded,
                  obscureText: true,
                  validator: (v) => (v == null || v.isEmpty) ? l10n.errorRequired : null,
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () => _showForgotPasswordDialog(context),
                    child: Text(l10n.forgotPassword),
                  ),
                ),
                const SizedBox(height: 8),
                CustomButton(
                  label: l10n.login,
                  isLoading: auth.status == AuthStatus.authenticating,
                  onPressed: _submit,
                ),
                const SizedBox(height: 16),
                if (_persona == _LoginPersona.farmer)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(l10n.dontHaveAccount),
                      TextButton(
                        onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const RegisterScreen())),
                        child: Text(l10n.register),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _showForgotPasswordDialog(BuildContext context) {
    final controller = TextEditingController();
    final l10n = AppLocalizations.of(context);
    final authProvider = context.read<AuthProvider>();
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(l10n.forgotPassword),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(labelText: '${l10n.username} / ${l10n.phoneNumber}'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(l10n.cancel)),
          TextButton(
            onPressed: () async {
              final value = controller.text.trim();
              Navigator.pop(dialogContext);
              if (value.isEmpty) return;
              await authProvider.forgotPassword(value);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(l10n.ok)));
              }
            },
            child: Text(l10n.ok),
          ),
        ],
      ),
    );
  }
}
