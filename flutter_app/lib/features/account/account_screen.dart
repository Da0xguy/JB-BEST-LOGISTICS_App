import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../services/logistics_api.dart';
import '../../widgets/ui.dart';

class AccountScreen extends ConsumerWidget {
  const AccountScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(authProvider).user;
    return Scaffold(
      appBar: AppBar(title: const Text('Account'), toolbarHeight: 64),
      body: PageBody(
        onRefresh: user == null
            ? null
            : () async {
                ref
                  ..invalidate(profileProvider)
                  ..invalidate(shipmentsProvider)
                  ..invalidate(appointmentsProvider);
                try {
                  await ref.read(profileProvider.future);
                } catch (_) {}
              },
        children: user == null
            ? _guest(context)
            : _member(context, ref, user),
      ),
    );
  }

  List<Widget> _guest(BuildContext context) => [
        AppCard(
          color: AppColors.navy,
          borderColor: AppColors.navy,
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Keep everything in one place',
                  style: AppText.display(25, color: Colors.white)),
              const SizedBox(height: 8),
              Text(
                'Sign in to see your shipments and visits, request a mailbox, and fill in bookings faster.',
                style: AppText.body(14.5, color: AppColors.navy200),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => context.push('/login'),
                child: const Text('Sign in'),
              ),
              const SizedBox(height: 4),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.white),
                onPressed: () => context.push('/create-account'),
                child: const Text('Create an account'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GroupCard(children: [
          MenuRow(
            icon: Icons.support_agent_rounded,
            title: 'Contact support',
            onTap: () => showSupport(context),
          ),
        ]),
      ];

  List<Widget> _member(BuildContext context, WidgetRef ref, User user) {
    final profile = ref.watch(profileProvider).valueOrNull;
    final active = (ref.watch(shipmentsProvider).valueOrNull ?? const [])
        .where((shipment) => !shipment.status.isClosed)
        .length;
    final mailbox = profile?.mailboxes.firstOrNull;
    final name = profile?.name ?? user.name;
    final initials = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .take(2)
        .map((part) => part[0].toUpperCase())
        .join();

    return [
      Row(
        children: [
          CircleAvatar(
            radius: 30,
            backgroundColor: AppColors.navy,
            child: Text(initials,
                style: AppText.display(20, color: Colors.white)),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: AppText.display(22, weight: FontWeight.w600)),
                Text(user.email,
                    style: AppText.body(14, color: AppColors.textFaint)),
              ],
            ),
          ),
        ],
      ),
      const SizedBox(height: 22),
      GroupCard(children: [
        MenuRow(
          icon: Icons.inventory_2_outlined,
          title: 'My shipments',
          subtitle: active == 0 ? null : '$active on the move',
          onTap: () => context.push('/shipments'),
        ),
        MenuRow(
          icon: Icons.event_outlined,
          title: 'Appointments',
          onTap: () => context.push('/appointments'),
        ),
        MenuRow(
          icon: Icons.markunread_mailbox_outlined,
          title: 'Mailbox',
          subtitle: mailbox == null
              ? null
              : mailbox.isActive
                  ? 'Box ${mailbox.number}, ${mailbox.packagesHeld} waiting'
                  : 'Request in review',
          onTap: () => context.push('/mailbox'),
        ),
        MenuRow(
          icon: Icons.receipt_long_outlined,
          title: 'Bills',
          onTap: () => context.push('/bills'),
        ),
      ]),
      const SizedBox(height: 14),
      GroupCard(children: [
        MenuRow(
          icon: Icons.person_outline_rounded,
          title: 'Profile and pickup address',
          subtitle: profile != null && profile.address.isEmpty
              ? 'Add your address to book faster'
              : null,
          onTap: () => context.push('/profile'),
        ),
        MenuRow(
          icon: Icons.notifications_none_rounded,
          title: 'Notifications',
          onTap: () => context.push('/notifications'),
        ),
        MenuRow(
          icon: Icons.support_agent_rounded,
          title: 'Contact support',
          onTap: () => showSupport(context),
        ),
      ]),
      const SizedBox(height: 14),
      GroupCard(children: [
        MenuRow(
          icon: Icons.logout_rounded,
          iconColor: AppColors.red,
          title: 'Sign out',
          trailing: const SizedBox.shrink(),
          onTap: () => ref.read(authProvider.notifier).logout(),
        ),
      ]),
    ];
  }
}
