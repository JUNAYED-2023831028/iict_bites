import 'package:flutter/material.dart';
import 'app_config.dart';
import 'app_theme.dart';
import 'auth_service.dart';
import 'admin_orders_screen.dart';
import 'admin_deliver_screen.dart';
import 'admin_menu_screen.dart';

class AdminHome extends StatelessWidget {
  const AdminHome({super.key});

  static const List<String> _titles = ['Orders', 'Deliver Order', 'Manage Menu'];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: NavState.adminTab,
      builder: (context, index, _) {
        return Scaffold(
          backgroundColor: AppTheme.bg,
          appBar: AppTheme.appBar(
            '${AppConfig.appName} Admin • ${_titles[index]}',
            actions: [
              IconButton(
                tooltip: 'Logout',
                icon: const Icon(Icons.logout),
                onPressed: () => AuthService().logout(),
              ),
            ],
          ),
          body: IndexedStack(
            index: index,
            children: [
              const AdminOrdersScreen(),
              index == 1 ? const AdminDeliverScreen() : const SizedBox.shrink(),
              const AdminMenuScreen(),
            ],
          ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: index,
            backgroundColor: Colors.white,
            indicatorColor: AppTheme.primary.withAlpha(45),
            onDestinationSelected: (i) => NavState.adminTab.value = i,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.list_alt_outlined),
                selectedIcon: Icon(Icons.list_alt, color: AppTheme.primaryDark),
                label: 'Orders',
              ),
              NavigationDestination(
                icon: Icon(Icons.qr_code_scanner_outlined),
                selectedIcon: Icon(Icons.qr_code_scanner, color: AppTheme.primaryDark),
                label: 'Deliver',
              ),
              NavigationDestination(
                icon: Icon(Icons.restaurant_menu_outlined),
                selectedIcon: Icon(Icons.restaurant_menu, color: AppTheme.primaryDark),
                label: 'Menu',
              ),
            ],
          ),
        );
      },
    );
  }
}