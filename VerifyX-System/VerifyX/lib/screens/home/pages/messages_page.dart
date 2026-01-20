import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import '../../../providers/auth_provider.dart';
import '../../../providers/chat_provider.dart';
import '../../../utils/formatters.dart';
import '../../../models/chat_message_model.dart';

class MessagesPage extends StatefulWidget {
  final VoidCallback? onBackToHome;
  
  const MessagesPage({super.key, this.onBackToHome});

  @override
  State<MessagesPage> createState() => _MessagesPageState();
}

class _MessagesPageState extends State<MessagesPage> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  
  String? _lastListenedUid;

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    context.read<ChatProvider>().stopListeningMessages();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
  
  void _ensureListening(String uid) {
    if (_lastListenedUid != uid) {
      print('🔵 MessagesPage: Starting to listen for UID: $uid');
      _lastListenedUid = uid;
      context.read<ChatProvider>().listenToMessages(uid);
    }
  }

  Future<void> _handleSend(ChatProvider chatProvider, AuthProvider authProvider) async {
    final user = authProvider.userModel;
    final text = _messageController.text;
    if (user == null || text.trim().isEmpty) return;
    await chatProvider.sendConsumerMessage(consumer: user, message: text);
    _messageController.clear();
    // Tự động cuộn xuống cuối khi gửi
    if (_scrollController.hasClients) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 50,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  Future<void> _pickAndSendImage(AuthProvider authProvider) async {
    final user = authProvider.userModel;
    if (user == null) return;

    try {
      final ImagePicker picker = ImagePicker();
      final XFile? image = await picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
      );

      if (image == null) return;

      // Show loading
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (context) => const Center(
          child: CircularProgressIndicator(color: Color(0xFF4CAF50)),
        ),
      );

      // Upload to Cloudinary
      final dio = Dio();
      final bytes = await image.readAsBytes();
      final formData = FormData.fromMap({
        'file': MultipartFile.fromBytes(bytes, filename: 'chat_image.jpg'),
        'upload_preset': 'verifyx_preset',
      });

      final response = await dio.post(
        'https://api.cloudinary.com/v1_1/dopm7cxdp/image/upload',
        data: formData,
      );

      if (response.statusCode == 200) {
        final imageUrl = response.data['secure_url'] as String;

        // Close loading
        if (!mounted) return;
        Navigator.pop(context);

        // Send message with image URL
        await context.read<ChatProvider>().sendConsumerMessage(
          consumer: user,
          message: '[Hình ảnh]',
          imageUrl: imageUrl,
        );

        // Scroll to bottom
        if (_scrollController.hasClients) {
          _scrollController.animateTo(
            _scrollController.position.maxScrollExtent + 50,
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeOut,
          );
        }
      }
    } catch (e) {
      // Close loading if open
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
      
      // Show error
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Lỗi khi gửi ảnh: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (kIsWeb) return _buildWebLayout(context);
    return _buildMobileLayout(context);
  }

  // --- MOBILE LAYOUT ---
  Widget _buildMobileLayout(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final user = authProvider.userModel;
    
    // Ensure listening when user is available
    if (user != null) {
      _ensureListening(user.uid);
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF2F4F8), // Màu nền xám xanh nhạt hiện đại
      appBar: AppBar(
        title: const Column(
          children: [
            Text("Hỗ trợ VerifyX", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black, fontSize: 18)),
            Text("Thường phản hồi trong 5 phút", style: TextStyle(fontWeight: FontWeight.normal, color: Colors.green, fontSize: 12)),
          ],
        ),
        backgroundColor: Colors.white,
        elevation: 1,
        shadowColor: Colors.black.withOpacity(0.1),
        centerTitle: true,
        leading: widget.onBackToHome != null
            ? IconButton(
                icon: const Icon(Icons.arrow_back_rounded, color: Colors.black87),
                onPressed: widget.onBackToHome,
              )
            : const SizedBox(),
      ),
      body: user == null
          ? const Center(child: Text("Vui lòng đăng nhập để chat"))
          : Column(
              children: [
                Expanded(
                  child: Consumer<ChatProvider>(
                    builder: (context, chatProvider, _) {
                      final messages = chatProvider.messages;
                      final isLoading = chatProvider.isLoadingMessages;
                      
                      if (isLoading) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xFF4CAF50),
                          ),
                        );
                      }
                      
                      if (messages.isEmpty) {
                        return Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.chat_bubble_outline_rounded,
                                size: 80,
                                color: Colors.grey[300],
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Chưa có tin nhắn',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w600,
                                  color: Colors.grey[600],
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Gửi tin nhắn đầu tiên để bắt đầu trò chuyện',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey[500],
                                ),
                              ),
                            ],
                          ),
                        );
                      }
                      
                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final msg = messages[index];
                          return _MessageBubble(message: msg, isMine: msg.senderId == user.uid);
                        },
                      );
                    },
                  ),
                ),
                _buildInputArea(context, authProvider),
              ],
            ),
    );
  }

  Widget _buildInputArea(BuildContext context, AuthProvider authProvider) {
    final screenWidth = MediaQuery.of(context).size.width;
    return Container(
      padding: EdgeInsets.fromLTRB(
        screenWidth < 360 ? 12 : 16,
        12,
        screenWidth < 360 ? 12 : 16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFEEEEEE))),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Nút chọn ảnh
            Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () => _pickAndSendImage(authProvider),
                customBorder: const CircleBorder(),
                child: Padding(
                  padding: EdgeInsets.all(screenWidth < 360 ? 6 : 8),
                  child: Icon(
                    Icons.image_rounded,
                    color: Colors.grey[600],
                    size: screenWidth < 360 ? 24 : 28,
                  ),
                ),
              ),
            ),
            SizedBox(width: screenWidth < 360 ? 4 : 8),
            
            Expanded(
              child: TextField(
                controller: _messageController,
                onSubmitted: (_) => _handleSend(context.read<ChatProvider>(), authProvider),
                maxLines: null,
                textInputAction: TextInputAction.send,
                style: TextStyle(fontSize: screenWidth < 360 ? 14 : 15),
                decoration: InputDecoration(
                  hintText: "Nhập tin nhắn...",
                  hintStyle: TextStyle(
                    color: Colors.grey[400],
                    fontSize: screenWidth < 360 ? 13 : 15,
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF5F5F5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: screenWidth < 360 ? 14 : 20,
                    vertical: screenWidth < 360 ? 10 : 12,
                  ),
                  isDense: true,
                ),
              ),
            ),
            SizedBox(width: screenWidth < 360 ? 6 : 8),
            
            // Nút gửi màu xanh lá để đồng bộ với theme
            Material(
              color: const Color(0xFF4CAF50), 
              shape: const CircleBorder(),
              child: InkWell(
                onTap: () => _handleSend(context.read<ChatProvider>(), authProvider),
                customBorder: const CircleBorder(),
                child: const Padding(
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.send_rounded, color: Colors.white, size: 22),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildWebLayout(BuildContext context) {
     return const Scaffold(body: Center(child: Text("Web Layout"))); 
  }
}

// --- TINH CHỈNH BONG BÓNG CHAT ---
class _MessageBubble extends StatelessWidget {
  const _MessageBubble({required this.message, required this.isMine});
  final ChatMessage message;
  final bool isMine;

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    // Màu sắc chuyên nghiệp hơn
    // - Tin nhắn của tôi: Blue 700 (Đậm đà, tin cậy)
    // - Tin nhắn người khác: Trắng (Sạch sẽ)
    final bubbleColor = isMine ? Colors.blue[700] : Colors.white;
    final textColor = isMine ? Colors.white : Colors.black87;
    
    // Check message type
    final isImage = message.messageType == 'image' && message.imageUrl != null;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: EdgeInsets.only(bottom: screenWidth < 360 ? 10 : 12),
        padding: EdgeInsets.symmetric(
          horizontal: screenWidth < 360 ? 12 : 16,
          vertical: screenWidth < 360 ? 10 : 12,
        ),
        constraints: BoxConstraints(
          maxWidth: screenWidth * (screenWidth < 360 ? 0.80 : 0.75),
        ),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: Radius.circular(isMine ? 20 : 4),
            bottomRight: Radius.circular(isMine ? 4 : 20),
          ),
          // Thêm bóng nhẹ cho tin nhắn người khác để nổi trên nền xám
          boxShadow: !isMine 
            ? [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 5, offset: const Offset(0, 2))]
            : null,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Show image if exists
            if (isImage) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  message.imageUrl!,
                  width: 200,
                  fit: BoxFit.cover,
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      width: 200,
                      height: 200,
                      color: Colors.grey[200],
                      child: Center(
                        child: CircularProgressIndicator(
                          value: loadingProgress.expectedTotalBytes != null
                              ? loadingProgress.cumulativeBytesLoaded / loadingProgress.expectedTotalBytes!
                              : null,
                          color: const Color(0xFF4CAF50),
                        ),
                      ),
                    );
                  },
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      width: 200,
                      height: 200,
                      color: Colors.grey[200],
                      child: const Icon(Icons.broken_image, size: 50),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
            
            Text(
              message.text,
              style: TextStyle(
                color: textColor,
                fontSize: 15,
                height: 1.4,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              Formatters.time(message.timestamp),
              style: TextStyle(
                // Chữ thời gian mờ đi một chút
                color: isMine ? Colors.white.withOpacity(0.7) : Colors.grey[400],
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
    );
  }
}