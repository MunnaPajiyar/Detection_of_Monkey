import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constants/app_constants.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../providers/auth_provider.dart';
import '../../providers/detection_provider.dart';
import '../../providers/locale_provider.dart';
import '../../providers/settings_provider.dart';
import '../../providers/theme_provider.dart';
import '../../themes/app_colors.dart';
import '../auth/login_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  late final TextEditingController _serverController;

  @override
  void initState() {
    super.initState();
    _serverController = TextEditingController(text: context.read<SettingsProvider>().settings.serverBaseUrl);
  }

  @override
  void dispose() {
    _serverController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final settingsProvider = context.watch<SettingsProvider>();
    final themeProvider = context.watch<ThemeProvider>();
    final localeProvider = context.watch<LocaleProvider>();
    final settings = settingsProvider.settings;
    final auth = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settings)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _SectionCard(
            title: l10n.serverSettings,
            icon: Icons.dns_rounded,
            children: [
              TextField(
                controller: _serverController,
                decoration: InputDecoration(labelText: l10n.raspberryPiIpAddress),
                onSubmitted: (v) => settingsProvider.updateServerUrl(v),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => settingsProvider.updateServerUrl(_serverController.text),
                  child: Text(l10n.save),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: l10n.aiDetectionStatus,
            icon: Icons.tune_rounded,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.confidenceThreshold),
                subtitle: Slider(
                  value: settings.confidenceThreshold,
                  min: 0.5,
                  max: 0.99,
                  divisions: 49,
                  label: '${(settings.confidenceThreshold * 100).round()}%',
                  onChanged: (v) => settingsProvider.updateConfidenceThreshold(v),
                ),
                trailing: Text('${(settings.confidenceThreshold * 100).round()}%'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.refreshInterval),
                subtitle: Slider(
                  value: settings.refreshIntervalSec.toDouble(),
                  min: 1,
                  max: 10,
                  divisions: 9,
                  label: '${settings.refreshIntervalSec}s',
                  onChanged: (v) {
                    settingsProvider.updateRefreshInterval(v.round());
                    context.read<DetectionProvider>().updatePollingInterval(v.round());
                  },
                ),
                trailing: Text('${settings.refreshIntervalSec}s'),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: l10n.settings,
            icon: Icons.notifications_active_rounded,
            children: [
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.enableMobileAlarm),
                value: settings.mobileAlarmEnabled,
                onChanged: settingsProvider.toggleMobileAlarm,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.alarmVolume),
                subtitle: Slider(
                  value: settings.alarmVolume.toDouble(),
                  min: 0,
                  max: 100,
                  divisions: 20,
                  label: '${settings.alarmVolume}%',
                  onChanged: (v) => settingsProvider.updateAlarmVolume(v.round()),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.enableVibration),
                value: settings.vibrationEnabled,
                onChanged: settingsProvider.toggleVibration,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.enableImageDownload),
                value: settings.imageDownloadEnabled,
                onChanged: settingsProvider.toggleImageDownload,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.enableNotifications),
                value: settings.notificationsEnabled,
                onChanged: settingsProvider.toggleNotifications,
              ),
            ],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: l10n.language,
            icon: Icons.translate_rounded,
            children: [
              for (final code in AppConstants.supportedLanguageCodes)
                RadioListTile<String>(
                  contentPadding: EdgeInsets.zero,
                  title: Text(AppConstants.languageNames[code] ?? code),
                  value: code,
                  groupValue: localeProvider.locale.languageCode,
                  onChanged: (v) => v != null ? localeProvider.setLocale(v) : null,
                ),
            ],
          ),
          const SizedBox(height: 16),
          _SectionCard(
            title: l10n.darkMode,
            icon: Icons.dark_mode_rounded,
            children: [
              RadioListTile<ThemeMode>(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.systemDefault),
                value: ThemeMode.system,
                groupValue: themeProvider.themeMode,
                onChanged: (v) => v != null ? themeProvider.setThemeMode(v) : null,
              ),
              RadioListTile<ThemeMode>(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.lightMode),
                value: ThemeMode.light,
                groupValue: themeProvider.themeMode,
                onChanged: (v) => v != null ? themeProvider.setThemeMode(v) : null,
              ),
              RadioListTile<ThemeMode>(
                contentPadding: EdgeInsets.zero,
                title: Text(l10n.darkMode),
                value: ThemeMode.dark,
                groupValue: themeProvider.themeMode,
                onChanged: (v) => v != null ? themeProvider.setThemeMode(v) : null,
              ),
            ],
          ),
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              leading: CircleAvatar(
                child: Text(
                  (auth.currentUser?.fullName.isNotEmpty ?? false) ? auth.currentUser!.fullName.substring(0, 1).toUpperCase() : '?',
                ),
              ),
              title: Text(auth.currentUser?.fullName ?? ''),
              subtitle: Text(auth.currentUser?.role.apiValue ?? ''),
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(foregroundColor: AppColors.alertRed, side: const BorderSide(color: AppColors.alertRed)),
              onPressed: () async {
                context.read<DetectionProvider>().stopPolling();
                await context.read<AuthProvider>().logout();
                if (context.mounted) {
                  Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (_) => const LoginScreen()), (route) => false);
                }
              },
              icon: const Icon(Icons.logout_rounded),
              label: Text(l10n.logout),
            ),
          ),
          const SizedBox(height: 24),
          Center(
            child: Text(
              '${AppConstants.appName} • ${AppConstants.developerInfo}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.grey),
              textAlign: TextAlign.center,
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final IconData icon;
  final List<Widget> children;

  const _SectionCard({required this.title, required this.icon, required this.children});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 20, color: AppColors.primaryGreen),
                const SizedBox(width: 8),
                Text(title, style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold)),
              ],
            ),
            const Divider(height: 24),
            ...children,
          ],
        ),
      ),
    );
  }
}
