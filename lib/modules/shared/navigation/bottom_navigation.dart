import 'package:flutter/material.dart';
import 'package:marrowmind/modules/shared/navigation/data/route_flag.dart';
import 'package:marrowmind/modules/shared/navigation/nav_routes.dart';

class BottomNavigation extends StatefulWidget {
  const BottomNavigation({super.key});

  @override
  State<BottomNavigation> createState() => _BottomNavigationState();
}

class _BottomNavigationState extends State<BottomNavigation> {
  int selectedPageIndex = 0;

  List<RouteConfigItem> get bottomRoutes => routes.configItems
      .where((route) => route.displayFlag == RouteFlag.BOTTOM)
      .toList();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: bottomRoutes[selectedPageIndex].builder(context),
      bottomNavigationBar: NavigationBar(
        selectedIndex: selectedPageIndex,
        onDestinationSelected: (int index) {
          setState(() {
            selectedPageIndex = index;
          });
        },
        destinations: List<NavigationDestination>.generate(bottomRoutes.length,
                (int index) {
              return NavigationDestination(
                selectedIcon: bottomRoutes[index].iconSelected,
                icon: bottomRoutes[index].icon,
                label: bottomRoutes[index].label,
              );
            }),
      ),
    );
  }
}
