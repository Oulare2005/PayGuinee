import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../core/localization/app_localizations.dart';
import '../../core/services/two_factor_service.dart';
import '../../core/services/biometric_service.dart';
import '../../data/models/two_factor_code.dart';
import '../../data/models/user_2fa_settings.dart';

/// Page de verification 2FA avec etapes: SMS, Email, Biometrie
class TwoFactorVerificationPage extends StatefulWidget {
  final String userPhone;
  final String? userEmail;
  final TwoFactorPurpose purpose;
  final String? transactionId;
  final int? transactionAmount;
  final VoidCallback onSuccess;

  const TwoFactorVerificationPage({
    super.key,
    required this.userPhone,
    this.userEmail,
    required this.purpose,
    this.transactionId,
    this.transactionAmount,
    required this.onSuccess,
  });

  @override
  State<TwoFactorVerificationPage> createState() => _TwoFactorVerificationPageState();
}

class _TwoFactorVerificationPageState extends State<TwoFactorVerificationPage> {
  final TwoFactorService _service = TwoFactorService();
  final BiometricService _biometricService = BiometricService();

  // Etapes de verification
  int _currentStep = 0;
  bool _smsVerified = false;
  bool _emailVerified = false;
  bool _biometricVerified = false;

  // Parametres utilisateur
  User2FASettings? _settings;
  bool _isLoading = true;

  // Controleurs pour les codes
  final _smsCodeController = TextEditingController();
  final _emailCodeController = TextEditingController();

  // Timers pour le compte a rebours
  Timer? _smsTimer;
  Timer? _emailTimer;
  int _smsSecondsRemaining = 0;
  int _emailSecondsRemaining = 0;

  // Etat d'envoi
  bool _isSendingSms = false;
  bool _isSendingEmail = false;
  bool _isVerifying = false;

  // Erreurs
  String? _smsError;
  String? _emailError;

  // Nom du type de biometrie
  String _biometricTypeName = 'Biometrique';

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  @override
  void dispose() {
    _smsTimer?.cancel();
    _emailTimer?.cancel();
    _smsCodeController.dispose();
    _emailCodeController.dispose();
    super.dispose();
  }

  Future<void> _loadSettings() async {
    setState(() => _isLoading = true);

    try {
      _settings = await _service.getSettings(widget.userPhone);
      _biometricTypeName = await _biometricService.getBiometricTypeName();

      // Envoyer automatiquement le premier code si necessaire
      if (_settings!.smsEnabled) {
        await _sendSmsCode();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: Colors.red),
        );
      }
    }

    setState(() => _isLoading = false);
  }

  Future<void> _sendSmsCode() async {
    if (_isSendingSms) return;

    setState(() {
      _isSendingSms = true;
      _smsError = null;
    });

    final result = await _service.sendSmsCode(
      phone: widget.userPhone,
      purpose: widget.purpose,
      transactionId: widget.transactionId,
    );

    if (result.success) {
      _startSmsCountdown();
    } else {
      setState(() => _smsError = result.error);
    }

    setState(() => _isSendingSms = false);
  }

  Future<void> _sendEmailCode() async {
    if (_isSendingEmail || widget.userEmail == null) return;

    setState(() {
      _isSendingEmail = true;
      _emailError = null;
    });

    final result = await _service.sendEmailCode(
      email: widget.userEmail!,
      phone: widget.userPhone,
      purpose: widget.purpose,
      transactionId: widget.transactionId,
    );

    if (result.success) {
      _startEmailCountdown();
    } else {
      setState(() => _emailError = result.error);
    }

    setState(() => _isSendingEmail = false);
  }

  void _startSmsCountdown() {
    _smsSecondsRemaining = 60;
    _smsTimer?.cancel();
    _smsTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_smsSecondsRemaining > 0) {
        setState(() => _smsSecondsRemaining--);
      } else {
        timer.cancel();
      }
    });
  }

  void _startEmailCountdown() {
    _emailSecondsRemaining = 60;
    _emailTimer?.cancel();
    _emailTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_emailSecondsRemaining > 0) {
        setState(() => _emailSecondsRemaining--);
      } else {
        timer.cancel();
      }
    });
  }

  Future<void> _verifySmsCode() async {
    if (_isVerifying) return;

    final code = _smsCodeController.text.trim();
    if (code.length != 6) {
      setState(() => _smsError = 'Veuillez entrer un code a 6 chiffres');
      return;
    }

    setState(() {
      _isVerifying = true;
      _smsError = null;
    });

    final result = await _service.verifyCode(
      phone: widget.userPhone,
      inputCode: code,
      type: TwoFactorType.sms,
      purpose: widget.purpose,
    );

    if (result.success) {
      setState(() {
        _smsVerified = true;
        _currentStep++;
      });
      _checkAndProceed();
    } else {
      setState(() => _smsError = result.error);
    }

    setState(() => _isVerifying = false);
  }

  Future<void> _verifyEmailCode() async {
    if (_isVerifying) return;

    final code = _emailCodeController.text.trim();
    if (code.length != 6) {
      setState(() => _emailError = 'Veuillez entrer un code a 6 chiffres');
      return;
    }

    setState(() {
      _isVerifying = true;
      _emailError = null;
    });

    final result = await _service.verifyCode(
      phone: widget.userPhone,
      inputCode: code,
      type: TwoFactorType.email,
      purpose: widget.purpose,
    );

    if (result.success) {
      setState(() {
        _emailVerified = true;
        _currentStep++;
      });
      _checkAndProceed();
    } else {
      setState(() => _emailError = result.error);
    }

    setState(() => _isVerifying = false);
  }

  Future<void> _verifyBiometric() async {
    final result = await _service.verifyBiometric(
      reason: widget.purpose == TwoFactorPurpose.transaction
          ? 'Confirmez la transaction'
          : 'Confirmez votre identite',
    );

    if (result.success) {
      setState(() {
        _biometricVerified = true;
        _currentStep++;
      });
      _checkAndProceed();
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.error ?? 'Echec de l\'authentification'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _checkAndProceed() {
    if (_settings == null) return;

    bool allVerified = true;

    // Verifier SMS si active
    if (_settings!.smsEnabled && !_smsVerified) {
      allVerified = false;
    }

    // Verifier Email si active et configure
    if (_settings!.emailEnabled && _settings!.canUseEmail && !_emailVerified) {
      allVerified = false;
    }

    // Verifier Biometrie si active
    if (_settings!.biometricEnabled && !_biometricVerified) {
      allVerified = false;
    }

    if (allVerified) {
      widget.onSuccess();
    } else {
      // Passer a l'etape suivante
      _goToNextStep();
    }
  }

  void _goToNextStep() {
    if (_settings == null) return;

    // Determiner l'etape suivante
    if (!_smsVerified && _settings!.smsEnabled) {
      setState(() => _currentStep = 0);
      return;
    }

    if (!_emailVerified && _settings!.emailEnabled && _settings!.canUseEmail) {
      setState(() => _currentStep = 1);
      if (_emailSecondsRemaining == 0) {
        _sendEmailCode();
      }
      return;
    }

    if (!_biometricVerified && _settings!.biometricEnabled) {
      setState(() => _currentStep = 2);
      return;
    }
  }

  int _getTotalSteps() {
    if (_settings == null) return 1;
    int steps = 0;
    if (_settings!.smsEnabled) steps++;
    if (_settings!.emailEnabled && _settings!.canUseEmail) steps++;
    if (_settings!.biometricEnabled) steps++;
    return steps > 0 ? steps : 1;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.translate('two_factor_auth')),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // En-tete
                  _buildHeader(l10n),
                  const SizedBox(height: 24),

                  // Indicateur de progression
                  _buildProgressIndicator(),
                  const SizedBox(height: 32),

                  // Contenu de l'etape courante
                  _buildCurrentStepContent(l10n),
                ],
              ),
            ),
    );
  }

  Widget _buildHeader(AppLocalizations l10n) {
    String title = l10n.translate('verify_identity');
    String subtitle = '';

    if (widget.purpose == TwoFactorPurpose.transaction && widget.transactionAmount != null) {
      final formattedAmount = widget.transactionAmount.toString().replaceAllMapped(
        RegExp(r'(\d)(?=(\d{3})+(?!\d))'),
        (match) => '${match.group(1)} ',
      );
      title = l10n.translate('verify_for_transaction');
      subtitle = '$formattedAmount GNF';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.green.shade100,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(Icons.security, color: Colors.green.shade700, size: 32),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (subtitle.isNotEmpty)
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.green.shade700,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProgressIndicator() {
    final totalSteps = _getTotalSteps();

    return Row(
      children: List.generate(totalSteps, (index) {
        final isCompleted = index < _currentStep;
        final isCurrent = index == _currentStep;

        return Expanded(
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 4,
                  decoration: BoxDecoration(
                    color: isCompleted || isCurrent
                        ? Colors.green
                        : Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              if (index < totalSteps - 1) const SizedBox(width: 4),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildCurrentStepContent(AppLocalizations l10n) {
    if (_settings == null) {
      return const Center(child: Text('Erreur de chargement'));
    }

    // Determiner quelle etape afficher
    if (!_smsVerified && _settings!.smsEnabled) {
      return _buildSmsStep(l10n);
    }

    if (!_emailVerified && _settings!.emailEnabled && _settings!.canUseEmail) {
      return _buildEmailStep(l10n);
    }

    if (!_biometricVerified && _settings!.biometricEnabled) {
      return _buildBiometricStep(l10n);
    }

    // Toutes les etapes sont completees
    return _buildSuccessView(l10n);
  }

  Widget _buildSmsStep(AppLocalizations l10n) {
    return _buildCodeInputStep(
      icon: Icons.sms,
      iconColor: Colors.blue,
      title: l10n.translate('enter_sms_code'),
      subtitle: '${l10n.translate('code_sent_to')} +224 ${widget.userPhone}',
      controller: _smsCodeController,
      error: _smsError,
      secondsRemaining: _smsSecondsRemaining,
      isSending: _isSendingSms,
      onResend: _smsSecondsRemaining == 0 ? _sendSmsCode : null,
      onVerify: _verifySmsCode,
      l10n: l10n,
    );
  }

  Widget _buildEmailStep(AppLocalizations l10n) {
    return _buildCodeInputStep(
      icon: Icons.email,
      iconColor: Colors.orange,
      title: l10n.translate('enter_email_code'),
      subtitle: '${l10n.translate('code_sent_to')} ${widget.userEmail}',
      controller: _emailCodeController,
      error: _emailError,
      secondsRemaining: _emailSecondsRemaining,
      isSending: _isSendingEmail,
      onResend: _emailSecondsRemaining == 0 ? _sendEmailCode : null,
      onVerify: _verifyEmailCode,
      l10n: l10n,
    );
  }

  Widget _buildCodeInputStep({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required TextEditingController controller,
    required String? error,
    required int secondsRemaining,
    required bool isSending,
    required VoidCallback? onResend,
    required VoidCallback onVerify,
    required AppLocalizations l10n,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tete de l'etape
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(icon, color: iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // Champ de code
        TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 6,
          style: const TextStyle(
            fontSize: 32,
            fontWeight: FontWeight.bold,
            letterSpacing: 8,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
          ],
          decoration: InputDecoration(
            hintText: '------',
            counterText: '',
            errorText: error,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onChanged: (value) {
            if (value.length == 6) {
              onVerify();
            }
          },
        ),
        const SizedBox(height: 16),

        // Timer et bouton renvoyer
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (secondsRemaining > 0)
              Text(
                '${l10n.translate('code_expires_in')} ${secondsRemaining}s',
                style: TextStyle(color: Colors.grey.shade600),
              )
            else if (isSending)
              const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            else
              TextButton.icon(
                onPressed: onResend,
                icon: const Icon(Icons.refresh),
                label: Text(l10n.translate('resend_code')),
              ),
          ],
        ),
        const SizedBox(height: 24),

        // Bouton de verification
        SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _isVerifying ? null : onVerify,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
            child: _isVerifying
                ? const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : Text(
                    l10n.confirm,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
          ),
        ),
      ],
    );
  }

  Widget _buildBiometricStep(AppLocalizations l10n) {
    return Column(
      children: [
        const SizedBox(height: 32),
        Container(
          width: 120,
          height: 120,
          decoration: BoxDecoration(
            color: Colors.green.shade50,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.fingerprint,
            size: 64,
            color: Colors.green.shade700,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          l10n.translate('use_biometric'),
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          _biometricTypeName,
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey.shade600,
          ),
        ),
        const SizedBox(height: 32),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: _verifyBiometric,
            icon: const Icon(Icons.fingerprint),
            label: Text(
              l10n.translate('use_biometric'),
              style: const TextStyle(fontSize: 18),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSuccessView(AppLocalizations l10n) {
    return Column(
      children: [
        const SizedBox(height: 48),
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            color: Colors.green.shade100,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.check,
            size: 64,
            color: Colors.green.shade700,
          ),
        ),
        const SizedBox(height: 24),
        Text(
          l10n.translate('success'),
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.green,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          'Verification terminee',
          style: TextStyle(
            fontSize: 16,
            color: Colors.grey.shade600,
          ),
        ),
      ],
    );
  }
}
