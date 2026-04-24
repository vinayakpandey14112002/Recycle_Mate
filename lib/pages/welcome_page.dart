import 'package:flutter/material.dart';
import '../Admin/admin_login.dart';
import 'about_page.dart';
import 'login.dart';

class WelcomePage extends StatefulWidget {
  const WelcomePage({super.key});

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  final List<String> _images = [
    'images/planet.jpg',
    'images/planet3.jpg',
    'images/planet2.jpg',
    'images/planet4.jpg',
    'images/planet5.jpg',
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(seconds: 3), slideImages);
  }

  void slideImages() {
    if (_pageController.hasClients) {
      int nextPage = (_currentPage + 1) % _images.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 600),
        curve: Curves.easeInOut,
      );
      setState(() {
        _currentPage = nextPage;
      });
      Future.delayed(const Duration(seconds: 2), slideImages);
    }
  }

  @override
  Widget build(BuildContext context) {
    final double screenWidth = MediaQuery.of(context).size.width;
    final bool isMobile = screenWidth < 800;

    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(child: isMobile ? _buildMobileLayout() : _buildWideLayout(screenWidth)),
    );
  }

  Widget _buildWideLayout(double screenWidth) {
    return Row(
      children: [
        // Left side (text & buttons)
        Expanded(
          flex: 1,
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Welcome to RecycleMate🌿',
                  style: TextStyle(
                    fontSize: 36,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B5E20),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Recycle smart. \nEarn rewards.\nMake a difference.\n'
                  'Join us in building a cleaner planet!',
                  style: TextStyle(fontSize: 18, color: Color(0xFF2E7D32)),
                ),
                const SizedBox(height: 40),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF388E3C),
                    padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  onPressed: () {
                    Navigator.push(context, MaterialPageRoute(builder: (context) => const Login()));
                  },
                  child: const Text(
                    'Get Started',
                    style: TextStyle(fontSize: 16, color: Colors.white),
                  ),
                ),
                const SizedBox(height: 16),
                TextButton(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const AboutPage()),
                    );
                  },
                  child: const Text(
                    'Learn more about RecycleMate',
                    style: TextStyle(
                      color: Color(0xFF00695C),
                      fontWeight: FontWeight.w600,
                      fontSize: 15,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Right side (image slider)
        Expanded(
          flex: 1,
          child: Padding(
            padding: const EdgeInsets.all(32.0),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: AspectRatio(
                aspectRatio: 5 / 5,
                child: PageView.builder(
                  controller: _pageController,
                  itemCount: _images.length,
                  itemBuilder: (context, index) {
                    return Image.asset(_images[index], fit: BoxFit.cover);
                  },
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobileLayout() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        children: [
          SizedBox(
            height: 250,
            child: PageView.builder(
              controller: _pageController,
              itemCount: _images.length,
              itemBuilder: (context, index) {
                return ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.asset(_images[index], fit: BoxFit.cover, width: double.infinity),
                );
              },
            ),
          ),
          const SizedBox(height: 45),
          const Text(
            'Welcome to RecycleMate🌿',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 45),
          const Text(
            'Recycle smart.\n'
            'Earn rewards.\n'
            'Make a difference.\n'
            'Join us in building a cleaner planet!',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF2E7D32)),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 40),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF388E3C),
              padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
            ),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const Login()));
            },
            child: const Text('Get Started', style: TextStyle(fontSize: 18, color: Colors.white)),
          ),
          const SizedBox(height: 46),
          TextButton(
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const AboutPage()));
            },
            style: TextButton.styleFrom(foregroundColor: const Color(0xFF00695C)),
            child: const Text(
              'Learn more about RecycleMate',
              style: TextStyle(fontSize: 20, color: Color(0xFF00695C), fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }
}
