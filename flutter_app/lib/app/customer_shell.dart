import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'theme/app_colors.dart';
import 'theme/app_theme.dart';

class CustomerShell extends StatelessWidget {
  const CustomerShell({super.key, required this.shell});

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    void open(int index) => shell.goBranch(index,
        initialLocation: index == shell.currentIndex);
    Widget tab(int index, IconData icon, IconData active, String label) =>
        Expanded(
          child: NavTab(
            icon: icon,
            activeIcon: active,
            label: label,
            selected: shell.currentIndex == index,
            onTap: () => open(index),
          ),
        );

    return Scaffold(
      body: shell,
      bottomNavigationBar: NavBar(
        children: [
          tab(0, Icons.home_outlined, Icons.home_rounded, 'Home'),
          tab(1, Icons.location_on_outlined, Icons.location_on_rounded,
              'Track'),
          Expanded(
            child: Semantics(
              button: true,
              label: 'Schedule a pickup',
              child: InkWell(
                onTap: () => context.push('/pickup'),
                child: ExcludeSemantics(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 50,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.red,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(Icons.local_shipping_rounded,
                            size: 20, color: Colors.white),
                      ),
                      const SizedBox(height: 3),
                      Text('Pickup',
                          maxLines: 1,
                          style: AppText.body(11.5,
                              color: AppColors.red, weight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
            ),
          ),
          tab(2, Icons.storefront_outlined, Icons.storefront_rounded,
              'Services'),
          tab(3, Icons.person_outline_rounded, Icons.person_rounded,
              'Account'),
        ],
      ),
    );
  }
}

class NavBar extends StatelessWidget {
  const NavBar({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
        color: AppColors.surface,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: SafeArea(
            top: false,
            child: MediaQuery.withClampedTextScaling(
              maxScaleFactor: 1.2,
              child: Center(
                heightFactor: 1,
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: 620, minHeight: 68),
                  child: SizedBox(height: 68, child: Row(children: children)),
                ),
              ),
            ),
          ),
        ),
      );
}

class NavTab extends StatelessWidget {
  const NavTab({
    super.key,
    required this.icon,
    required this.activeIcon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final IconData activeIcon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.navy : AppColors.textFaint;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: InkWell(
        onTap: onTap,
        child: ExcludeSemantics(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 34,
                child: Icon(selected ? activeIcon : icon,
                    size: 25, color: color),
              ),
              const SizedBox(height: 3),
              Text(label,
                  maxLines: 1,
                  style: AppText.body(11.5,
                      color: color,
                      weight: selected ? FontWeight.w700 : FontWeight.w500)),
            ],
          ),
        ),
      ),
    );
  }
}
