import 'package:flutter/material.dart';
import '../state/app_state.dart';
import '../theme/app_colors.dart';
import 'favorites_screen.dart';
import 'home_screen.dart';
import 'orders_and_reports_screen.dart';
import 'profile_screen.dart';

class MainNavigationScreen extends StatefulWidget {
const MainNavigationScreen({super.key});

@override
State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
int _currentIndex = 0;

@override
Widget build(BuildContext context) {
final screens = [
const HomeScreen(),
const OrdersAndReportsScreen(),
const FavoritesScreen(),
const ProfileScreen(),
];

return Scaffold(
  body: screens[_currentIndex],
  bottomNavigationBar: BottomNavigationBar(
    currentIndex: _currentIndex,
    onTap: (index) => setState(() => _currentIndex = index),
    type: BottomNavigationBarType.fixed,
    backgroundColor: Colors.white,
    selectedItemColor: AppColors.primaryOrange,
    unselectedItemColor: AppColors.textGrey,
    items: [
      BottomNavigationBarItem(
        icon: const Icon(Icons.home_rounded),
        label: appState.tr('الرئيسية', 'Home'),
      ),
      BottomNavigationBarItem(
        icon: const Icon(Icons.receipt_long_rounded),
        label: appState.tr('الطلبات', 'Orders'),
      ),
      BottomNavigationBarItem(
        icon: const Icon(Icons.favorite_rounded),
        label: appState.tr('المفضلة', 'Favorites'),
      ),
      BottomNavigationBarItem(
        icon: const Icon(Icons.person_rounded),
        label: appState.tr('حسابي', 'Profile'),
      ),
    ],
  ),
);
}
}