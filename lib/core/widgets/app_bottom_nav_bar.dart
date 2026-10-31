import 'package:flutter/material.dart';

import '../constants/app_colors.dart';
import '../navigation/app_navigation.dart';

class AppBottomNavBar extends StatelessWidget {
  final MainTab currentTab;

  const AppBottomNavBar({super.key, required this.currentTab});

  // Urutan harus sama dengan enum MainTab: home, search, session, social, profile
  static const _items = [
    (Icons.menu_book_rounded, 'Beranda'),
    (Icons.search_rounded, 'Cari'),
    (Icons.timer_outlined, 'Sesi'),
    (Icons.people_outline_rounded, 'Teman'),
    (Icons.person_outline_rounded, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border, width: 0.5)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(_items.length, (i) {
              final selected = i == currentTab.index;
              final (icon, label) = _items[i];
              final color = selected ? Colors.white : AppColors.textMuted;

              return GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () =>
                    handleTabTransition(context, currentTab, MainTab.values[i]),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : Colors.transparent,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(icon, size: 22, color: color),
                      const SizedBox(height: 2),
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.w500,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}
