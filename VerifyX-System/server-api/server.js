const express = require('express');
const cors = require('cors');
const Web3 = require('web3');
const path = require('path');
const fs = require('fs');
const admin = require('firebase-admin');
const rateLimit = require('express-rate-limit');

// Load environment variables
require('dotenv').config();

// ═══════════════════════════════════════════════════════════════════════════
// 1. CẤU HÌNH ENVIRONMENT
// ═══════════════════════════════════════════════════════════════════════════
const config = {
  // Blockchain
  privateKey: process.env.BLOCKCHAIN_PRIVATE_KEY,
  network: process.env.BLOCKCHAIN_NETWORK || 'development',
  
  // Network URLs
  networks: {
    development: {
      url: process.env.GANACHE_URL || 'http://127.0.0.1:7545',
      networkId: process.env.GANACHE_NETWORK_ID || '5777'
    },
    testnet: {
      url: process.env.SEPOLIA_URL,
      networkId: process.env.SEPOLIA_NETWORK_ID || '11155111'
    },
    mainnet: {
      url: process.env.MAINNET_URL,
      networkId: process.env.MAINNET_NETWORK_ID || '1'
    }
  },
  
  // Security
  apiKey: process.env.API_KEY,
  jwtSecret: process.env.JWT_SECRET,
  jwtExpiresIn: process.env.JWT_EXPIRES_IN || '7d',
  
  // Rate Limiting
  rateLimitMax: parseInt(process.env.RATE_LIMIT_MAX) || 100,
  rateLimitWindowMs: parseInt(process.env.RATE_LIMIT_WINDOW_MS) || 15 * 60 * 1000,
  
  // Server
  port: process.env.PORT || 3000,
  nodeEnv: process.env.NODE_ENV || 'development'
};

// Validate required environment variables
if (!config.privateKey) {
  console.error("❌ LOI: Thieu BLOCKCHAIN_PRIVATE_KEY trong file .env");
  process.exit(1);
}

console.log(`🌐 Network: ${config.network}`);
console.log(`🔒 API Key: ${config.apiKey ? 'Configured' : 'NOT SET (Warning!)'}`);

// ═══════════════════════════════════════════════════════════════════════════
// 2. CẤU HÌNH FIREBASE ADMIN
// ═══════════════════════════════════════════════════════════════════════════
try {
  const serviceAccount = require('./serviceAccountKey.json');
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount)
  });
  console.log("✅ Ket noi Firebase Admin thanh cong!");
} catch (error) {
  console.error("❌ LOI: Chua co file 'serviceAccountKey.json'.");
}

const db = admin.firestore();

// ═══════════════════════════════════════════════════════════════════════════
// 3. CẤU HÌNH EXPRESS & MIDDLEWARE
// ═══════════════════════════════════════════════════════════════════════════
const app = express();

// CORS
app.use(cors());
app.use(express.json());

// Rate Limiting - Chống DDoS và lạm dụng API
const limiter = rateLimit({
  windowMs: config.rateLimitWindowMs,
  max: config.rateLimitMax,
  message: {
    success: false,
    error: 'Qua nhieu request! Vui long thu lai sau.',
    retryAfter: Math.ceil(config.rateLimitWindowMs / 1000)
  },
  standardHeaders: true,
  legacyHeaders: false,
});
app.use(limiter);

// API Key Authentication Middleware
const authenticateApiKey = (req, res, next) => {
  // Skip auth in development nếu chưa set API_KEY
  if (config.nodeEnv === 'development' && !config.apiKey) {
    return next();
  }
  
  const apiKey = req.headers['x-api-key'] || req.query.apiKey;
  
  if (!apiKey) {
    return res.status(401).json({
      success: false,
      error: 'API Key khong duoc cung cap',
      code: 'MISSING_API_KEY'
    });
  }
  
  if (apiKey !== config.apiKey) {
    return res.status(403).json({
      success: false,
      error: 'API Key khong hop le',
      code: 'INVALID_API_KEY'
    });
  }
  
  next();
};

// Health check endpoint (không cần auth)
app.get('/health', (req, res) => {
  res.json({
    success: true,
    status: 'healthy',
    network: config.network,
    timestamp: new Date().toISOString()
  });
});

// Apply API key auth to all /api routes
app.use('/api', authenticateApiKey);

// ═══════════════════════════════════════════════════════════════════════════
// 4. CẤU HÌNH BLOCKCHAIN (Hỗ trợ multi-network)
// ═══════════════════════════════════════════════════════════════════════════
const currentNetwork = config.networks[config.network];
if (!currentNetwork || !currentNetwork.url) {
  console.error(`❌ LOI: Network '${config.network}' khong duoc cau hinh!`);
  process.exit(1);
}

const web3 = new Web3(currentNetwork.url);
console.log(`⛓️ Ket noi Blockchain: ${currentNetwork.url}`);

// Đọc Contract
const contractBuildPath = path.resolve(__dirname, '../VerifyX/build/contracts/ProductVerification.json');
if (!fs.existsSync(contractBuildPath)) {
  console.error("❌ LOI: Khong tim thay file build smart contract.");
  console.error("📝 HUONG DAN FIX:");
  console.error("   1. Di chuyen den thu muc VerifyX:");
  console.error("      cd ../VerifyX");
  console.error("   2. Compile smart contract:");
  console.error("      truffle compile");
  console.error("   3. Deploy smart contract:");
  console.error("      truffle migrate --network development");
  console.error("   4. Khoi dong lai server:");
  console.error("      npm start");
  console.warn("⚠️ Server se chay o che do MOCK (khong co blockchain)");
  // Không exit, cho phép server chạy ở chế độ mock
  global.contractMissing = true;
  global.contract = null;
  global.contractAddress = null;
} else {
  global.contractMissing = false;
  
  const contractJson = JSON.parse(fs.readFileSync(contractBuildPath, 'utf8'));
  const networkId = currentNetwork.networkId;
  const contractAddress = contractJson.networks[networkId]?.address;

  if (!contractAddress) {
    console.error(`❌ LOI: Contract chua duoc deploy len network ${networkId}`);
    console.error("   Chay 'truffle migrate --network development' de deploy.");
    console.warn("⚠️ Server se chay o che do MOCK (khong co blockchain)");
    global.contractMissing = true;
    global.contract = null;
    global.contractAddress = null;
  } else {
    const contractABI = contractJson.abi;

    console.log(`📄 Da load hop dong: ProductVerification`);
    console.log(`📍 Dia chi hop dong: ${contractAddress}`);
    
    global.contract = new web3.eth.Contract(contractABI, contractAddress);
    global.contractAddress = contractAddress;
  }
}

// Load account từ private key (nếu có blockchain)
let serverAccount = null;
if (!global.contractMissing && config.privateKey) {
  serverAccount = web3.eth.accounts.privateKeyToAccount(config.privateKey);
  web3.eth.accounts.wallet.add(serverAccount);
  console.log(`👛 May chu su dung vi: ${serverAccount.address}`);
} else if (global.contractMissing) {
  console.log(`👛 Che do MOCK: Khong su dung blockchain`);
}

// ============================================================
// API 1: TẠO LÔ HÀNG (BATCH) - [ĐÃ NÂNG CẤP BLOCK NUMBER]
// ============================================================
app.post('/api/batch/create', async (req, res) => {
  try {
    const { brandId, brandName, batchNumber, productName, manufactureDate, expiryDate, quantity } = req.body;
    console.log(`🔄 [API] Tao lo hang: ${batchNumber}`);

    const blockchainId = Date.now(); 

    // Gửi Transaction lên Ganache
    const tx = await contract.methods.createBatch(
        blockchainId, batchNumber
    ).send({ from: serverAccount.address, gas: 600000 });

    // [QUAN TRỌNG] Lấy số Block từ biên lai giao dịch
    // Web3.js trả về receipt trong biến tx
    const blockNum = tx.blockNumber; 
    console.log(`✅ Blockchain OK. Hash: ${tx.transactionHash} | Block: ${blockNum}`);

    const batchData = {
        batchNumber, productName, brandId, brandName, manufactureDate, expiryDate, 
        quantity: parseInt(quantity), status: 'active', productIds: [],
        // Lưu cả blockNumber vào Firestore
        blockchainData: { 
            id: blockchainId, 
            txHash: tx.transactionHash, 
            blockNumber: Number(blockNum), // Lưu dưới dạng số
            timestamp: Date.now() 
        },
        createdAt: new Date().toISOString(), updatedAt: new Date().toISOString()
    };

    const docRef = await db.collection('batches').add(batchData);
    await docRef.update({ id: docRef.id });

    res.status(201).json({ 
        success: true, 
        batchId: docRef.id, 
        txHash: tx.transactionHash,
        blockNumber: Number(blockNum) // Trả về cho App dùng ngay nếu cần
    });
  } catch (error) {
    console.error("❌ LOI BATCH:", error);
    res.status(500).json({ error: error.toString() });
  }
});

// ============================================================
// API 2: TẠO SẢN PHẨM (PRODUCT)
// ============================================================
app.post('/api/product/create', async (req, res) => {
  try {
    const { 
      brandId, brandName, serialNumber, name, description, ingredients, 
      imageUrl, category, batchId, blockchainBatchId, manufacturingDate, expiryDate 
    } = req.body;

    console.log(`🔄 [API] Tao san pham: ${name} (Serial: ${serialNumber})`);

    // 1. Ghi Blockchain
    const tx = await contract.methods.registerProduct(
      serialNumber, blockchainBatchId 
    ).send({ from: serverAccount.address, gas: 600000 });

    const txHash = tx.transactionHash;
    const blockNum = tx.blockNumber; // Lấy Block Number

    console.log(`✅ Blockchain OK: ${txHash} (Block ${blockNum})`);

    // 2. Ghi Firebase
    const productData = {
      serialNumber, name, description, ingredients, category, brandId, brandName,
      imageUrl: imageUrl || "", batchId, blockchainBatchId, 
      manufacturingDate, expiryDate,
      blockchainData: { 
          txHash: txHash, 
          blockNumber: Number(blockNum), // Lưu Block Number
          registeredAt: new Date().toISOString() 
      },
      isActive: true, isReported: false, verificationCount: 0,
      createdAt: new Date().toISOString(), updatedAt: new Date().toISOString()
    };

    const docRef = await db.collection('products').add(productData);
    await docRef.update({ id: docRef.id });

    // 3. Cập nhật lô hàng
    await db.collection('batches').doc(batchId).update({
      productIds: admin.firestore.FieldValue.arrayUnion(docRef.id)
    });

    console.log(`✅ Product OK. ID: ${docRef.id}`);
    res.status(201).json({ success: true, productId: docRef.id, txHash: txHash });

  } catch (error) {
    console.error("❌ LOI PRODUCT:", error);
    res.status(500).json({ error: error.toString() });
  }
});

// ============================================================
// API 3: QUÉT CẬP NHẬT TRẠNG THÁI - [FIX LỖI KHÔNG CẬP NHẬT DB]
// ============================================================
app.post('/api/batch/scan', async (req, res) => {
  try {
    const { id, location, status } = req.body; // id ở đây là blockchainId
    console.log(`🔄 [scanBatch] Updating ID=${id} -> Status=${status}`);

    // 1. Gửi lên Blockchain
    const tx = await contract.methods.scanBatch(id, location, status).send({ from: serverAccount.address, gas: 300000 });
    const blockNum = tx.blockNumber;
    
    // 2. [QUAN TRỌNG] Cập nhật lại trạng thái trong Firebase
    // Tìm lô hàng trong Firebase có blockchainData.id trùng với id gửi lên
    const batchQuery = await db.collection('batches').where('blockchainData.id', '==', id).get();

    if (!batchQuery.empty) {
        const batchDoc = batchQuery.docs[0];
        await batchDoc.ref.update({
            status: status,
            // Cập nhật thông tin blockchain mới nhất (để hiện Block mới nhất khi scan)
            'blockchainData.txHash': tx.transactionHash,
            'blockchainData.blockNumber': Number(blockNum),
            updatedAt: new Date().toISOString()
        });
        console.log("✅ Da cap nhat Firestore!");
    } else {
        console.warn("⚠️ Khong tim thay lo hang trong Firestore de update status");
    }

    res.status(201).json({ success: true, txHash: tx.transactionHash, blockNumber: Number(blockNum) });
  } catch (error) {
    console.error("❌ LOI SCAN:", error);
    res.status(500).json({ error: error.message });
  }
});

// ============================================================
// API 4: TRUY XUẤT LỊCH SỬ
// ============================================================
app.get('/api/history/:id', async (req, res) => {
  try {
    const batchId = req.params.id;
    const batch = await contract.methods.batches(batchId).call();
    
    // Web3 trả về boolean đôi khi là string, check kỹ
    if (!batch.isInitialized) return res.status(404).json({ error: `Batch ${batchId} not found` });

    const history = await contract.methods.getBatchHistory(batchId).call();
    
    // Format lại dữ liệu cho đẹp
    const formattedHistory = history.map((record) => ({
      timestamp: new Date(Number(record.timestamp) * 1000).toISOString(),
      location: record.location,
      status: record.status,
      actor: record.actor,
      // Nếu smart contract của bạn có lưu blockNumber trong struct History thì lấy ra, 
      // nếu không thì thôi.
    }));
    res.status(200).json(formattedHistory);
  } catch (error) {
    console.error(error);
    res.status(500).json({ error: error.message });
  }
});

const PORT = config.port;
app.listen(PORT, () => {
  console.log(`🚀 May chu VerifyX dang chay tai http://localhost:${PORT}`);
  console.log(`📋 Network: ${config.network} | Environment: ${config.nodeEnv}`);
  if (config.nodeEnv === 'development') {
    console.log(`⚠️ DEVELOPMENT MODE - API Key auth co the bi bo qua!`);
  }
});