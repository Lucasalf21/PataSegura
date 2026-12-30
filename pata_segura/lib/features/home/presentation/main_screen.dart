import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pata_segura/features/pets/presentation/controller/pet_notifier.dart';
import 'package:pata_segura/features/pets/presentation/my_pets_screen.dart';
import 'package:pata_segura/features/care/presentation/care_screen.dart';
import 'package:pata_segura/features/profile/presentation/profile_screen.dart';
import 'package:pata_segura/features/claims/presentation/claims_screen.dart';
import 'package:pata_segura/features/ux-agent/presentation/ux_agent_screen.dart';

class MainScreen extends ConsumerWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final navIndex = ref.watch(bottomNavIndexProvider);
    final navNotifier = ref.read(bottomNavIndexProvider.notifier);

    final screens = [
      const MyPetsScreen(),
      const CareScreen(),
      const ClaimsScreen(),
      const UXAgentScreen(),
      const ProfileScreen(),
    ];

    return Scaffold(
      body: IndexedStack(index: navIndex, children: screens),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: navIndex,
        onTap: (index) => navNotifier.setIndex(index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF2E7D32),
        unselectedItemColor: Colors.grey,
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.dashboard_outlined),
            activeIcon: Icon(Icons.dashboard),
            label: 'Menu',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.support_agent),
            activeIcon: Icon(Icons.support_agent),
            label: 'Care',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.verified_user_outlined),
            activeIcon: Icon(Icons.verified_user),
            label: 'Claims',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.policy_outlined),
            activeIcon: Icon(Icons.policy),
            label: 'Policy',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.pets_outlined),
            activeIcon: Icon(Icons.pets),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}
