import 'package:flutter/material.dart';
import 'app_config.dart';
import 'app_theme.dart';
import 'menu_screen.dart';
import 'orders_screen.dart';
import 'profile_screen.dart';

class StudentHome extends StatelessWidget {
  const StudentHome({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: NavState.studentTab,
      builder: (context, index, _) {
        return Scaffold(
          body: IndexedStack(
            index: index,
            children: const [MenuScreen(), OrdersScreen(), ProfileScreen()],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            backgroundColor: Colors.white,
            indicatorColor: AppTheme.primary.withAlpha(45),
            onDestinationSelected: (i) => NavState.studentTab.value = i,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.restaurant_menu_outlined),
                selectedIcon: Icon(Icons.restaurant_menu, color: AppTheme.primaryDark),
                label: 'Menu',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_outlined),
                selectedIcon: Icon(Icons.receipt_long, color: AppTheme.primaryDark),
                label: 'Orders',
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person, color: AppTheme.primaryDark),
                label: 'Profile',
              ),
            ],
          ),
        );
      },
    );
  }
}