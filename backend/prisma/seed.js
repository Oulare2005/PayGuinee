/**
 * Database Seed Script
 * Populates the database with initial data
 */

const { PrismaClient } = require('@prisma/client');
const bcrypt = require('bcryptjs');

const prisma = new PrismaClient();

async function main() {
  console.log('Seeding database...');

  // Create admin user
  const adminPassword = await bcrypt.hash('Admin123!', 12);
  const admin = await prisma.user.upsert({
    where: { phone: '+224620000000' },
    update: {},
    create: {
      phone: '+224620000000',
      email: 'admin@payguinee.com',
      passwordHash: adminPassword,
      firstName: 'Admin',
      lastName: 'PayGuinee',
      role: 'SUPER_ADMIN',
      status: 'ACTIVE',
      country: 'GN',
    },
  });
  console.log('Admin user created:', admin.email);

  // Create test merchant
  const merchantPassword = await bcrypt.hash('Merchant123!', 12);
  const merchant = await prisma.user.upsert({
    where: { phone: '+224621000000' },
    update: {},
    create: {
      phone: '+224621000000',
      email: 'merchant@test.com',
      passwordHash: merchantPassword,
      firstName: 'Boutique',
      lastName: 'Madina',
      role: 'MERCHANT',
      status: 'ACTIVE',
      country: 'GN',
      isMerchant: true,
      merchantCode: 'M12345678',
      businessName: 'Boutique Madina',
      orangeMoneyNumber: '+224621000000',
    },
  });
  console.log('Test merchant created:', merchant.businessName);

  // Create test user
  const userPassword = await bcrypt.hash('User123!', 12);
  const user = await prisma.user.upsert({
    where: { phone: '+224622000000' },
    update: {},
    create: {
      phone: '+224622000000',
      email: 'user@test.com',
      passwordHash: userPassword,
      firstName: 'Mamadou',
      lastName: 'Diallo',
      role: 'USER',
      status: 'ACTIVE',
      country: 'GN',
      orangeMoneyNumber: '+224622000000',
    },
  });
  console.log('Test user created:', user.email);

  // Create supported countries
  const countries = [
    { code: 'GN', name: 'Guinea', nameFr: 'Guinee', currency: 'GNF', phonePrefix: '+224', flag: '🇬🇳' },
    { code: 'FR', name: 'France', nameFr: 'France', currency: 'EUR', phonePrefix: '+33', flag: '🇫🇷' },
    { code: 'BE', name: 'Belgium', nameFr: 'Belgique', currency: 'EUR', phonePrefix: '+32', flag: '🇧🇪' },
    { code: 'DE', name: 'Germany', nameFr: 'Allemagne', currency: 'EUR', phonePrefix: '+49', flag: '🇩🇪' },
    { code: 'ES', name: 'Spain', nameFr: 'Espagne', currency: 'EUR', phonePrefix: '+34', flag: '🇪🇸' },
    { code: 'IT', name: 'Italy', nameFr: 'Italie', currency: 'EUR', phonePrefix: '+39', flag: '🇮🇹' },
    { code: 'GB', name: 'United Kingdom', nameFr: 'Royaume-Uni', currency: 'GBP', phonePrefix: '+44', flag: '🇬🇧' },
    { code: 'CH', name: 'Switzerland', nameFr: 'Suisse', currency: 'CHF', phonePrefix: '+41', flag: '🇨🇭' },
    { code: 'US', name: 'United States', nameFr: 'Etats-Unis', currency: 'USD', phonePrefix: '+1', flag: '🇺🇸' },
    { code: 'CA', name: 'Canada', nameFr: 'Canada', currency: 'CAD', phonePrefix: '+1', flag: '🇨🇦' },
    { code: 'SN', name: 'Senegal', nameFr: 'Senegal', currency: 'XOF', phonePrefix: '+221', flag: '🇸🇳' },
    { code: 'CI', name: 'Ivory Coast', nameFr: "Cote d'Ivoire", currency: 'XOF', phonePrefix: '+225', flag: '🇨🇮' },
    { code: 'ML', name: 'Mali', nameFr: 'Mali', currency: 'XOF', phonePrefix: '+223', flag: '🇲🇱' },
  ];

  for (const country of countries) {
    await prisma.country.upsert({
      where: { code: country.code },
      update: country,
      create: country,
    });
  }
  console.log('Countries created:', countries.length);

  // Create default exchange rates (1 foreign currency = X GNF)
  const rates = [
    { fromCurrency: 'EUR', toCurrency: 'GNF', rate: 9350 },
    { fromCurrency: 'USD', toCurrency: 'GNF', rate: 8600 },
    { fromCurrency: 'GBP', toCurrency: 'GNF', rate: 10900 },
    { fromCurrency: 'CHF', toCurrency: 'GNF', rate: 9700 },
    { fromCurrency: 'CAD', toCurrency: 'GNF', rate: 6300 },
    { fromCurrency: 'XOF', toCurrency: 'GNF', rate: 14.25 },
  ];

  for (const rate of rates) {
    await prisma.exchangeRate.upsert({
      where: {
        fromCurrency_toCurrency: {
          fromCurrency: rate.fromCurrency,
          toCurrency: rate.toCurrency,
        },
      },
      update: { rate: rate.rate },
      create: { ...rate, source: 'seed' },
    });
  }
  console.log('Exchange rates created:', rates.length);

  // Create default settings
  const settings = [
    { key: 'min_transaction_gnf', value: '1000' },
    { key: 'max_transaction_gnf', value: '50000000' },
    { key: 'min_transfer_gnf', value: '10000' },
    { key: 'max_transfer_gnf', value: '100000000' },
    { key: 'daily_limit_gnf', value: '500000000' },
    { key: 'maintenance_mode', value: 'false' },
  ];

  for (const setting of settings) {
    await prisma.setting.upsert({
      where: { key: setting.key },
      update: { value: setting.value },
      create: setting,
    });
  }
  console.log('Settings created:', settings.length);

  console.log('Database seeding completed!');
}

main()
  .catch((e) => {
    console.error(e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });
