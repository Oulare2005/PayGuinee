import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Page des paramètres système
class SystemSettingsPage extends StatefulWidget {
  const SystemSettingsPage({super.key});

  @override
  State<SystemSettingsPage> createState() => _SystemSettingsPageState();
}

class _SystemSettingsPageState extends State<SystemSettingsPage> {
  // Settings values
  bool _maintenanceMode = false;
  bool _newRegistrations = true;
  bool _notifications = true;
  double _transactionFee = 1.5;
  int _maxTransactionAmount = 50000000;
  int _minTransactionAmount = 1000;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _maintenanceMode = prefs.getBool('maintenance_mode') ?? false;
      _newRegistrations = prefs.getBool('new_registrations') ?? true;
      _notifications = prefs.getBool('admin_notifications') ?? true;
      _transactionFee = prefs.getDouble('transaction_fee') ?? 1.5;
      _maxTransactionAmount = prefs.getInt('max_transaction') ?? 50000000;
      _minTransactionAmount = prefs.getInt('min_transaction') ?? 1000;
    });
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('maintenance_mode', _maintenanceMode);
    await prefs.setBool('new_registrations', _newRegistrations);
    await prefs.setBool('admin_notifications', _notifications);
    await prefs.setDouble('transaction_fee', _transactionFee);
    await prefs.setInt('max_transaction', _maxTransactionAmount);
    await prefs.setInt('min_transaction', _minTransactionAmount);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Parametres enregistres'), backgroundColor: Colors.green),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // General settings
          _buildSection(
            title: 'Parametres generaux',
            icon: Icons.settings,
            children: [
              _SettingSwitch(
                title: 'Mode maintenance',
                subtitle: 'Desactive l\'acces a l\'application pour les utilisateurs',
                value: _maintenanceMode,
                onChanged: (v) => setState(() => _maintenanceMode = v),
                isWarning: true,
              ),
              _SettingSwitch(
                title: 'Nouvelles inscriptions',
                subtitle: 'Autoriser les nouveaux marchands a s\'inscrire',
                value: _newRegistrations,
                onChanged: (v) => setState(() => _newRegistrations = v),
              ),
              _SettingSwitch(
                title: 'Notifications admin',
                subtitle: 'Recevoir les alertes importantes',
                value: _notifications,
                onChanged: (v) => setState(() => _notifications = v),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Transaction settings
          _buildSection(
            title: 'Parametres de transaction',
            icon: Icons.payment,
            children: [
              _SettingSlider(
                title: 'Frais de transaction',
                value: _transactionFee,
                min: 0,
                max: 5,
                divisions: 10,
                suffix: '%',
                onChanged: (v) => setState(() => _transactionFee = v),
              ),
              const SizedBox(height: 16),
              _SettingInput(
                title: 'Montant minimum',
                value: _minTransactionAmount,
                suffix: 'GNF',
                onChanged: (v) => setState(() => _minTransactionAmount = v),
              ),
              const SizedBox(height: 16),
              _SettingInput(
                title: 'Montant maximum',
                value: _maxTransactionAmount,
                suffix: 'GNF',
                onChanged: (v) => setState(() => _maxTransactionAmount = v),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Provider settings
          _buildSection(
            title: 'Operateurs',
            icon: Icons.sim_card,
            children: [
              _ProviderSetting(name: 'Orange Money', prefixes: '620-629', enabled: true, onToggle: (v) {}),
              _ProviderSetting(name: 'MTN MoMo', prefixes: '660-669', enabled: true, onToggle: (v) {}),
              _ProviderSetting(name: 'Wave', prefixes: '---', enabled: false, onToggle: (v) {}),
            ],
          ),
          const SizedBox(height: 24),

          // Security settings
          _buildSection(
            title: 'Securite',
            icon: Icons.security,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.password),
                title: const Text('Changer mot de passe admin'),
                trailing: const Icon(Icons.chevron_right),
                onTap: _showChangePasswordDialog,
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.devices),
                title: const Text('Sessions actives'),
                subtitle: const Text('2 appareils connectes'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {},
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history),
                title: const Text('Logs d\'activite'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () {},
              ),
            ],
          ),
          const SizedBox(height: 24),

          // API settings
          _buildSection(
            title: 'API & Integration',
            icon: Icons.api,
            children: [
              _ApiKeySetting(name: 'Orange Money API', status: 'active'),
              _ApiKeySetting(name: 'MTN MoMo API', status: 'active'),
              _ApiKeySetting(name: 'Flutterwave', status: 'pending'),
            ],
          ),
          const SizedBox(height: 24),

          // Database
          _buildSection(
            title: 'Base de donnees',
            icon: Icons.storage,
            children: [
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.backup, color: Colors.blue),
                title: const Text('Sauvegarder'),
                subtitle: const Text('Derniere sauvegarde: 29/01/2024'),
                trailing: OutlinedButton(
                  onPressed: _backupDatabase,
                  child: const Text('Backup'),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.restore, color: Colors.orange),
                title: const Text('Restaurer'),
                subtitle: const Text('Restaurer depuis une sauvegarde'),
                trailing: OutlinedButton(
                  onPressed: _restoreDatabase,
                  child: const Text('Restore'),
                ),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.delete_sweep, color: Colors.red),
                title: const Text('Nettoyer les donnees'),
                subtitle: const Text('Supprimer les anciennes transactions'),
                trailing: OutlinedButton(
                  onPressed: _cleanupData,
                  style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                  child: const Text('Nettoyer'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),

          // Save button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _saveSettings,
              icon: const Icon(Icons.save),
              label: const Text('Enregistrer les parametres'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.indigo,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildSection({required String title, required IconData icon, required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.grey.shade200, blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.indigo),
              const SizedBox(width: 12),
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            ],
          ),
          const Divider(height: 24),
          ...children,
        ],
      ),
    );
  }

  void _showChangePasswordDialog() {
    final currentController = TextEditingController();
    final newController = TextEditingController();
    final confirmController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Changer le mot de passe'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: currentController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Mot de passe actuel'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: newController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Nouveau mot de passe'),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: confirmController,
              obscureText: true,
              decoration: const InputDecoration(labelText: 'Confirmer'),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () async {
              if (newController.text == confirmController.text && newController.text.length >= 6) {
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('admin_password', newController.text);
                Navigator.pop(context);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Mot de passe modifie'), backgroundColor: Colors.green),
                );
              }
            },
            child: const Text('Changer'),
          ),
        ],
      ),
    );
  }

  void _backupDatabase() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Sauvegarde en cours...'), backgroundColor: Colors.blue),
    );
  }

  void _restoreDatabase() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Restaurer la base de donnees'),
        content: const Text('Cette action va remplacer toutes les donnees actuelles. Continuer?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Restauration en cours...'), backgroundColor: Colors.orange),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text('Restaurer'),
          ),
        ],
      ),
    );
  }

  void _cleanupData() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nettoyer les donnees'),
        content: const Text('Supprimer les transactions de plus de 6 mois?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Nettoyage en cours...'), backgroundColor: Colors.red),
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }
}

class _SettingSwitch extends StatelessWidget {
  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool isWarning;

  const _SettingSwitch({required this.title, required this.subtitle, required this.value, required this.onChanged, this.isWarning = false});

  @override
  Widget build(BuildContext context) {
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title, style: TextStyle(color: isWarning && value ? Colors.red : null)),
      subtitle: Text(subtitle),
      value: value,
      onChanged: onChanged,
      activeColor: isWarning ? Colors.red : null,
    );
  }
}

class _SettingSlider extends StatelessWidget {
  final String title;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final String suffix;
  final ValueChanged<double> onChanged;

  const _SettingSlider({required this.title, required this.value, required this.min, required this.max, required this.divisions, required this.suffix, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title),
            Text('${value.toStringAsFixed(1)}$suffix', style: const TextStyle(fontWeight: FontWeight.bold)),
          ],
        ),
        Slider(value: value, min: min, max: max, divisions: divisions, onChanged: onChanged),
      ],
    );
  }
}

class _SettingInput extends StatelessWidget {
  final String title;
  final int value;
  final String suffix;
  final ValueChanged<int> onChanged;

  const _SettingInput({required this.title, required this.value, required this.suffix, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(child: Text(title)),
        SizedBox(
          width: 150,
          child: TextField(
            controller: TextEditingController(text: value.toString()),
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              suffixText: suffix,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              border: const OutlineInputBorder(),
            ),
            onChanged: (v) => onChanged(int.tryParse(v) ?? value),
          ),
        ),
      ],
    );
  }
}

class _ProviderSetting extends StatelessWidget {
  final String name;
  final String prefixes;
  final bool enabled;
  final ValueChanged<bool> onToggle;

  const _ProviderSetting({required this.name, required this.prefixes, required this.enabled, required this.onToggle});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: enabled ? Colors.green.shade50 : Colors.grey.shade200,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(Icons.sim_card, color: enabled ? Colors.green : Colors.grey),
      ),
      title: Text(name),
      subtitle: Text('Prefixes: $prefixes'),
      trailing: Switch(value: enabled, onChanged: onToggle),
    );
  }
}

class _ApiKeySetting extends StatelessWidget {
  final String name;
  final String status;

  const _ApiKeySetting({required this.name, required this.status});

  @override
  Widget build(BuildContext context) {
    final statusColors = {'active': Colors.green, 'pending': Colors.orange, 'error': Colors.red};
    final statusLabels = {'active': 'Actif', 'pending': 'En attente', 'error': 'Erreur'};

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.vpn_key),
      title: Text(name),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: (statusColors[status] ?? Colors.grey).withValues(alpha: 0.2),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          statusLabels[status] ?? status,
          style: TextStyle(color: statusColors[status], fontSize: 12, fontWeight: FontWeight.w500),
        ),
      ),
    );
  }
}
