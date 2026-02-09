import 'package:flutter/material.dart';

/// Page de gestion des utilisateurs
class UsersManagementPage extends StatefulWidget {
  const UsersManagementPage({super.key});

  @override
  State<UsersManagementPage> createState() => _UsersManagementPageState();
}

class _UsersManagementPageState extends State<UsersManagementPage> {
  final _searchController = TextEditingController();
  List<UserData> _users = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUsers();
  }

  Future<void> _loadUsers() async {
    setState(() => _isLoading = true);
    try {
      await Future.delayed(const Duration(milliseconds: 500));
      _users = [
        UserData(id: '1', name: 'Mamadou Diallo', phone: '620111222', email: 'mamadou@email.com', status: 'active', transactions: 45, totalSpent: 1250000, lastActive: DateTime.now().subtract(const Duration(hours: 1))),
        UserData(id: '2', name: 'Fatoumata Bah', phone: '621222333', email: 'fatou@email.com', status: 'active', transactions: 32, totalSpent: 890000, lastActive: DateTime.now().subtract(const Duration(hours: 3))),
        UserData(id: '3', name: 'Alpha Barry', phone: '622333444', email: null, status: 'active', transactions: 18, totalSpent: 450000, lastActive: DateTime.now().subtract(const Duration(days: 1))),
        UserData(id: '4', name: 'Mariama Camara', phone: '623444555', email: 'mariama@email.com', status: 'blocked', transactions: 5, totalSpent: 75000, lastActive: DateTime.now().subtract(const Duration(days: 7))),
        UserData(id: '5', name: 'Ibrahima Sow', phone: '624555666', email: null, status: 'active', transactions: 67, totalSpent: 2100000, lastActive: DateTime.now().subtract(const Duration(minutes: 30))),
        UserData(id: '6', name: 'Aissatou Balde', phone: '625666777', email: 'aissatou@email.com', status: 'inactive', transactions: 2, totalSpent: 25000, lastActive: DateTime.now().subtract(const Duration(days: 30))),
      ];
    } finally {
      setState(() => _isLoading = false);
    }
  }

  List<UserData> get _filteredUsers {
    if (_searchController.text.isEmpty) return _users;
    return _users.where((u) =>
      u.name.toLowerCase().contains(_searchController.text.toLowerCase()) ||
      u.phone.contains(_searchController.text)
    ).toList();
  }

  void _showUserDetails(UserData user) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.65,
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Container(width: 40, height: 4, decoration: BoxDecoration(color: Colors.grey.shade300, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 24),

            // Avatar
            CircleAvatar(
              radius: 40,
              backgroundColor: _getStatusColor(user.status).withValues(alpha: 0.2),
              child: Text(user.name.substring(0, 1), style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: _getStatusColor(user.status))),
            ),
            const SizedBox(height: 16),
            Text(user.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
            Text('+224 ${user.phone}', style: TextStyle(color: Colors.grey.shade600)),
            const SizedBox(height: 8),
            _StatusBadge(status: user.status),
            const SizedBox(height: 24),

            // Stats
            Row(
              children: [
                Expanded(child: _StatBox(label: 'Transactions', value: user.transactions.toString(), icon: Icons.receipt)),
                const SizedBox(width: 12),
                Expanded(child: _StatBox(label: 'Total depense', value: '${_formatAmount(user.totalSpent)} GNF', icon: Icons.account_balance_wallet)),
              ],
            ),
            const SizedBox(height: 24),

            // Info
            _InfoRow(icon: Icons.phone, label: 'Telephone', value: '+224 ${user.phone}'),
            if (user.email != null) _InfoRow(icon: Icons.email, label: 'Email', value: user.email!),
            _InfoRow(icon: Icons.access_time, label: 'Derniere activite', value: _formatLastActive(user.lastActive)),

            const Spacer(),

            // Actions
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {},
                    icon: const Icon(Icons.history),
                    label: const Text('Historique'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: user.status == 'blocked'
                    ? ElevatedButton.icon(
                        onPressed: () => _updateStatus(user, 'active'),
                        icon: const Icon(Icons.lock_open),
                        label: const Text('Debloquer'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                      )
                    : ElevatedButton.icon(
                        onPressed: () => _updateStatus(user, 'blocked'),
                        icon: const Icon(Icons.block),
                        label: const Text('Bloquer'),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                      ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  void _updateStatus(UserData user, String newStatus) {
    Navigator.pop(context);
    setState(() {
      final index = _users.indexWhere((u) => u.id == user.id);
      if (index != -1) {
        _users[index] = user.copyWith(status: newStatus);
      }
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Utilisateur ${newStatus == 'blocked' ? 'bloque' : 'debloque'}'), backgroundColor: Colors.green),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'active': return Colors.green;
      case 'blocked': return Colors.red;
      case 'inactive': return Colors.grey;
      default: return Colors.grey;
    }
  }

  String _formatAmount(int amount) {
    return amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m.group(1)} ');
  }

  String _formatLastActive(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inMinutes < 60) return 'Il y a ${diff.inMinutes} min';
    if (diff.inHours < 24) return 'Il y a ${diff.inHours}h';
    if (diff.inDays < 7) return 'Il y a ${diff.inDays} jours';
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final activeCount = _users.where((u) => u.status == 'active').length;
    final blockedCount = _users.where((u) => u.status == 'blocked').length;

    return Column(
      children: [
        // Search
        Padding(
          padding: const EdgeInsets.all(16),
          child: TextField(
            controller: _searchController,
            decoration: InputDecoration(
              hintText: 'Rechercher un utilisateur...',
              prefixIcon: const Icon(Icons.search),
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),

        // Stats
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          color: Colors.grey.shade100,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Text('Total: ${_users.length}'),
              Text('Actifs: $activeCount', style: const TextStyle(color: Colors.green)),
              Text('Bloques: $blockedCount', style: const TextStyle(color: Colors.red)),
            ],
          ),
        ),

        // List
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : RefreshIndicator(
                  onRefresh: _loadUsers,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _filteredUsers.length,
                    itemBuilder: (context, index) {
                      final user = _filteredUsers[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: _getStatusColor(user.status).withValues(alpha: 0.2),
                            child: Text(user.name.substring(0, 1), style: TextStyle(fontWeight: FontWeight.bold, color: _getStatusColor(user.status))),
                          ),
                          title: Text(user.name, style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: Text('+224 ${user.phone}'),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              _StatusBadge(status: user.status),
                              const SizedBox(height: 4),
                              Text('${user.transactions} tx', style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
                            ],
                          ),
                          onTap: () => _showUserDetails(user),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _StatusBadge extends StatelessWidget {
  final String status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final colors = {'active': Colors.green, 'blocked': Colors.red, 'inactive': Colors.grey};
    final labels = {'active': 'Actif', 'blocked': 'Bloque', 'inactive': 'Inactif'};
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(color: (colors[status] ?? Colors.grey).withValues(alpha: 0.2), borderRadius: BorderRadius.circular(12)),
      child: Text(labels[status] ?? status, style: TextStyle(fontSize: 11, color: colors[status], fontWeight: FontWeight.w500)),
    );
  }
}

class _StatBox extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  const _StatBox({required this.label, required this.value, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
      child: Column(
        children: [
          Icon(icon, color: Colors.indigo),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade600)),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  const _InfoRow({required this.icon, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.grey.shade600),
          const SizedBox(width: 12),
          Text(label, style: TextStyle(color: Colors.grey.shade600)),
          const Spacer(),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}

class UserData {
  final String id;
  final String name;
  final String phone;
  final String? email;
  final String status;
  final int transactions;
  final int totalSpent;
  final DateTime lastActive;

  UserData({required this.id, required this.name, required this.phone, this.email, required this.status, required this.transactions, required this.totalSpent, required this.lastActive});

  UserData copyWith({String? status}) => UserData(id: id, name: name, phone: phone, email: email, status: status ?? this.status, transactions: transactions, totalSpent: totalSpent, lastActive: lastActive);
}
