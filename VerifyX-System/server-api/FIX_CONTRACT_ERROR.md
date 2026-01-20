# Fix Lỗi: "Khong tim thay file build smart contract"

## 🔴 Nguyên Nhân

Server không tìm thấy file `ProductVerification.json` được build từ smart contract Truffle.

## ✅ Giải Pháp

### Cách 1: Sử dụng Script Tự Động (Khuyên Dùng)

```bash
# Trong thư mục server-api
./setup-contract.sh
```

Script sẽ tự động:
1. ✅ Kiểm tra Ganache có đang chạy không
2. ✅ Compile smart contract
3. ✅ Deploy lên Ganache
4. ✅ Tạo file build cần thiết

### Cách 2: Thực Hiện Thủ Công

#### Bước 1: Khởi động Ganache

**Nếu dùng Ganache UI:**
- Mở app Ganache
- Tạo workspace mới hoặc mở workspace có sẵn
- Port: 7545 (mặc định)

**Nếu dùng Ganache CLI:**
```bash
npm install -g ganache
ganache --port 7545
```

#### Bước 2: Compile Smart Contract

```bash
# Di chuyển đến thư mục VerifyX
cd ../VerifyX

# Compile contract
truffle compile
```

Kết quả: File `build/contracts/ProductVerification.json` sẽ được tạo

#### Bước 3: Deploy Smart Contract

```bash
# Deploy lên Ganache (development)
truffle migrate --network development

# Hoặc deploy lại (reset)
truffle migrate --network development --reset
```

#### Bước 4: Khởi động lại Server

```bash
# Quay lại thư mục server-api
cd ../server-api

# Chạy server
npm start
```

## 📁 Cấu Trúc File Cần Thiết

```
VerifyX-System/
├── VerifyX/
│   ├── contracts/
│   │   └── ProductVerification.sol      # Smart contract gốc
│   ├── migrations/
│   │   └── 1_deploy_product_verification.js
│   ├── build/
│   │   └── contracts/
│   │       └── ProductVerification.json # ← File này server cần!
│   └── truffle-config.js
└── server-api/
    ├── server.js
    └── setup-contract.sh
```

## 🔧 Troubleshooting

### Lỗi: "Truffle not found"

```bash
npm install -g truffle
```

### Lỗi: "Cannot connect to Ganache"

- Kiểm tra Ganache có đang chạy không
- Port có đúng 7545 không (check trong truffle-config.js)

### Lỗi: "Network 5777 not found"

Contract chưa được deploy. Chạy:
```bash
cd ../VerifyX
truffle migrate --network development
```

### Lỗi: "Out of gas"

Trong `truffle-config.js`, tăng gas limit:
```javascript
networks: {
  development: {
    host: "127.0.0.1",
    port: 7545,
    network_id: "*",
    gas: 8000000,        // Tăng lên
    gasPrice: 20000000000
  }
}
```

## 🎯 Sau Khi Fix Thành Công

Server sẽ hiển thị:
```
⛓️ Ket noi Blockchain: http://127.0.0.1:7545
📄 Da load hop dong: ProductVerification
📍 Dia chi hop dong: 0x...
👛 May chu su dung vi: 0x...
✅ Server dang chay tren port 3000
```

## 📝 Lưu Ý

1. **Ganache phải chạy trước** khi compile/deploy
2. **Mỗi khi reset Ganache**, cần deploy lại contract:
   ```bash
   truffle migrate --network development --reset
   ```
3. **File build sẽ bị xóa** khi chạy `truffle compile --clean`
4. Server hiện có **chế độ MOCK** - vẫn chạy được dù không có contract (cho development)

## 🚀 Quick Start (Toàn Bộ)

```bash
# Terminal 1: Khởi động Ganache
ganache --port 7545

# Terminal 2: Setup contract và chạy server
cd server-api
./setup-contract.sh
npm start
```

---

**Tài liệu:** [Truffle Documentation](https://trufflesuite.com/docs/)
