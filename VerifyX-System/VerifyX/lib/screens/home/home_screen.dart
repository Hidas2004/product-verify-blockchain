import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

// Import các trang con
import './pages/home_page.dart';
import './pages/search_page.dart';
import './pages/scan_page.dart';
import './pages/messages_page.dart';
import './pages/menu_page.dart';

// Import Web Layout
import 'web_home_layout.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _pages = [
      const HomePage(),        // 0: Home
      SearchPage(key: const PageStorageKey('search'), onBackToHome: () => _onTabTapped(0)),      // 1: Search
      ScanPage(key: const PageStorageKey('scan'), onBackToHome: () => _onTabTapped(0)),        // 2: Scan
      MessagesPage(key: const PageStorageKey('messages'), onBackToHome: () => _onTabTapped(0)),    // 3: Chat
      const MenuPage(),        // 4: Profile
    ];
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // 1. WEB LAYOUT
    if (kIsWeb) {
      return WebHomeLayout(pages: _pages);
    }

    // 2. MOBILE LAYOUT
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: IndexedStack(
        index: _currentIndex,
        children: _pages,
      ),
      extendBody: true,

      // --- Bottom Navigation Bar với thiết kế hiện đại ---
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        height: 70,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4CAF50).withOpacity(0.2),
              blurRadius: 30,
              offset: const Offset(0, -8),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(28),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _buildNavItem(Icons.home_rounded, 0),
              _buildNavItem(Icons.search_rounded, 1),
              _buildScanButton(),
              _buildNavItem(Icons.chat_bubble_outline_rounded, 3),
              _buildNavItem(Icons.person_outline_rounded, 4),
            ],
          ),
        ),
      ),
    );
  }

  // Nút Scan đặc biệt ở giữa
  Widget _buildScanButton() {
    final isSelected = _currentIndex == 2;
    
    return GestureDetector(
      onTap: () => _onTabTapped(2),
      child: Container(
        width: 64,
        height: 64,
        margin: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isSelected 
                ? [
                    const Color(0xFF4CAF50),
                    const Color(0xFF66BB6A),
                  ]
                : [
                    const Color(0xFF66BB6A),
                    const Color(0xFF81C784),
                  ],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF4CAF50).withOpacity(0.5),
              blurRadius: 20,
              spreadRadius: 2,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: const Icon(
          Icons.qr_code_scanner_rounded,
          color: Colors.white,
          size: 32,
        ),
      ),
    );
  }

  Widget _buildNavItem(IconData icon, int index) {
    final isSelected = _currentIndex == index;
    
    return Expanded(
      child: GestureDetector(
        onTap: () => _onTabTapped(index),
        behavior: HitTestBehavior.opaque,
        child: SizedBox(
          height: 70,
          child: Center(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              curve: Curves.easeInOut,
              padding: const EdgeInsets.all(12),
              decoration: isSelected
                  ? BoxDecoration(
                      color: const Color(0xFF4CAF50).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(16),
                    )
                  : null,
              child: Icon(
                icon,
                size: 26,
                color: isSelected 
                    ? const Color(0xFF4CAF50)
                    : Colors.grey[400],
              ),
            ),
          ),
        ),
      ),
    );
  }
}