import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/theme/app_theme.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/biometric_service.dart';
import '../../core/services/notification_service.dart';
import '../auth/login_page.dart';
import '../contacts/contacts_page.dart';
import '../admin/admin_login_page.dart';
import 'two_factor_settings_page.dart';

/// Page des parametres
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  bool _biometricEnabled = false;
  bool _notificationsEnabled = true;
  bool _biometricAvailable = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final biometric = BiometricService();
    _biometricAvailable = await biometric.isAvailable();
    _biometricEnabled = await biometric.isBiometricEnabled();
    _notificationsEnabled = await NotificationService().areNotificationsEnabled();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settings),
      ),
      body: ListView(
        children: [
          // Section Compte
          _buildSectionHeader(l10n.account),
          _buildListTile(
            icon: Icons.person,
            title: l10n.profile,
            subtitle: l10n.editPersonalInfo,
            onTap: () {
              // TODO: Navigate to profile page
            },
          ),
          _buildListTile(
            icon: Icons.lock,
            title: l10n.changePassword,
            subtitle: l10n.changePasswordSubtitle,
            onTap: () {
              // TODO: Navigate to change password page
            },
          ),
          _buildListTile(
            icon: Icons.people,
            title: l10n.contacts,
            subtitle: l10n.manageContacts,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ContactsPage()),
              );
            },
          ),

          const Divider(),

          // Section Apparence
          _buildSectionHeader(l10n.appearance),
          Consumer<ThemeProvider>(
            builder: (context, themeProvider, child) {
              return SwitchListTile(
                secondary: Icon(
                  themeProvider.isDarkMode ? Icons.dark_mode : Icons.light_mode,
                ),
                title: Text(l10n.darkMode),
                subtitle: Text(themeProvider.isDarkMode ? l10n.enabled : l10n.disabled),
                value: themeProvider.isDarkMode,
                onChanged: (value) => themeProvider.setDarkMode(value),
              );
            },
          ),
          Consumer<LocaleProvider>(
            builder: (context, localeProvider, child) {
              return _buildListTile(
                icon: Icons.language,
                title: l10n.language,
                subtitle: AppLocalizations.getLanguageName(localeProvider.locale.languageCode),
                onTap: () => _showLanguageDialog(localeProvider),
              );
            },
          ),

          const Divider(),

          // Section Securite
          _buildSectionHeader(l10n.security),
          if (_biometricAvailable)
            SwitchListTile(
              secondary: const Icon(Icons.fingerprint),
              title: Text(l10n.biometricAuth),
              subtitle: Text(_biometricEnabled ? l10n.enabled : l10n.disabled),
              value: _biometricEnabled,
              onChanged: (value) async {
                await BiometricService().setBiometricEnabled(value);
                setState(() => _biometricEnabled = value);
              },
            ),
          _buildListTile(
            icon: Icons.pin,
            title: l10n.pinCode,
            subtitle: l10n.setupPin,
            onTap: () {
              // TODO: Navigate to PIN setup page
            },
          ),
          _buildListTile(
            icon: Icons.security,
            title: l10n.translate('2fa_settings'),
            subtitle: 'SMS, Email, Biometrie',
            iconColor: Colors.green,
            onTap: () {
              // TODO: Obtenir le numero de telephone de l'utilisateur connecte
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const TwoFactorSettingsPage(
                    userPhone: '620000000', // A remplacer par le vrai numero
                    userEmail: null,
                  ),
                ),
              );
            },
          ),

          const Divider(),

          // Section Notifications
          _buildSectionHeader(l10n.notifications),
          SwitchListTile(
            secondary: const Icon(Icons.notifications),
            title: Text(l10n.pushNotifications),
            subtitle: Text(_notificationsEnabled ? l10n.enabledFem : l10n.disabledFem),
            value: _notificationsEnabled,
            onChanged: (value) async {
              await NotificationService().setNotificationsEnabled(value);
              setState(() => _notificationsEnabled = value);
            },
          ),

          const Divider(),

          // Section A propos
          _buildSectionHeader(l10n.about),
          _buildListTile(
            icon: Icons.info,
            title: l10n.aboutPayguinee,
            subtitle: '${l10n.version} 1.0.0',
            onTap: () => _showAboutDialog(),
          ),
          _buildListTile(
            icon: Icons.description,
            title: l10n.terms,
            onTap: () {
              // TODO: Show terms
            },
          ),
          _buildListTile(
            icon: Icons.privacy_tip,
            title: l10n.privacy,
            onTap: () {
              // TODO: Show privacy policy
            },
          ),
          _buildListTile(
            icon: Icons.help,
            title: l10n.helpSupport,
            onTap: () {
              // TODO: Show help
            },
          ),

          const Divider(),

          // Section Administration
          _buildSectionHeader(l10n.administration),
          _buildListTile(
            icon: Icons.admin_panel_settings,
            title: l10n.adminPanel,
            subtitle: l10n.adminAccess,
            iconColor: Colors.indigo,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AdminLoginPage()),
              );
            },
          ),

          const Divider(),

          // Deconnexion
          _buildListTile(
            icon: Icons.logout,
            title: l10n.signOut,
            iconColor: Colors.orange,
            onTap: () => _showLogoutDialog(),
          ),

          // Supprimer compte
          _buildListTile(
            icon: Icons.delete_forever,
            title: l10n.deleteAccount,
            iconColor: Colors.red,
            onTap: () => _showDeleteAccountDialog(),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        title,
        style: TextStyle(
          color: Colors.grey.shade600,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
    );
  }

  Widget _buildListTile({
    required IconData icon,
    required String title,
    String? subtitle,
    Color? iconColor,
    VoidCallback? onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: iconColor),
      title: Text(title),
      subtitle: subtitle != null ? Text(subtitle) : null,
      trailing: const Icon(Icons.chevron_right),
      onTap: onTap,
    );
  }

  void _showLanguageDialog(LocaleProvider provider) {
    final l10n = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.chooseLanguage),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: AppLocalizations.supportedLocales.map((locale) {
            final isSelected = provider.locale.languageCode == locale.languageCode;
            return ListTile(
              leading: Icon(
                isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                color: isSelected ? Colors.green : null,
              ),
              title: Text(AppLocalizations.getLanguageName(locale.languageCode)),
              onTap: () {
                provider.setLocale(locale);
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  void _showAboutDialog() {
    final l10n = AppLocalizations.of(context)!;

    showAboutDialog(
      context: context,
      applicationName: l10n.appName,
      applicationVersion: '1.0.0',
      applicationIcon: Container(
        width: 64,
        height: 64,
        decoration: BoxDecoration(
          color: Colors.green,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.payments, color: Colors.white, size: 32),
      ),
      children: [
        Text(l10n.appDescription),
        const SizedBox(height: 16),
        Text(l10n.contactsLabel),
        const Text('Email: contact@payguinee.com'),
        const Text('Tel: +224 XXX XXX XXX'),
      ],
    );
  }

  void _showLogoutDialog() {
    final l10n = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.signOut),
        content: Text(l10n.signOutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: Clear auth and navigate to login
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (context) => const LoginPage()),
                (route) => false,
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: Text(l10n.signOut),
          ),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog() {
    final l10n = AppLocalizations.of(context)!;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.warning, color: Colors.red.shade700),
            const SizedBox(width: 12),
            Text(l10n.deleteAccount),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(l10n.deleteWarning, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Text(l10n.deleteDataInfo),
            Text('- ${l10n.transactionHistory}'),
            Text('- ${l10n.favoriteContacts}'),
            Text('- ${l10n.savingsGoals}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(l10n.cancel),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // TODO: Delete account and navigate to login
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text(l10n.delete),
          ),
        ],
      ),
    );
  }
}
