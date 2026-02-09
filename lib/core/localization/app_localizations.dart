import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Service de localisation multi-langue
class AppLocalizations {
  final Locale locale;

  AppLocalizations(this.locale);

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [
    Locale('fr', 'FR'), // Francais
    Locale('en', 'US'), // Anglais
    Locale('ff', 'GN'), // Pular (Fulfulde)
    Locale('sus', 'GN'), // Soussou
    Locale('man', 'GN'), // Malinke
  ];

  static const Map<String, String> _languageNames = {
    'fr': 'Francais',
    'en': 'English',
    'ff': 'Pular',
    'sus': 'Soussou',
    'man': 'Malinke',
  };

  static String getLanguageName(String code) => _languageNames[code] ?? code;

  // Traductions
  static final Map<String, Map<String, String>> _localizedValues = {
    'fr': {
      'app_name': 'PayGuinee',
      'app_subtitle': 'Paiements mobiles pour la Guinee',
      'home': 'Accueil',
      'merchant': 'Marchand',
      'client': 'Client',
      'history': 'Historique',
      'settings': 'Parametres',
      'send_money': 'Envoyer de l\'argent',
      'receive_money': 'Recevoir de l\'argent',
      'scan_qr': 'Scanner le QR Code',
      'generate_qr': 'Generer un QR Code',
      'amount': 'Montant',
      'recipient': 'Destinataire',
      'sender': 'Expediteur',
      'phone': 'Telephone',
      'name': 'Nom',
      'email': 'Email',
      'password': 'Mot de passe',
      'login': 'Connexion',
      'register': 'Inscription',
      'logout': 'Deconnexion',
      'confirm': 'Confirmer',
      'cancel': 'Annuler',
      'continue': 'Continuer',
      'save': 'Sauvegarder',
      'delete': 'Supprimer',
      'search': 'Rechercher',
      'filter': 'Filtrer',
      'date': 'Date',
      'status': 'Statut',
      'pending': 'En attente',
      'completed': 'Complete',
      'failed': 'Echoue',
      'fees': 'Frais',
      'total': 'Total',
      'balance': 'Solde',
      'transfer': 'Transfert',
      'payment': 'Paiement',
      'international': 'International',
      'dark_mode': 'Mode sombre',
      'language': 'Langue',
      'notifications': 'Notifications',
      'security': 'Securite',
      'biometric': 'Biometrique',
      'help': 'Aide',
      'about': 'A propos',
      'contact': 'Contact',
      'terms': 'Conditions d\'utilisation',
      'privacy': 'Politique de confidentialite',
      'success': 'Succes',
      'error': 'Erreur',
      'loading': 'Chargement...',
      'no_data': 'Aucune donnee',
      'retry': 'Reessayer',
      'offline': 'Hors ligne',
      'online': 'En ligne',
      // Page d'accueil
      'i_am_merchant': 'Je suis Marchand',
      'i_am_client': 'Je suis Client',
      'merchant_subtitle': 'Generer un QR Code pour recevoir un paiement',
      'client_subtitle': 'Scanner un QR Code pour payer',
      'international_transfers': 'Transferts Internationaux',
      'send': 'Envoyer',
      'receive': 'Recevoir',
      'to_abroad': 'Vers l\'etranger',
      'from_abroad': 'Depuis l\'etranger',
      'send_to_guinea': 'Envoyer vers la Guinee',
      'from_abroad_to_guinea': 'Depuis l\'etranger vers la Guinee',
      'services': 'Services',
      'airtime': 'Credit',
      'bills': 'Factures',
      'request': 'Demander',
      'savings': 'Epargne',
      'contacts': 'Contacts',
      // Espace Marchand
      'merchant_space': 'Espace Marchand',
      'receive_payment': 'Recevoir un paiement',
      'dashboard': 'Tableau de bord',
      'stats_revenue': 'Statistiques et revenus',
      'products_catalog': 'Catalogue Produits',
      'manage_products': 'Gerer vos produits',
      'loyalty_program': 'Programme Fidelite',
      'reward_clients': 'Recompenser vos clients',
      'configuration': 'Configuration',
      'merchant_settings': 'Parametres marchand',
      // Parametres
      'account': 'Compte',
      'profile': 'Profil',
      'edit_personal_info': 'Modifier vos informations personnelles',
      'change_password': 'Changer le mot de passe',
      'change_password_subtitle': 'Modifier votre mot de passe',
      'manage_contacts': 'Gerer vos contacts favoris',
      'appearance': 'Apparence',
      'enabled': 'Active',
      'disabled': 'Desactive',
      'biometric_auth': 'Authentification biometrique',
      'pin_code': 'Code PIN',
      'setup_pin': 'Configurer un code PIN',
      'push_notifications': 'Notifications push',
      'enabled_fem': 'Activees',
      'disabled_fem': 'Desactivees',
      'about_payguinee': 'A propos de PayGuinee',
      'version': 'Version',
      'help_support': 'Aide et support',
      'administration': 'Administration',
      'admin_panel': 'Panneau d\'administration',
      'admin_access': 'Acces reserve aux administrateurs',
      'sign_out': 'Se deconnecter',
      'sign_out_confirm': 'Voulez-vous vraiment vous deconnecter?',
      'delete_account': 'Supprimer le compte',
      'delete_warning': 'Cette action est irreversible!',
      'delete_data_info': 'Toutes vos donnees seront supprimees:',
      'transaction_history': 'Historique des transactions',
      'favorite_contacts': 'Contacts favoris',
      'savings_goals': 'Objectifs d\'epargne',
      'choose_language': 'Choisir la langue',
      // Description app
      'app_description': 'PayGuinee est une application de paiement mobile et de transferts internationaux pour la Guinee.',
      'contacts_label': 'Contacts:',
      // Historique
      'no_transaction': 'Aucune transaction',
      'transactions_appear_here': 'Vos transactions apparaitront ici',
      'transaction_details': 'Details de la transaction',
      'operator': 'Operateur',
      'method': 'Methode',
      'close': 'Fermer',
      'today': 'Aujourd\'hui',
      'yesterday': 'Hier',
      'at': 'a',
      // Contacts
      'choose_contact': 'Choisir un contact',
      'all': 'Tous',
      'favorites': 'Favoris',
      'recent': 'Recents',
      'search_contact': 'Rechercher un contact...',
      'no_contact': 'Aucun contact',
      'new_contact': 'Nouveau contact',
      'delete_contact': 'Supprimer le contact',
      'delete_contact_confirm': 'Voulez-vous supprimer',
      'add': 'Ajouter',
      // Onboarding
      'skip': 'Passer',
      'next': 'Suivant',
      'start': 'Commencer',
      'welcome_title': 'Bienvenue sur PayGuinee',
      'welcome_desc': 'La solution de paiement mobile la plus simple et rapide pour la Guinee.',
      'qr_title': 'Paiements par QR Code',
      'qr_desc': 'Generez ou scannez un QR code pour payer ou recevoir de l\'argent instantanement.',
      'international_title': 'Transferts Internationaux',
      'international_desc': 'Envoyez et recevez de l\'argent depuis l\'etranger avec les meilleurs taux.',
      'multi_operator_title': 'Multi-Operateurs',
      'multi_operator_desc': 'Compatible avec Orange Money, MTN MoMo et Wave. Un seul compte pour tout gerer.',
      'secure_title': 'Securise et Fiable',
      'secure_desc': 'Vos transactions sont protegees avec un chiffrement de niveau bancaire.',
      // Wallet
      'wallet': 'Portefeuille',
      'my_balance': 'Mon solde',
      'deposit': 'Deposer',
      'withdraw': 'Retirer',
      'transfer': 'Transferer',
      'deposit_from': 'Deposer depuis',
      'withdraw_to': 'Retirer vers',
      'transfer_to': 'Transferer vers',
      'insufficient_balance': 'Solde insuffisant',
      'deposit_success': 'Depot reussi',
      'withdraw_success': 'Retrait reussi',
      'transfer_success': 'Transfert reussi',
      'pay_with_wallet': 'Payer avec le portefeuille',
      'fund_from_wallet': 'Financer depuis le portefeuille',
      // 2FA
      'two_factor_auth': 'Authentification 2FA',
      'enter_sms_code': 'Entrez le code SMS',
      'enter_email_code': 'Entrez le code email',
      'code_sent_to': 'Code envoye a',
      'verify_identity': 'Verifiez votre identite',
      'use_biometric': 'Utiliser Face ID / Empreinte',
      'resend_code': 'Renvoyer le code',
      'code_expires_in': 'Le code expire dans',
      'invalid_code': 'Code invalide',
      'code_expired': 'Code expire',
      'too_many_attempts': 'Trop de tentatives',
      '2fa_settings': 'Parametres 2FA',
      'sms_verification': 'Verification SMS',
      'email_verification': 'Verification Email',
      'biometric_verification': 'Verification biometrique',
      'transaction_threshold': 'Seuil de transaction',
      'verify_for_transaction': 'Verification requise pour cette transaction',
    },
    'en': {
      'app_name': 'PayGuinea',
      'app_subtitle': 'Mobile payments for Guinea',
      'home': 'Home',
      'merchant': 'Merchant',
      'client': 'Client',
      'history': 'History',
      'settings': 'Settings',
      'send_money': 'Send money',
      'receive_money': 'Receive money',
      'scan_qr': 'Scan QR Code',
      'generate_qr': 'Generate QR Code',
      'amount': 'Amount',
      'recipient': 'Recipient',
      'sender': 'Sender',
      'phone': 'Phone',
      'name': 'Name',
      'email': 'Email',
      'password': 'Password',
      'login': 'Login',
      'register': 'Register',
      'logout': 'Logout',
      'confirm': 'Confirm',
      'cancel': 'Cancel',
      'continue': 'Continue',
      'save': 'Save',
      'delete': 'Delete',
      'search': 'Search',
      'filter': 'Filter',
      'date': 'Date',
      'status': 'Status',
      'pending': 'Pending',
      'completed': 'Completed',
      'failed': 'Failed',
      'fees': 'Fees',
      'total': 'Total',
      'balance': 'Balance',
      'transfer': 'Transfer',
      'payment': 'Payment',
      'international': 'International',
      'dark_mode': 'Dark mode',
      'language': 'Language',
      'notifications': 'Notifications',
      'security': 'Security',
      'biometric': 'Biometric',
      'help': 'Help',
      'about': 'About',
      'contact': 'Contact',
      'terms': 'Terms of use',
      'privacy': 'Privacy policy',
      'success': 'Success',
      'error': 'Error',
      'loading': 'Loading...',
      'no_data': 'No data',
      'retry': 'Retry',
      'offline': 'Offline',
      'online': 'Online',
      // Home page
      'i_am_merchant': 'I am a Merchant',
      'i_am_client': 'I am a Client',
      'merchant_subtitle': 'Generate a QR Code to receive payment',
      'client_subtitle': 'Scan a QR Code to pay',
      'international_transfers': 'International Transfers',
      'send': 'Send',
      'receive': 'Receive',
      'to_abroad': 'To abroad',
      'from_abroad': 'From abroad',
      'send_to_guinea': 'Send to Guinea',
      'from_abroad_to_guinea': 'From abroad to Guinea',
      'services': 'Services',
      'airtime': 'Airtime',
      'bills': 'Bills',
      'request': 'Request',
      'savings': 'Savings',
      'contacts': 'Contacts',
      // Merchant space
      'merchant_space': 'Merchant Space',
      'receive_payment': 'Receive a payment',
      'dashboard': 'Dashboard',
      'stats_revenue': 'Statistics and revenue',
      'products_catalog': 'Products Catalog',
      'manage_products': 'Manage your products',
      'loyalty_program': 'Loyalty Program',
      'reward_clients': 'Reward your clients',
      'configuration': 'Configuration',
      'merchant_settings': 'Merchant settings',
      // Settings
      'account': 'Account',
      'profile': 'Profile',
      'edit_personal_info': 'Edit your personal information',
      'change_password': 'Change password',
      'change_password_subtitle': 'Change your password',
      'manage_contacts': 'Manage your favorite contacts',
      'appearance': 'Appearance',
      'enabled': 'Enabled',
      'disabled': 'Disabled',
      'biometric_auth': 'Biometric authentication',
      'pin_code': 'PIN Code',
      'setup_pin': 'Set up a PIN code',
      'push_notifications': 'Push notifications',
      'enabled_fem': 'Enabled',
      'disabled_fem': 'Disabled',
      'about_payguinee': 'About PayGuinea',
      'version': 'Version',
      'help_support': 'Help and support',
      'administration': 'Administration',
      'admin_panel': 'Admin panel',
      'admin_access': 'Access reserved for administrators',
      'sign_out': 'Sign out',
      'sign_out_confirm': 'Do you really want to sign out?',
      'delete_account': 'Delete account',
      'delete_warning': 'This action is irreversible!',
      'delete_data_info': 'All your data will be deleted:',
      'transaction_history': 'Transaction history',
      'favorite_contacts': 'Favorite contacts',
      'savings_goals': 'Savings goals',
      'choose_language': 'Choose language',
      // App description
      'app_description': 'PayGuinea is a mobile payment and international transfer application for Guinea.',
      'contacts_label': 'Contacts:',
      // History
      'no_transaction': 'No transaction',
      'transactions_appear_here': 'Your transactions will appear here',
      'transaction_details': 'Transaction details',
      'operator': 'Operator',
      'method': 'Method',
      'close': 'Close',
      'today': 'Today',
      'yesterday': 'Yesterday',
      'at': 'at',
      // Contacts
      'choose_contact': 'Choose a contact',
      'all': 'All',
      'favorites': 'Favorites',
      'recent': 'Recent',
      'search_contact': 'Search a contact...',
      'no_contact': 'No contact',
      'new_contact': 'New contact',
      'delete_contact': 'Delete contact',
      'delete_contact_confirm': 'Do you want to delete',
      'add': 'Add',
      // Onboarding
      'skip': 'Skip',
      'next': 'Next',
      'start': 'Get Started',
      'welcome_title': 'Welcome to PayGuinea',
      'welcome_desc': 'The simplest and fastest mobile payment solution for Guinea.',
      'qr_title': 'QR Code Payments',
      'qr_desc': 'Generate or scan a QR code to pay or receive money instantly.',
      'international_title': 'International Transfers',
      'international_desc': 'Send and receive money from abroad with the best rates.',
      'multi_operator_title': 'Multi-Operators',
      'multi_operator_desc': 'Compatible with Orange Money, MTN MoMo and Wave. One account to manage everything.',
      'secure_title': 'Secure and Reliable',
      'secure_desc': 'Your transactions are protected with bank-level encryption.',
      // Wallet
      'wallet': 'Wallet',
      'my_balance': 'My balance',
      'deposit': 'Deposit',
      'withdraw': 'Withdraw',
      'transfer': 'Transfer',
      'deposit_from': 'Deposit from',
      'withdraw_to': 'Withdraw to',
      'transfer_to': 'Transfer to',
      'insufficient_balance': 'Insufficient balance',
      'deposit_success': 'Deposit successful',
      'withdraw_success': 'Withdrawal successful',
      'transfer_success': 'Transfer successful',
      'pay_with_wallet': 'Pay with wallet',
      'fund_from_wallet': 'Fund from wallet',
      // 2FA
      'two_factor_auth': '2FA Authentication',
      'enter_sms_code': 'Enter SMS code',
      'enter_email_code': 'Enter email code',
      'code_sent_to': 'Code sent to',
      'verify_identity': 'Verify your identity',
      'use_biometric': 'Use Face ID / Fingerprint',
      'resend_code': 'Resend code',
      'code_expires_in': 'Code expires in',
      'invalid_code': 'Invalid code',
      'code_expired': 'Code expired',
      'too_many_attempts': 'Too many attempts',
      '2fa_settings': '2FA Settings',
      'sms_verification': 'SMS Verification',
      'email_verification': 'Email Verification',
      'biometric_verification': 'Biometric Verification',
      'transaction_threshold': 'Transaction threshold',
      'verify_for_transaction': 'Verification required for this transaction',
    },
    'ff': { // Pular
      'app_name': 'PayGuinee',
      'app_subtitle': 'Yoɓre ceede e Gine',
      'home': 'Jaɓɓorgo',
      'merchant': 'Julaaɗo',
      'client': 'Kiliya',
      'history': 'Taariika',
      'settings': 'Teelte',
      'send_money': 'Neldu ceede',
      'receive_money': 'Jaɓɓu ceede',
      'amount': 'Tottere',
      'phone': 'Telefon',
      'name': 'Innde',
      'confirm': 'Tabbintinde',
      'cancel': 'Haɗu',
      'i_am_merchant': 'Miin ko julaaɗo',
      'i_am_client': 'Miin ko kiliya',
      'merchant_subtitle': 'Waɗu QR Code ngam jaɓɓaade ceede',
      'client_subtitle': 'Yiytu QR Code ngam yoɓde',
      'international_transfers': 'Nelaaɗe adunaaru',
      'send': 'Neldu',
      'receive': 'Jaɓɓu',
      'services': 'Gollorɗe',
      'airtime': 'Kereditaaji',
      'bills': 'Faktiirji',
      'savings': 'Mooftugol',
      'contacts': 'Jokkondirɗi',
      'sign_out': 'Yaltu',
      'delete': 'Momtu',
      'save': 'Mooftu',
      'search': 'Yiytu',
    },
    'sus': { // Soussou
      'app_name': 'PayGuinee',
      'app_subtitle': 'Kobi sarafe Gine',
      'home': 'Banxi',
      'merchant': 'Yulaya',
      'client': 'Sarima',
      'history': 'Taruxui',
      'settings': 'Saxanse',
      'send_money': 'Kobi rasani',
      'receive_money': 'Kobi tongo',
      'amount': 'Yati',
      'phone': 'Telefoni',
      'name': 'Xili',
      'confirm': 'Laxi',
      'cancel': 'Bɔxi',
      'i_am_merchant': 'N na yulaya',
      'i_am_client': 'N na sarima',
      'merchant_subtitle': 'QR Code yalanfe kobi tongode',
      'client_subtitle': 'QR Code mato kobi fire',
      'international_transfers': 'Kobi xaninyi duniɲa',
      'send': 'Rasani',
      'receive': 'Tongo',
      'services': 'Wali',
      'airtime': 'Keredi',
      'bills': 'Fakiture',
      'savings': 'Kobi malanfe',
      'contacts': 'Mixie',
      'sign_out': 'Mini',
      'delete': 'Kana',
      'save': 'Rataxun',
      'search': 'Fen',
    },
    'man': { // Malinke
      'app_name': 'PayGuinee',
      'app_subtitle': 'Wari sarafe Gine kɔnɔ',
      'home': 'So',
      'merchant': 'Julaa',
      'client': 'Mɔgɔ',
      'history': 'Tariku',
      'settings': 'Labɛnw',
      'send_money': 'Wari ci',
      'receive_money': 'Wari ta',
      'amount': 'Hakɛ',
      'phone': 'Telefɔni',
      'name': 'Tɔgɔ',
      'confirm': 'Sabati',
      'cancel': 'A dabila',
      'i_am_merchant': 'Ne ye julaa ye',
      'i_am_client': 'Ne ye sanfɛla ye',
      'merchant_subtitle': 'QR Code da walasa ka wari sɔrɔ',
      'client_subtitle': 'QR Code lajɛ walasa ka sara',
      'international_transfers': 'Wari ciw diɲɛ kɔnɔ',
      'send': 'Ci',
      'receive': 'Ta',
      'services': 'Baara',
      'airtime': 'Keredi',
      'bills': 'Fakitiri',
      'savings': 'Wari mara',
      'contacts': 'Teriw',
      'sign_out': 'Bɔ',
      'delete': 'Bɔ',
      'save': 'Mara',
      'search': 'Ɲini',
    },
  };

  String translate(String key) {
    return _localizedValues[locale.languageCode]?[key] ??
        _localizedValues['fr']?[key] ??
        key;
  }

  // Raccourcis courants
  String get appName => translate('app_name');
  String get appSubtitle => translate('app_subtitle');
  String get home => translate('home');
  String get merchant => translate('merchant');
  String get client => translate('client');
  String get history => translate('history');
  String get settings => translate('settings');
  String get sendMoney => translate('send_money');
  String get receiveMoney => translate('receive_money');
  String get amount => translate('amount');
  String get confirm => translate('confirm');
  String get cancel => translate('cancel');
  String get loading => translate('loading');

  // Page d'accueil
  String get iAmMerchant => translate('i_am_merchant');
  String get iAmClient => translate('i_am_client');
  String get merchantSubtitle => translate('merchant_subtitle');
  String get clientSubtitle => translate('client_subtitle');
  String get internationalTransfers => translate('international_transfers');
  String get send => translate('send');
  String get receive => translate('receive');
  String get toAbroad => translate('to_abroad');
  String get fromAbroad => translate('from_abroad');
  String get sendToGuinea => translate('send_to_guinea');
  String get fromAbroadToGuinea => translate('from_abroad_to_guinea');
  String get services => translate('services');
  String get airtime => translate('airtime');
  String get bills => translate('bills');
  String get request => translate('request');
  String get savings => translate('savings');
  String get contacts => translate('contacts');

  // Espace Marchand
  String get merchantSpace => translate('merchant_space');
  String get receivePayment => translate('receive_payment');
  String get dashboard => translate('dashboard');
  String get statsRevenue => translate('stats_revenue');
  String get productsCatalog => translate('products_catalog');
  String get manageProducts => translate('manage_products');
  String get loyaltyProgram => translate('loyalty_program');
  String get rewardClients => translate('reward_clients');
  String get configuration => translate('configuration');
  String get merchantSettings => translate('merchant_settings');
  String get generateQr => translate('generate_qr');

  // Parametres
  String get account => translate('account');
  String get profile => translate('profile');
  String get editPersonalInfo => translate('edit_personal_info');
  String get changePassword => translate('change_password');
  String get changePasswordSubtitle => translate('change_password_subtitle');
  String get manageContacts => translate('manage_contacts');
  String get appearance => translate('appearance');
  String get enabled => translate('enabled');
  String get disabled => translate('disabled');
  String get darkMode => translate('dark_mode');
  String get language => translate('language');
  String get security => translate('security');
  String get biometricAuth => translate('biometric_auth');
  String get pinCode => translate('pin_code');
  String get setupPin => translate('setup_pin');
  String get notifications => translate('notifications');
  String get pushNotifications => translate('push_notifications');
  String get enabledFem => translate('enabled_fem');
  String get disabledFem => translate('disabled_fem');
  String get about => translate('about');
  String get aboutPayguinee => translate('about_payguinee');
  String get version => translate('version');
  String get terms => translate('terms');
  String get privacy => translate('privacy');
  String get helpSupport => translate('help_support');
  String get administration => translate('administration');
  String get adminPanel => translate('admin_panel');
  String get adminAccess => translate('admin_access');
  String get signOut => translate('sign_out');
  String get signOutConfirm => translate('sign_out_confirm');
  String get deleteAccount => translate('delete_account');
  String get deleteWarning => translate('delete_warning');
  String get deleteDataInfo => translate('delete_data_info');
  String get transactionHistory => translate('transaction_history');
  String get favoriteContacts => translate('favorite_contacts');
  String get savingsGoals => translate('savings_goals');
  String get chooseLanguage => translate('choose_language');
  String get appDescription => translate('app_description');
  String get contactsLabel => translate('contacts_label');
  String get save => translate('save');
  String get delete => translate('delete');
  String get search => translate('search');

  // Historique
  String get noTransaction => translate('no_transaction');
  String get transactionsAppearHere => translate('transactions_appear_here');
  String get transactionDetails => translate('transaction_details');
  String get operator => translate('operator');
  String get method => translate('method');
  String get close => translate('close');
  String get today => translate('today');
  String get yesterday => translate('yesterday');
  String get at => translate('at');
  String get error => translate('error');
  String get phone => translate('phone');
  String get status => translate('status');
  String get date => translate('date');

  // Contacts
  String get chooseContact => translate('choose_contact');
  String get all => translate('all');
  String get favorites => translate('favorites');
  String get recent => translate('recent');
  String get searchContact => translate('search_contact');
  String get noContact => translate('no_contact');
  String get newContact => translate('new_contact');
  String get deleteContact => translate('delete_contact');
  String get deleteContactConfirm => translate('delete_contact_confirm');
  String get add => translate('add');
  String get name => translate('name');

  // Onboarding
  String get skip => translate('skip');
  String get next => translate('next');
  String get start => translate('start');
  String get welcomeTitle => translate('welcome_title');
  String get welcomeDesc => translate('welcome_desc');
  String get qrTitle => translate('qr_title');
  String get qrDesc => translate('qr_desc');
  String get internationalTitle => translate('international_title');
  String get internationalDesc => translate('international_desc');
  String get multiOperatorTitle => translate('multi_operator_title');
  String get multiOperatorDesc => translate('multi_operator_desc');
  String get secureTitle => translate('secure_title');
  String get secureDesc => translate('secure_desc');
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return ['fr', 'en', 'ff', 'sus', 'man'].contains(locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

/// Provider pour la langue
class LocaleProvider extends ChangeNotifier {
  Locale _locale = const Locale('fr', 'FR');

  Locale get locale => _locale;

  LocaleProvider() {
    _loadLocale();
  }

  Future<void> _loadLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final langCode = prefs.getString('language_code') ?? 'fr';
    final countryCode = prefs.getString('country_code') ?? 'FR';
    _locale = Locale(langCode, countryCode);
    notifyListeners();
  }

  Future<void> setLocale(Locale locale) async {
    if (_locale == locale) return; // Eviter les rebuilds inutiles

    _locale = locale;
    notifyListeners(); // Notifier immediatement pour mettre a jour l'UI

    // Sauvegarder en arriere-plan
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language_code', locale.languageCode);
    await prefs.setString('country_code', locale.countryCode ?? '');
  }
}

/// Delegate personnalisé pour MaterialLocalizations avec fallback vers français
class FallbackMaterialLocalizationsDelegate extends LocalizationsDelegate<MaterialLocalizations> {
  const FallbackMaterialLocalizationsDelegate();

  // Langues supportées nativement par Material
  static const _supportedLanguages = ['en', 'fr', 'es', 'de', 'it', 'pt', 'ar', 'zh', 'ja', 'ko', 'ru'];

  @override
  bool isSupported(Locale locale) => true; // Accepte toutes les langues

  @override
  Future<MaterialLocalizations> load(Locale locale) async {
    // Si la langue est supportée nativement, utiliser le delegate standard
    if (_supportedLanguages.contains(locale.languageCode)) {
      return GlobalMaterialLocalizations.delegate.load(locale);
    }
    // Sinon, fallback vers le français
    return GlobalMaterialLocalizations.delegate.load(const Locale('fr', 'FR'));
  }

  @override
  bool shouldReload(FallbackMaterialLocalizationsDelegate old) => false;
}

/// Delegate personnalisé pour CupertinoLocalizations avec fallback vers français
class FallbackCupertinoLocalizationsDelegate extends LocalizationsDelegate<CupertinoLocalizations> {
  const FallbackCupertinoLocalizationsDelegate();

  static const _supportedLanguages = ['en', 'fr', 'es', 'de', 'it', 'pt', 'ar', 'zh', 'ja', 'ko', 'ru'];

  @override
  bool isSupported(Locale locale) => true;

  @override
  Future<CupertinoLocalizations> load(Locale locale) async {
    if (_supportedLanguages.contains(locale.languageCode)) {
      return GlobalCupertinoLocalizations.delegate.load(locale);
    }
    return GlobalCupertinoLocalizations.delegate.load(const Locale('fr', 'FR'));
  }

  @override
  bool shouldReload(FallbackCupertinoLocalizationsDelegate old) => false;
}
