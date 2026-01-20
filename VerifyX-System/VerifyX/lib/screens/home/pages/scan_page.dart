import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:image_picker/image_picker.dart';
import 'package:google_mlkit_barcode_scanning/google_mlkit_barcode_scanning.dart' as mlkit;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../../../services/verification_service.dart';
import '../../../providers/auth_provider.dart';
import 'verification_result_page.dart';

class ScanPage extends StatefulWidget {
  final VoidCallback? onBackToHome;
  
  const ScanPage({super.key, this.onBackToHome});

  @override
  State<ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<ScanPage> with TickerProviderStateMixin {
  bool _isLoading = false;
  bool _isScanning = false;
  bool _hasScanned = false; // Tránh quét trùng
  late final VerificationService _verificationService;
  late AnimationController _scanAnimationController;
  late AnimationController _pulseAnimationController;
  late Animation<double> _scanAnimation;
  late Animation<double> _pulseAnimation;
  
  MobileScannerController? _cameraController;

  @override
  void initState() {
    super.initState();
    _verificationService = VerificationService();
    
    // Animation cho scan line
    _scanAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
    
    _scanAnimation = Tween<double>(begin: -1, end: 1).animate(
      CurvedAnimation(parent: _scanAnimationController, curve: Curves.easeInOut),
    );
    
    // Animation cho pulse effect
    _pulseAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _pulseAnimationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _scanAnimationController.dispose();
    _pulseAnimationController.dispose();
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFF4CAF50).withOpacity(0.1),
              const Color(0xFF66BB6A).withOpacity(0.05),
              Colors.white,
            ],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.of(context).size.height - MediaQuery.of(context).padding.top - MediaQuery.of(context).padding.bottom,
              ),
              child: IntrinsicHeight(
                child: Column(
                  children: [
              // Header hiện đại
              Container(
                padding: EdgeInsets.all(
                  MediaQuery.of(context).size.width < 360 ? 16 : 20,
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.06),
                                blurRadius: 12,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: IconButton(
                            icon: Icon(
                              Icons.arrow_back_rounded,
                              size: MediaQuery.of(context).size.width < 360 ? 22 : 24,
                            ),
                            onPressed: () {
                              if (widget.onBackToHome != null) {
                                widget.onBackToHome!();
                              } else {
                                Navigator.of(context).pop();
                              }
                            },
                            color: Colors.black87,
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: Text(
                              'Quét mã sản phẩm',
                              style: TextStyle(
                                fontSize: MediaQuery.of(context).size.width < 360 ? 18 : 22,
                                fontWeight: FontWeight.bold,
                                color: Colors.black87,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ),
                        SizedBox(width: MediaQuery.of(context).size.width < 360 ? 40 : 48),
                      ],
                    ),
                    SizedBox(height: MediaQuery.of(context).size.width < 360 ? 12 : 20),
                    Text(
                      'Quét mã QR để xác thực sản phẩm',
                      style: TextStyle(
                        fontSize: MediaQuery.of(context).size.width < 360 ? 13 : 15,
                        color: Colors.grey[600],
                        fontWeight: FontWeight.w500,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
              
              const Spacer(),
              
              // Scan Frame với Animation - Theme xanh lá
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: MediaQuery.of(context).size.width < 360 ? 20 : 32,
                ),
                child: Column(
                  children: [
                    // Animated Scan Frame
                    AnimatedBuilder(
                      animation: _pulseAnimation,
                      builder: (context, child) {
                        final scanSize = MediaQuery.of(context).size.width < 360 ? 260.0 : 300.0;
                        return Transform.scale(
                          scale: _isScanning ? _pulseAnimation.value : 1.0,
                          child: Container(
                            width: scanSize,
                            height: scanSize,
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(32),
                              border: Border.all(
                                color: _isScanning 
                                    ? const Color(0xFF4CAF50).withOpacity(0.3)
                                    : Colors.grey.withOpacity(0.2),
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: const Color(0xFF4CAF50).withOpacity(_isScanning ? 0.3 : 0.15),
                                  blurRadius: _isScanning ? 40 : 24,
                                  spreadRadius: _isScanning ? 8 : 2,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(30),
                              child: Stack(
                                children: [
                                  // Background gradient
                                  Container(
                                    decoration: BoxDecoration(
                                      gradient: LinearGradient(
                                        begin: Alignment.topLeft,
                                        end: Alignment.bottomRight,
                                        colors: _isScanning
                                            ? [
                                                const Color(0xFF4CAF50).withOpacity(0.05),
                                                const Color(0xFF66BB6A).withOpacity(0.05),
                                              ]
                                            : [
                                                Colors.white,
                                                Colors.white,
                                              ],
                                      ),
                                    ),
                                  ),
                                  
                                  // QR Code Icon
                                  Center(
                                    child: Container(
                                      padding: const EdgeInsets.all(24),
                                      decoration: BoxDecoration(
                                        color: _isScanning 
                                            ? const Color(0xFF4CAF50).withOpacity(0.1)
                                            : Colors.grey.withOpacity(0.05),
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.qr_code_scanner_rounded,
                                        size: 100,
                                        color: _isScanning 
                                            ? const Color(0xFF4CAF50)
                                            : Colors.grey[350],
                                      ),
                                    ),
                                  ),
                                  
                                  // Corner Decorations
                                  ..._buildCornerDecorations(),
                                  
                                  // Scanning Line
                                  if (_isScanning)
                                    AnimatedBuilder(
                                      animation: _scanAnimation,
                                      builder: (context, child) {
                                        return Positioned(
                                          top: (300 / 2) + (_scanAnimation.value * 110),
                                          left: 40,
                                          right: 40,
                                          child: Container(
                                            height: 4,
                                            decoration: BoxDecoration(
                                              gradient: const LinearGradient(
                                                colors: [
                                                  Colors.transparent,
                                                  Color(0xFF4CAF50),
                                                  Color(0xFF66BB6A),
                                                  Colors.transparent,
                                                ],
                                              ),
                                              borderRadius: BorderRadius.circular(2),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: const Color(0xFF4CAF50).withOpacity(0.6),
                                                  blurRadius: 12,
                                                  spreadRadius: 2,
                                                ),
                                              ],
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                    
                    const SizedBox(height: 32),
                    
                    // Instructions
                    Text(
                      _isScanning ? 'Đang quét mã...' : 'Đưa mã QR vào khung hình',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _isScanning 
                          ? 'Vui lòng giữ camera ổn định'
                          : 'Đảm bảo mã QR nằm trong khung để quét',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey[600],
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
              
              const Spacer(),
              
              // Action Buttons
              Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  children: [
                    // Start Scan Button
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : () => _toggleScanning(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _isScanning ? Colors.red : const Color(0xFF4CAF50),
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          elevation: _isScanning ? 8 : 4,
                          shadowColor: (_isScanning ? Colors.red : const Color(0xFF4CAF50)).withOpacity(0.5),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (_isLoading)
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              )
                            else
                              Icon(_isScanning ? Icons.stop : Icons.qr_code_scanner),
                            const SizedBox(width: 12),
                            Text(
                              _isLoading 
                                  ? 'Đang xử lý...'
                                  : _isScanning 
                                      ? 'Dừng quét' 
                                      : 'Bắt đầu quét',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Upload Image Button - MỚI
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: OutlinedButton.icon(
                        onPressed: _isLoading ? null : () => _pickAndScanImage(context),
                        icon: const Icon(Icons.image_outlined),
                        label: const Text(
                          'Tải ảnh QR lên',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFF4CAF50),
                          side: const BorderSide(color: Color(0xFF4CAF50), width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Manual Input Button
                    TextButton.icon(
                      onPressed: _isLoading ? null : () => _showManualInputDialog(context),
                      icon: const Icon(Icons.keyboard),
                      label: const Text(
                        'Nhập mã thủ công',
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: const Color(0xFF4CAF50),
                        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildCornerDecorations() {
    const cornerSize = 30.0;
    const cornerWidth = 4.0;
    final color = _isScanning ? const Color(0xFFFF5722) : Colors.grey[400]!;
    
    return [
      // Top Left
      Positioned(
        top: 20,
        left: 20,
        child: Container(
          width: cornerSize,
          height: cornerSize,
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: color, width: cornerWidth),
              left: BorderSide(color: color, width: cornerWidth),
            ),
          ),
        ),
      ),
      // Top Right
      Positioned(
        top: 20,
        right: 20,
        child: Container(
          width: cornerSize,
          height: cornerSize,
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: color, width: cornerWidth),
              right: BorderSide(color: color, width: cornerWidth),
            ),
          ),
        ),
      ),
      // Bottom Left
      Positioned(
        bottom: 20,
        left: 20,
        child: Container(
          width: cornerSize,
          height: cornerSize,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: color, width: cornerWidth),
              left: BorderSide(color: color, width: cornerWidth),
            ),
          ),
        ),
      ),
      // Bottom Right
      Positioned(
        bottom: 20,
        right: 20,
        child: Container(
          width: cornerSize,
          height: cornerSize,
          decoration: BoxDecoration(
            border: Border(
              bottom: BorderSide(color: color, width: cornerWidth),
              right: BorderSide(color: color, width: cornerWidth),
            ),
          ),
        ),
      ),
    ];
  }

  void _toggleScanning(BuildContext context) {
    if (_isScanning) {
      // Dừng quét
      _cameraController?.stop();
      setState(() {
        _isScanning = false;
        _hasScanned = false;
      });
    } else {
      // Bắt đầu quét - Mở camera
      _showCameraScanner(context);
    }
  }
  
  void _showCameraScanner(BuildContext context) {
    _cameraController = MobileScannerController(
      detectionSpeed: DetectionSpeed.normal,
      facing: CameraFacing.back,
    );
    _hasScanned = false;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        height: MediaQuery.of(context).size.height * 0.75,
        decoration: const BoxDecoration(
          color: Colors.black,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Quét mã QR',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Row(
                    children: [
                      // Nút bật/tắt flash
                      IconButton(
                        icon: const Icon(Icons.flash_on, color: Colors.white),
                        onPressed: () => _cameraController?.toggleTorch(),
                      ),
                      // Nút đóng
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white),
                        onPressed: () {
                          _cameraController?.stop();
                          Navigator.pop(ctx);
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            // Camera View
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Stack(
                  children: [
                    MobileScanner(
                      controller: _cameraController,
                      onDetect: (capture) {
                        if (_hasScanned) return; // Tránh quét trùng
                        
                        final List<Barcode> barcodes = capture.barcodes;
                        for (final barcode in barcodes) {
                          if (barcode.rawValue != null) {
                            _hasScanned = true;
                            final code = barcode.rawValue!;
                            
                            // Đóng camera và xác thực
                            Navigator.pop(ctx);
                            _cameraController?.stop();
                            _verifyProduct(context, code);
                            break;
                          }
                        }
                      },
                    ),
                    // Overlay với khung quét
                    Center(
                      child: Container(
                        width: 250,
                        height: 250,
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFF4CAF50), width: 3),
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // Instructions
            Container(
              padding: const EdgeInsets.all(20),
              child: const Text(
                'Đưa mã QR vào khung để quét tự động',
                style: TextStyle(color: Colors.white70, fontSize: 14),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    ).then((_) {
      _cameraController?.dispose();
      _cameraController = null;
    });
  }

  void _showManualInputDialog(BuildContext parentContext) {
    final TextEditingController codeController = TextEditingController();
    
    showDialog(
      context: parentContext,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFFF5722).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.qr_code, color: Color(0xFFFF5722)),
            ),
            const SizedBox(width: 12),
            const Text(
              'Nhập mã sản phẩm',
              style: TextStyle(fontSize: 18),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Nhập Serial Number hoặc mã QR của sản phẩm',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: codeController,
              autofocus: true,
              decoration: InputDecoration(
                hintText: 'VD: SN-12345678',
                prefixIcon: const Icon(Icons.tag, color: Color(0xFF00BCD4)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFFFF5722), width: 2),
                  ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Hủy',
              style: TextStyle(color: Colors.grey[600]),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              final code = codeController.text.trim();
              if (code.isNotEmpty) {
                Navigator.pop(dialogContext);
                _verifyProduct(parentContext, code);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFFF5722),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            child: const Text('Xác thực'),
          ),
        ],
      ),
    );
  }

  /// Chọn ảnh từ thư viện và quét mã QR
  Future<void> _pickAndScanImage(BuildContext context) async {
    // Hiển thị dialog chọn phương thức
    final choice = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.all(20),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Text(
              'Chọn ảnh QR Code',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 20),
            
            // Tùy chọn 1: Nhập URL ảnh (dành cho emulator)
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF9C27B0).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.link, color: Color(0xFF9C27B0)),
              ),
              title: const Text('Nhập URL ảnh QR'),
              subtitle: const Text('Dán link ảnh từ internet'),
              onTap: () => Navigator.pop(ctx, 'url'),
            ),
            const Divider(),
            
            // Tùy chọn 2: Chọn từ thư viện
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF4CAF50).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.photo_library, color: Color(0xFF4CAF50)),
              ),
              title: const Text('Chọn từ thư viện'),
              subtitle: const Text('Chọn ảnh có sẵn trong điện thoại'),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            const Divider(),
            
            // Tùy chọn 3: Chụp ảnh mới
            ListTile(
              leading: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: const Color(0xFF2196F3).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.camera_alt, color: Color(0xFF2196F3)),
              ),
              title: const Text('Chụp ảnh mới'),
              subtitle: const Text('Sử dụng camera để chụp mã QR'),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );

    if (choice == null) return;

    if (choice == 'url') {
      // Nhập URL ảnh
      _showUrlInputDialog(context);
    } else {
      // Chọn ảnh từ thư viện hoặc camera
      await _scanImageFromDevice(context, choice == 'camera' ? ImageSource.camera : ImageSource.gallery);
    }
  }

  /// Dialog nhập URL ảnh QR
  void _showUrlInputDialog(BuildContext parentContext) {
    final TextEditingController urlController = TextEditingController();
    
    showDialog(
      context: parentContext,
      builder: (dialogContext) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFF9C27B0).withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.link, color: Color(0xFF9C27B0)),
            ),
            const SizedBox(width: 12),
            const Flexible(
              child: Text(
                'Nhập URL ảnh QR',
                style: TextStyle(fontSize: 18),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Dán link ảnh QR Code từ internet',
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey[600],
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: urlController,
              autofocus: true,
              keyboardType: TextInputType.url,
              decoration: InputDecoration(
                hintText: 'https://example.com/qr.png',
                prefixIcon: const Icon(Icons.image, color: Color(0xFF9C27B0)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: const BorderSide(color: Color(0xFF9C27B0), width: 2),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blue[50],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                children: [
                  Icon(Icons.info_outline, color: Colors.blue[700], size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Tip: Dùng QR API\nhttps://api.qrserver.com/v1/create-qr-code/?data=MÃ_SẢN_PHẨM',
                      style: TextStyle(fontSize: 11, color: Colors.blue[700]),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text('Hủy', style: TextStyle(color: Colors.grey[600])),
          ),
          ElevatedButton(
            onPressed: () {
              final url = urlController.text.trim();
              if (url.isNotEmpty) {
                Navigator.pop(dialogContext);
                _scanImageFromUrl(parentContext, url);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF9C27B0),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Quét ảnh'),
          ),
        ],
      ),
    );
  }

  /// Quét mã QR từ URL ảnh
  Future<void> _scanImageFromUrl(BuildContext context, String imageUrl) async {
    setState(() => _isLoading = true);

    try {
      // Tải ảnh từ URL
      final response = await http.get(Uri.parse(imageUrl));
      if (response.statusCode != 200) {
        throw 'Không thể tải ảnh từ URL';
      }

      // Lưu ảnh tạm thời
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/temp_qr_${DateTime.now().millisecondsSinceEpoch}.png');
      await tempFile.writeAsBytes(response.bodyBytes);

      // Quét mã QR từ ảnh
      final inputImage = mlkit.InputImage.fromFilePath(tempFile.path);
      final barcodeScanner = mlkit.BarcodeScanner(formats: [mlkit.BarcodeFormat.qrCode]);

      try {
        final barcodes = await barcodeScanner.processImage(inputImage);

        // Xóa file tạm
        await tempFile.delete();

        if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
          final code = barcodes.first.rawValue!;
          barcodeScanner.close();
          _verifyProduct(context, code);
        } else {
          setState(() => _isLoading = false);
          barcodeScanner.close();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.warning_amber, color: Colors.white),
                    SizedBox(width: 12),
                    Expanded(child: Text('Không tìm thấy mã QR trong ảnh')),
                  ],
                ),
                backgroundColor: Colors.orange[700],
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );
          }
        }
      } catch (e) {
        barcodeScanner.close();
        try { 
          await tempFile.delete(); 
        } catch (_) {
          // Ignore delete errors
        }
        rethrow;
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  /// Quét ảnh từ thiết bị (gallery hoặc camera)
  Future<void> _scanImageFromDevice(BuildContext context, ImageSource source) async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(source: source);
      if (image == null) return;

      setState(() => _isLoading = true);

      final inputImage = mlkit.InputImage.fromFilePath(image.path);
      final barcodeScanner = mlkit.BarcodeScanner(formats: [mlkit.BarcodeFormat.qrCode]);

      try {
        final barcodes = await barcodeScanner.processImage(inputImage);

        if (barcodes.isNotEmpty && barcodes.first.rawValue != null) {
          final code = barcodes.first.rawValue!;
          barcodeScanner.close();
          _verifyProduct(context, code);
        } else {
          setState(() => _isLoading = false);
          barcodeScanner.close();
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: const Row(
                  children: [
                    Icon(Icons.warning_amber, color: Colors.white),
                    SizedBox(width: 12),
                    Expanded(child: Text('Không tìm thấy mã QR trong ảnh')),
                  ],
                ),
                backgroundColor: Colors.orange[700],
                behavior: SnackBarBehavior.floating,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
              ),
            );
          }
        }
      } catch (e) {
        barcodeScanner.close();
        rethrow;
      }
    } catch (e) {
      setState(() => _isLoading = false);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _verifyProduct(BuildContext context, String code) async {
    setState(() => _isLoading = true);

    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final user = authProvider.userModel;
      
      final userId = user?.uid ?? 'guest_unknown';
      final userName = user?.displayName ?? 'Khách vãng lai';

      final result = await _verificationService.verifyProduct(
        serialNumber: code,
        userId: userId,
        userName: userName,
        verificationMethod: 'manual',
      );

      if (mounted) {
        setState(() => _isLoading = false);
        
        // Lấy product từ kết quả
        final product = result['product'];
        Map<String, dynamic>? productInfo;
        
        if (product != null) {
          productInfo = {
            'name': product.name,
            'imageUrl': product.imageUrl,
            'serialNumber': product.serialNumber,
            'brandName': product.brandName,
            'manufacturingDate': product.manufacturingDate.toString(),
            'expiryDate': product.expiryDate.toString(),
          };
        }
        
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => VerificationResultPage(
              isAuthentic: result['isAuthentic'] ?? false,
              batchId: code,
              history: result['blockchainHistory'] ?? [],
              productInfo: productInfo,
              // Thông tin chống sao chép
              warningType: result['warningType'] as String?,
              warningMessage: result['warningMessage'] as String?,
              hasSuspiciousActivity: result['hasSuspiciousActivity'] ?? false,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Lỗi xác thực: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }
}
