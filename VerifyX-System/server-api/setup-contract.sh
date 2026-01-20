#!/bin/bash

echo "🔧 Setup Smart Contract cho VerifyX"
echo "===================================="

# Di chuyển đến thư mục VerifyX
cd "$(dirname "$0")/../VerifyX" || exit 1

echo "📁 Thu muc hien tai: $(pwd)"

# Kiểm tra Truffle đã cài đặt chưa
if ! command -v truffle &> /dev/null; then
    echo "❌ Truffle chua duoc cai dat!"
    echo "📦 Cai dat Truffle..."
    npm install -g truffle
fi

# Kiểm tra Ganache có đang chạy không
echo "🔍 Kiem tra Ganache..."
if ! nc -z 127.0.0.1 7545 2>/dev/null; then
    echo "⚠️ Ganache chua chay tren port 7545"
    echo "📝 Hay mo Ganache truoc khi chay script nay"
    echo ""
    echo "Hoac cai dat Ganache CLI:"
    echo "  npm install -g ganache"
    echo "  ganache --port 7545"
    exit 1
fi

echo "✅ Ganache dang chay"

# Compile smart contract
echo ""
echo "📦 Compile smart contract..."
truffle compile

if [ $? -ne 0 ]; then
    echo "❌ Compile that bai!"
    exit 1
fi

echo "✅ Compile thanh cong!"

# Deploy smart contract
echo ""
echo "🚀 Deploy smart contract len Ganache..."
truffle migrate --network development --reset

if [ $? -ne 0 ]; then
    echo "❌ Deploy that bai!"
    exit 1
fi

echo ""
echo "✅ HOAN THANH!"
echo "===================================="
echo "📄 Smart contract da duoc compile va deploy"
echo "📁 File build: build/contracts/ProductVerification.json"
echo ""
echo "🚀 Bay gio ban co the chay server:"
echo "   cd ../server-api"
echo "   npm start"
