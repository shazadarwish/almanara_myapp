import 'package:flutter/material.dart';
import 'state/app_state.dart';
import 'theme/app_colors.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation_screen.dart';

void main() {
  runApp(const AlManaraApp());
}

class AlManaraApp extends StatelessWidget {
  const AlManaraApp({super.key});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'المنارة',
          theme: ThemeData(
            scaffoldBackgroundColor: AppColors.beigeBg,
            primaryColor: AppColors.primaryOrange,
            colorScheme: ColorScheme.fromSeed(
              seedColor: AppColors.primaryOrange,
              primary: AppColors.primaryOrange,
              surface: AppColors.cardColor,
            ),
            appBarTheme: const AppBarTheme(
              backgroundColor: AppColors.beigeBg,
              elevation: 0,
              iconTheme: IconThemeData(color: AppColors.textDark),
              titleTextStyle: TextStyle(
                color: AppColors.textDark,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          builder: (context, child) {
            return Directionality(
              textDirection: appState.isArabic ? TextDirection.rtl : TextDirection.ltr,
              child: child!,
            );
          },
          home: appState.isLoggedIn
              ? const MainNavigationScreen()
              : const LoginScreen(),
        );
      },
    );
  }
}