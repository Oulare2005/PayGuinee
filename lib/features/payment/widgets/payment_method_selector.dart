import 'package:flutter/material.dart';
import '../../../data/models/payment.dart';
import '../providers/payment_provider_interface.dart';

/// Widget for selecting payment provider and method
class PaymentMethodSelector extends StatefulWidget {
  final List<PaymentProviderInterface> providers;
  final PaymentProvider? selectedProvider;
  final PaymentMethod? selectedMethod;
  final ValueChanged<PaymentProvider>? onProviderSelected;
  final ValueChanged<PaymentMethod>? onMethodSelected;
  final bool enabled;

  const PaymentMethodSelector({
    super.key,
    required this.providers,
    this.selectedProvider,
    this.selectedMethod,
    this.onProviderSelected,
    this.onMethodSelected,
    this.enabled = true,
  });

  @override
  State<PaymentMethodSelector> createState() => _PaymentMethodSelectorState();
}

class _PaymentMethodSelectorState extends State<PaymentMethodSelector> {
  PaymentProvider? _selectedProvider;
  PaymentMethod? _selectedMethod;

  @override
  void initState() {
    super.initState();
    _selectedProvider = widget.selectedProvider;
    _selectedMethod = widget.selectedMethod;
  }

  @override
  void didUpdateWidget(PaymentMethodSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.selectedProvider != oldWidget.selectedProvider) {
      _selectedProvider = widget.selectedProvider;
    }
    if (widget.selectedMethod != oldWidget.selectedMethod) {
      _selectedMethod = widget.selectedMethod;
    }
  }

  PaymentProviderInterface? get _currentProvider {
    if (_selectedProvider == null) return null;
    return widget.providers.firstWhere(
      (p) => p.providerType == _selectedProvider,
      orElse: () => widget.providers.first,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Provider selection
        Text(
          'Choisir le mode de paiement',
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.bold,
              ),
        ),
        const SizedBox(height: 12),
        _buildProviderCards(),

        if (_selectedProvider != null) ...[
          const SizedBox(height: 24),
          Text(
            'Méthode de paiement',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),
          const SizedBox(height: 12),
          _buildMethodCards(),
        ],
      ],
    );
  }

  Widget _buildProviderCards() {
    return Row(
      children: widget.providers.map((provider) {
        final isSelected = _selectedProvider == provider.providerType;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: _ProviderCard(
              provider: provider,
              isSelected: isSelected,
              enabled: widget.enabled,
              onTap: () {
                if (!widget.enabled) return;
                setState(() {
                  _selectedProvider = provider.providerType;
                  _selectedMethod = null;
                });
                widget.onProviderSelected?.call(provider.providerType);
              },
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildMethodCards() {
    final provider = _currentProvider;
    if (provider == null) return const SizedBox.shrink();

    final methods = provider.supportedMethods;
    return Column(
      children: methods.map((method) {
        final isSelected = _selectedMethod == method;
        return _MethodCard(
          method: method,
          isSelected: isSelected,
          enabled: widget.enabled,
          onTap: () {
            if (!widget.enabled) return;
            setState(() {
              _selectedMethod = method;
            });
            widget.onMethodSelected?.call(method);
          },
        );
      }).toList(),
    );
  }
}

class _ProviderCard extends StatelessWidget {
  final PaymentProviderInterface provider;
  final bool isSelected;
  final bool enabled;
  final VoidCallback onTap;

  const _ProviderCard({
    required this.provider,
    required this.isSelected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isOrange = provider.providerType == PaymentProvider.orangeMoney;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected
              ? (isOrange ? Colors.orange.shade50 : Colors.yellow.shade50)
              : Colors.grey.shade50,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected
                ? (isOrange ? Colors.orange : Colors.yellow.shade700)
                : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            // Icon placeholder - use Image.asset in production
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: isOrange ? Colors.orange : Colors.yellow.shade700,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Center(
                child: Text(
                  isOrange ? 'OM' : 'MTN',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              provider.displayName,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _MethodCard extends StatelessWidget {
  final PaymentMethod method;
  final bool isSelected;
  final bool enabled;
  final VoidCallback onTap;

  const _MethodCard({
    required this.method,
    required this.isSelected,
    required this.enabled,
    required this.onTap,
  });

  IconData get _icon {
    switch (method) {
      case PaymentMethod.qr:
        return Icons.qr_code_scanner;
      case PaymentMethod.ussd:
        return Icons.dialpad;
      case PaymentMethod.push:
        return Icons.notifications_active;
    }
  }

  String get _description {
    switch (method) {
      case PaymentMethod.qr:
        return 'Scanner un code QR pour payer';
      case PaymentMethod.ussd:
        return 'Composer un code USSD pour payer';
      case PaymentMethod.push:
        return 'Recevoir une notification de paiement';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: isSelected ? theme.primaryColor.withValues(alpha:0.1) : Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected ? theme.primaryColor : Colors.grey.shade300,
              width: isSelected ? 2 : 1,
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? theme.primaryColor.withValues(alpha:0.2)
                      : Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  _icon,
                  color: isSelected ? theme.primaryColor : Colors.grey.shade600,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      method.displayName,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _description,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              if (isSelected)
                Icon(
                  Icons.check_circle,
                  color: theme.primaryColor,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact payment provider selection (just buttons)
class PaymentProviderButtons extends StatelessWidget {
  final PaymentProvider? selectedProvider;
  final ValueChanged<PaymentProvider> onSelected;
  final bool showOrangeMoney;
  final bool showMtnMomo;

  const PaymentProviderButtons({
    super.key,
    this.selectedProvider,
    required this.onSelected,
    this.showOrangeMoney = true,
    this.showMtnMomo = true,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        if (showOrangeMoney)
          Expanded(
            child: _ProviderButton(
              label: 'Orange Money',
              color: Colors.orange,
              isSelected: selectedProvider == PaymentProvider.orangeMoney,
              onTap: () => onSelected(PaymentProvider.orangeMoney),
            ),
          ),
        if (showOrangeMoney && showMtnMomo) const SizedBox(width: 12),
        if (showMtnMomo)
          Expanded(
            child: _ProviderButton(
              label: 'MTN MoMo',
              color: Colors.yellow.shade700,
              isSelected: selectedProvider == PaymentProvider.mtnMomo,
              onTap: () => onSelected(PaymentProvider.mtnMomo),
            ),
          ),
      ],
    );
  }
}

class _ProviderButton extends StatelessWidget {
  final String label;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  const _ProviderButton({
    required this.label,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: onTap,
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? color : Colors.grey.shade200,
        foregroundColor: isSelected ? Colors.white : Colors.black87,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.bold),
      ),
    );
  }
}
