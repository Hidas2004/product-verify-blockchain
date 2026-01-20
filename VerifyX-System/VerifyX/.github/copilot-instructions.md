# VerifyX - AI Coding Agent Instructions

## Project Overview
VerifyX is a Flutter blockchain-based product authentication system with multi-role architecture (Consumer, Brand, Admin). Core features: QR code product verification, supply chain tracking on blockchain (Truffle/Ganache), Firebase real-time database, social community features, and AI chat support (Gemini).

## Architecture: Provider + Service Layer + Node.js Middleware

### Three-Tier System
```
Flutter App (lib/) → Node.js Server (server-api/) → Blockchain (Ganache/Truffle)
     ↓                        ↓
  Firebase (Auth, Firestore, Realtime DB)
```

**Critical architectural rules:**
1. **Never query Firebase directly from UI** - Use services only
2. **Services return data, Providers notify listeners** - Separation of concerns
3. **Node.js server is the ONLY blockchain interface** - Flutter NEVER calls Web3 directly
4. **Multi-platform URL handling** - Android emulator uses `10.0.2.2`, iOS/web use `localhost`

### Core Directory Structure
```
lib/
├── models/           # Immutable data models with factory constructors
├── services/         # Business logic: Firebase queries + Node.js API calls
├── providers/        # ChangeNotifier state management
├── screens/          # Role-organized UI (auth/, home/, brand/, admin/)
├── core/
│   ├── auth/         # auth_wrapper.dart (role-based routing)
│   ├── error/        # error_handler.dart (centralized error messages)
│   └── constants/    # app_colors.dart, app_strings.dart
└── blockchain_exports.dart  # Central export file for verification features
```

## Multi-Platform API Configuration

**CRITICAL:** Platform-specific base URLs in ALL services:
```dart
String get _baseUrl {
  if (kIsWeb) return 'http://localhost:3000/api';
  else if (defaultTargetPlatform == TargetPlatform.android) 
    return 'http://10.0.2.2:3000/api';  // Android emulator
  else return 'http://localhost:3000/api';  // iOS/macOS
}
```

## Blockchain Integration (Truffle + Ganache)

### Smart Contract: ProductVerification.sol
- **Location:** `VerifyX/contracts/ProductVerification.sol`
- **Network:** Ganache (127.0.0.1:7545, networkId: 5777)
- **Key functions:** `createBatch(id, name)`, `registerProduct(serialNumber, batchId)`, `recordScan()`

### Build & Deploy Workflow
```bash
# From VerifyX/ directory:
truffle compile              # Generates build/contracts/ProductVerification.json
truffle migrate --network ganache  # Deploys to Ganache

# Start Node.js middleware (separate terminal):
cd server-api && node server.js    # Port 3000
cd server-api && node ai-server.js # Port 3001 (AI chat)
```

### Critical Blockchain Concepts
- **blockchainBatchId (int):** The ONLY link between Firestore and blockchain
  - NEVER use `serialNumber` for blockchain queries (common error)
- **Node.js proxy pattern:** Flutter → `POST /api/product/create` → Node.js → Web3 → Ganache
- **Contract address:** Read from `build/contracts/ProductVerification.json` networks['5777'].address

## Firebase Architecture

### Collections
- `users` - Extended user data with `userType: consumer|brand|admin`
- `products` - Full product data + `blockchainBatchId` reference
- `batches` - Batch metadata (linked to blockchain batch ID)
- `verificationRecords` - Consumer scan history
- `posts` - Community posts with nested likes/comments
- `supportChats` - Admin support tickets (uses Realtime Database for messages)

### Firestore vs Realtime Database Split
- **Firestore:** Static data (products, users, batches)
- **Realtime Database:** Live chat messages (`supportChats/{userId}/messages`)
  - Use `ChatService.listenToMessages()` for real-time streams

## State Management: Provider Pattern

### Provider Registration (main.dart)
```dart
MultiProvider(
  providers: [
    ChangeNotifierProvider(create: (_) => AuthProvider()),
    ChangeNotifierProvider(create: (_) => ProductProvider()),
    ChangeNotifierProvider(create: (_) => VerificationProvider()),
    // ...
  ],
  child: MaterialApp(...)
)
```

### Usage Patterns
```dart
// UI read (triggers rebuild on notifyListeners)
final provider = Provider.of<ProductProvider>(context);
// OR in build method:
Consumer<ProductProvider>(builder: (context, provider, child) => ...)

// Mutation (event handlers) - ALWAYS use listen: false
final provider = Provider.of<ProductProvider>(context, listen: false);
await provider.createProduct(...);
```

### Key Provider Methods
- `AuthProvider.signIn()` - Auto-loads UserModel from Firestore
- `ProductProvider.loadBrandProducts(brandId)` - Fetches brand's products
- `VerificationProvider.verifyProduct(serialNumber)` - Dual check (Firestore + blockchain)

## Critical Data Models

### ProductModel (lib/models/product_model.dart)
**Required for `createProduct()`:**
```dart
serialNumber, name, description, ingredients, category,
batchId, blockchainBatchId (int), brandId, brandName,
manufacturingDate, expiryDate
```
**Common error:** Don't pass `manufacturer` or `warehouseDate` to provider - they're set by ProductService internally.

### UserModel Role System
- **Roles:** `consumer`, `brand`, `admin` (stored as `userType` in Firestore)
- **Routing:** `core/auth/auth_wrapper.dart` reads `userType` and routes to:
  - Consumer → `HomeScreen`
  - Brand → `BrandHomeScreen` (tabs: Dashboard, Products, Batches, Reports, Logs)
  - Admin → `AdminHomeScreen` (tabs: Dashboard, Users, Products, Reports, Chat)

## Development Workflows

### Running the Full Stack
```bash
# Terminal 1 - Start Ganache UI (or CLI)
ganache-cli -d -p 7545  # OR open Ganache UI app

# Terminal 2 - Backend servers
cd server-api
node server.js    # Main API (port 3000)
node ai-server.js # AI chat (port 3001)

# Terminal 3 - Flutter app
cd VerifyX
flutter pub get
flutter run  # Auto-selects device
```

### Adding a New Product Field
1. Update `ProductModel` constructor + `fromFirestore()`
2. Update `ProductService.createProductApi()` request body
3. Update `server-api/server.js` POST `/api/product/create` handler
4. Add UI field in `screens/brand/pages/add_product_screen.dart`

### Fixing Deprecation Warnings (Flutter 3.32+)
**Current analysis:** 141 info/warning issues (mostly deprecations)
```dart
// ❌ OLD (deprecated)
color.withOpacity(0.5)
Radio(groupValue: ..., onChanged: ...)

// ✅ NEW (Flutter 3.32+)
color.withValues(alpha: 0.5)
RadioGroup(value: selected, children: [...])  // OR suppress with // ignore
```

**To suppress temporarily:** Add to function:
```dart
// ignore: deprecated_member_use
```

## Error Handling & Debugging

### Centralized Error Handler
```dart
import 'core/error/error_handler.dart';

try {
  await _service.operation();
} catch (e) {
  final message = ErrorHandler.handle(e);  // User-friendly messages
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
```

### Common Issues
| Issue | Cause | Fix |
|-------|-------|-----|
| Product not found | serialNumber mismatch | Check exact string in Firestore |
| Blockchain verification fails | Node.js not running / batch missing | Start `server.js`, check Ganache logs |
| BuildContext across async | Using context after await | Add `if (!mounted) return;` before UI updates |
| Auth state not updating | Provider not listening | Ensure AuthProvider wraps MaterialApp |
| 10.0.2.2 connection refused | Wrong platform URL | Verify `_baseUrl` logic in service |

### Verification Flow Debugging
1. **Brand creates product** → Check Node.js console logs for blockchain TX hash
2. **Consumer scans QR** → Trace `VerificationService.verifyProductBySerial()`
3. **Verify `blockchainBatchId` used** (NOT `serialNumber`) for blockchain query

## Code Conventions

### Naming Patterns
- Private services: `_firestore`, `_dio`, `_auth`
- Controllers: `_nameController`, `_emailController` (dispose in `dispose()`)
- Loading states: `_isLoading`, `_hasError`
- Firebase dates: Use `_parseDate()` helper for Timestamp conversion

### Date Handling (Firestore Timestamps)
```dart
static DateTime _parseDate(dynamic date) {
  if (date is Timestamp) return date.toDate();
  if (date is String) return DateTime.tryParse(date) ?? DateTime.now();
  return DateTime.now();
}
```

## Key Dependencies
```yaml
# State & Backend
provider: ^6.1.2
firebase_core: ^4.2.0
firebase_auth: ^6.1.1
cloud_firestore: ^6.0.3
firebase_database: ^12.0.3  # Realtime chat

# Blockchain & HTTP
dio: ^5.9.0  # Node.js API client
# Note: NO web3dart - blockchain handled by server-api

# QR & UI
qr_flutter: ^4.1.0
mobile_scanner: ^5.2.3
google_fonts: ^6.2.1
fl_chart: ^0.69.0  # Admin dashboard charts
```

## Essential Files Reference
- `lib/core/auth/auth_wrapper.dart` - Role-based routing logic
- `lib/services/product_service.dart` - Multi-platform URL + API calls
- `lib/providers/providers.dart` - All provider exports
- `server-api/server.js` - Blockchain proxy + product/batch endpoints
- `VerifyX/truffle-config.js` - Ganache network config (port 7545, networkId 5777)
- `VerifyX/contracts/ProductVerification.sol` - Smart contract source

## Testing Commands
```bash
flutter analyze  # Check for issues (currently 141 warnings)
flutter test     # Run unit tests
truffle test     # Test smart contracts
```

## AI Chat Feature (Gemini)
- **Server:** `server-api/ai-server.js` (port 3001)
- **Endpoint:** `POST /api/ai/chat` with `{ "prompt": "..." }`
- **API Key:** Set `GEMINI_API_KEY` in `server-api/.env`
- **Model:** `gemini-pro` (configure in ai-server.js line 23)
