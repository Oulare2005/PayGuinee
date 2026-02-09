import 'package:flutter/material.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/two_factor_service.dart';
import '../../core/services/biometric_service.dart';
import '../../data/models/user_2fa_settings.dart';

/// Page de configuration des parametres 2FA
class TwoFactorSettingsPage extends StatefulWidget {
  final String userPhone;
  final String? userEmail;

  const TwoFactorSettingsPage({
    super.key,
    required this.userPhone,
    this.userEmail,
  });

  @override
  State<TwoFactorSettingsPage> createState() => _TwoFactorSettingsPageState();
}

class _TwoFactorSettingsPageState extends State<TwoFactorSettingsPage> {
  final TwoFactorService _service = TwoFactorService();
  final BiometricService _biometricService = BiometricService();

  User2FASettings? _settings;
  bool _isLoading = true;
  bool _biometricAvailable = false;
  String _biometricTypeName = 'Biometrique';

  final _emailController = TextEditingController();
  final _thresholdController = TextEditingController();

  // Seuils predefinies
  final List<int> _thresholdOptions = [
    100000,
    250000,
    500000,
    1000000,
    2000000,
    5000000,
  ];

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);

    try {
      _settings = await _service.getSettings(widget.userPhone);
      _biometricAvailable = await _biometricService.isAvailable();
      _biometricTypeName = await _biometricService.getBiometricTypeName();

      _emailController.text = _settings?.email ?? widget.userEmail ?? '';
      _thresholdController.text = _settings?.transactionThreshold.toString() ?? '500000';
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    }

    setState(() => _isLoading = false);
  }

  Future<void> _toggleSms(bool enabled) async {
    await _service.setSmsEnabled(widget.userPhone, enabled);
    setState(() {
      _settings = _settings?.copyWith(smsEnabled: enabled);
    });
  }

  Future<void> _toggleEmail(bool enabled) async {
    await _service.setEmailEnabled(widget.userPhone, enabled);
    setState(() {
      _settings = _settings?.copyWith(emailEnabled: enabled);
    });
  }

  Future<void> _toggleBiometric(bool enabled) async {
    if (enabled) {
      // Tester d'abord la biometrie
      final result = await _biometricService.authenticate(
        reason: 'Activez l\'authentification biometrique',
      );
      if (!result) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Authentification requise pour activer cette option'),
              backgroundColor: Colors.orange,
            ),
          );
        }
        return;
      }
    }

    await _service.setBiometricEnabled(widget.userPhone, enabled);
    setState(() {
      _settings = _settings?.copyWith(biometricEnabled: enabled);
    });
  }

  Future<void> _updateEmail() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez entrer un email'), backgroundColor: Colors.orange),
      );
      return;
    }

    // Validation basique de l'email
    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email invalide'), backgroundColor: Colors.red),
      );
      return;
    }

    await _service.updateEmail(widget.userPhone, email);
    setState(() {
      _settings = _settings?.copyWith(email: email);
    });

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Email mis a jour'), backgroundColor: Colors.green),
      );
    }
  }

  Future<void> _updateThreshold(int threshold) async {
    await _service.updateThreshold(widget.userPhone, threshold);
    setState(() {
      _settings = _settings?.copyWith(transactionThreshold: threshold);
    });
    _thresholdController.text = threshold.toString();
  }

  String _formatAmount(int amount) {
    return amount.toString().replaceAllMapped(
      RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
      (match) => '${match.group(1)} ',
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.translate('2fa_settings')),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Section methodes de verification
                _buildSectionHeader(
                  l10n.translate('two_factor_auth'),
                  'Choisissez vos methodes de verification',
                ),
                const SizedBox(height: 16),

                // SMS
                _buildMethodCard(
                  icon: Icons.sms,
                  iconColor: Colors.blue,
                  title: l10n.translate('sms_verification'),
                  subtitle: 'Recevoir un code par SMS sur +224 ${widget.userPhone}',
                  value: _settings?.smsEnabled ?? true,
                  onChanged: _toggleSms,
                ),
                const SizedBox(height: 12),

                // Email
                _buildMethodCard(
                  icon: Icons.email,
                  iconColor: Colors.orange,
                  title: l10n.translate('email_verification'),
                  subtitle: _settings?.email ?? 'Configurer un email',
                  value: _settings?.emailEnabled ?? true,
                  onChanged: _settings?.canUseEmail == true ? _toggleEmail : null,
                  trailing: IconButton(
                    icon: const Icon(Icons.edit),
                    onPressed: () => _showEmailDialog(),
                  ),
                ),
                const SizedBox(height: 12),

                // Biometrie
                if (_biometricAvailable)
                  _buildMethodCard(
                    icon: Icons.fingerprint,
                    iconColor: Colors.green,
                    title: l10n.translate('biometric_verification'),
                    subtitle: _biometricTypeName,
                    value: _settings?.biometricEnabled ?? false,
                    onChanged: _toggleBiometric,
                  ),

                const SizedBox(height: 32),

                // Section seuil de transaction
                _buildSectionHeader(
                  l10n.translate('transaction_threshold'),
                  'Verification requise pour les transactions au-dessus de ce montant',
                ),
                const SizedBox(height: 16),

                _buildThresholdCard(),

                const SizedBox(height: 32),

                // Section aide
                _buildInfoCard(
                  icon: Icons.info_outline,
                  title: 'A propos de la 2FA',
                  content: 'L\'authentification a deux facteurs ajoute une couche de securite '
                      'supplementaire a votre compte. Meme si quelqu\'un connait votre mot de passe, '
                      'il ne pourra pas acceder a votre compte sans le deuxieme facteur.',
                ),
              ],
            ),
    );
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: TextStyle(
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }

  Widget _buildMethodCard({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
    Widget? trailing,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: Colors.grey.shade600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
            if (trailing != null) trailing,
            Switch(
              value: value,
              onChanged: onChanged,
              activeColor: Colors.green,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThresholdCard() {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: Colors.grey.shade300),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.purple.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Icon(Icons.money, color: Colors.purple),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Seuil actuel',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        '${_formatAmount(_settings?.transactionThreshold ?? 500000)} GNF',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 8),
            const Text(
              'Choisir un seuil:',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _thresholdOptions.map((threshold) {
                final isSelected = _settings?.transactionThreshold == threshold;
                return ChoiceChip(
                  label: Text('${_formatAmount(threshold)} GNF'),
                  selected: isSelected,
                  onSelected: (selected) {
                    if (selected) _updateThreshold(threshold);
                  },
                  selectedColor: Colors.green.shade100,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.green.shade700 : null,
                    fontWeight: isSelected ? FontWeight.bold : null,
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String content,
  }) {
    return Card(
      elevation: 0,
      color: Colors.blue.shade50,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Colors.blue.shade700),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.blue.shade700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    content,
                    style: TextStyle(
                      color: Colors.blue.shade700,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEmailDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Configurer l\'email'),
        content: TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Adresse email',
            hintText: 'exemple@email.com',
            prefixIcon: Icon(Icons.email),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              _updateEmail();
              Navigator.pop(context);
            },
            child: const Text('Sauvegarder'),
          ),
        ],
      ),
    );
  }
}
