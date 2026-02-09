# PayGuinee Backend API

Backend API server for PayGuinee mobile payment application.

## Tech Stack

- **Runtime**: Node.js 18+
- **Framework**: Express.js
- **Database**: PostgreSQL
- **ORM**: Prisma
- **Authentication**: JWT
- **Payment Gateway**: Flutterwave

## Quick Start

### 1. Install Dependencies

```bash
cd backend
npm install
```

### 2. Configure Environment

Copy `.env.example` to `.env` and fill in your values:

```bash
cp .env.example .env
```

Required configuration:
- `DATABASE_URL` - PostgreSQL connection string
- `JWT_SECRET` - Secret key for JWT tokens
- `FLUTTERWAVE_SECRET_KEY` - Flutterwave API key

### 3. Setup Database

```bash
# Generate Prisma client
npm run db:generate

# Run migrations
npm run db:migrate

# Seed initial data
npm run db:seed
```

### 4. Start Server

```bash
# Development (with auto-reload)
npm run dev

# Production
npm start
```

Server will run on `http://localhost:3000`

## API Endpoints

### Authentication
- `POST /api/auth/register` - Register new user
- `POST /api/auth/login` - Login
- `POST /api/auth/logout` - Logout
- `GET /api/auth/me` - Get current user

### Users
- `GET /api/users/profile` - Get profile
- `PUT /api/users/profile` - Update profile
- `PUT /api/users/mobile-money` - Update mobile money numbers
- `PUT /api/users/bank-account` - Update bank account
- `POST /api/users/become-merchant` - Register as merchant

### Transactions
- `POST /api/transactions/qr-payment` - Create QR payment
- `POST /api/transactions/:id/pay/mobile-money` - Pay with mobile money
- `POST /api/transactions/:id/pay/flutterwave` - Pay with Flutterwave
- `GET /api/transactions` - List transactions
- `GET /api/transactions/:id` - Get transaction

### International Transfers
- `POST /api/transfers/estimate` - Get transfer estimate
- `POST /api/transfers/send` - Send money abroad
- `POST /api/transfers/receive` - Receive money
- `GET /api/transfers/lookup/:code` - Lookup by pickup code
- `GET /api/transfers` - List transfers

### Exchange Rates
- `GET /api/exchange-rates` - Get all rates
- `GET /api/exchange-rates/convert` - Convert currency

### Merchants
- `GET /api/merchants/:code` - Get merchant info
- `GET /api/merchants/me/stats` - Merchant statistics
- `GET /api/merchants/me/transactions` - Merchant transactions

### Admin
- `GET /api/admin/dashboard` - Dashboard stats
- `GET /api/admin/users` - List users
- `GET /api/admin/transactions` - List all transactions
- `GET /api/admin/transfers` - List all transfers

## Test Accounts

After seeding, you can use these test accounts:

| Role | Phone | Password |
|------|-------|----------|
| Admin | +224620000000 | Admin123! |
| Merchant | +224621000000 | Merchant123! |
| User | +224622000000 | User123! |

## Deployment

### Using Docker

```bash
docker build -t payguinee-api .
docker run -p 3000:3000 payguinee-api
```

### Environment Variables for Production

```env
NODE_ENV=production
DATABASE_URL=postgresql://...
JWT_SECRET=your-production-secret
FLUTTERWAVE_SECRET_KEY=your-live-key
```

## Payment Integration

### Flutterwave
1. Create account at flutterwave.com
2. Get API keys from dashboard
3. Set up webhook URL: `https://your-domain/api/webhooks/flutterwave`

### Orange Money (Guinea)
1. Apply for merchant account at Orange Guinea
2. Get API credentials
3. Configure in `.env`

### MTN MoMo (Guinea)
1. Apply at MTN MoMo Developer Portal
2. Get sandbox credentials
3. Configure in `.env`

## License

Proprietary - PayGuinee
