import 'package:curved_navigation_bar/curved_navigation_bar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb; // For platform check
import 'package:flutter_green/pages/points.dart';
import 'package:flutter_green/pages/profile.dart';
import 'home.dart';
import 'Orders/orders.dart';

class Bottomnav extends StatefulWidget {
  const Bottomnav({super.key});

  @override
  State<Bottomnav> createState() => _BottomnavState();
}

class _BottomnavState extends State<Bottomnav> {
  late List<Widget> pages;

  late Home HomePage;
  late Points points;
  late ProfilePage profilePage;
  late MyOrdersPage ordersPage;

  int currentTabIndex = 0;

  @override
  void initState() {
    super.initState();
    HomePage = Home();
    points = Points();
    profilePage = ProfilePage();
    ordersPage = MyOrdersPage();
    pages = [HomePage, points, profilePage, ordersPage];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // Using `extendBody` helps to prevent the navigation bar from overlapping content
      extendBody: true,
      backgroundColor: Colors.red,
      // Platform-based bottom navigation bar
      bottomNavigationBar: kIsWeb
      // Web: Use a standard BottomNavigationBar
          ? BottomNavigationBar(
        currentIndex: currentTabIndex,
        onTap: (index) {
          setState(() {
            currentTabIndex = index;
          });
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.star), label: 'Points'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          BottomNavigationBarItem(icon: Icon(Icons.shopping_bag), label: 'Orders'),
        ],
      )
      // Mobile: Use the CurvedNavigationBar
          : CurvedNavigationBar(
        height: 70,
        backgroundColor: Colors.transparent,
        // Transparent background
        color: Colors.black,
        animationDuration: const Duration(milliseconds: 300),
        index: currentTabIndex,
        onTap: (index) {
          setState(() {
            currentTabIndex = index;
          });
        },
        items: const [
          Icon(Icons.home, color: Colors.yellowAccent, size: 30),
          Icon(Icons.star, color: Colors.orangeAccent, size: 30),
          Icon(Icons.person, color: Colors.greenAccent, size: 30),
          Icon(Icons.shopping_bag, color: Colors.blueAccent, size: 30),
        ],
      ),
      body: pages[currentTabIndex], // Displays the selected page
    );
  }
}
