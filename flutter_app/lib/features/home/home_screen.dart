import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/business.dart';
import '../../core/services_catalog.dart';
import '../../services/auth_service.dart';
import '../../services/logistics_api.dart';
import '../../widgets/shipment_widgets.dart';
import '../../widgets/ui.dart';
import '../tracking/track_box.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authProvider);
    final shipments = ref.watch(shipmentsProvider).valueOrNull ?? const [];
    final active =
        shipments.where((shipment) => !shipment.status.isClosed).toList();

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: AppTheme.lightStatusBar,
      child: Scaffold(
        body: Polling(
          every: const Duration(seconds: 15),
          onTick: () {
            if (auth.isCustomer) ref.invalidate(shipmentsProvider);
          },
          child: RefreshIndicator(
            color: AppColors.red,
            backgroundColor: Colors.white,
            onRefresh: () async {
              ref.invalidate(shipmentsProvider);
              try {
                await ref.read(shipmentsProvider.future);
              } catch (_) {}
            },
            child: ListView(
              padding: EdgeInsets.zero,
              children: [
                _Hero(name: auth.user?.firstName),
                Centered(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (active.isNotEmpty) ...[
                          SectionTitle(
                            'On the move',
                            action: shipments.length > 1
                                ? 'All ${shipments.length}'
                                : null,
                            onAction: () => context.push('/shipments'),
                          ),
                          ShipmentCard(active.first),
                          const SizedBox(height: 12),
                        ] else
                          const SizedBox(height: 14),
                        const _QuickActions(),
                        const SizedBox(height: 16),
                        SectionTitle('At the store',
                            action: 'All services',
                            onAction: () => context.go('/services')),
                      ],
                    ),
                  ),
                ),
                const _ServiceRail(),
                const Centered(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(20, 24, 20, 32),
                    child: _StoreCard(),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  const _Hero({this.name});

  final String? name;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return Stack(
      children: [
        Positioned.fill(
          bottom: 34,
          child: Image.asset(
            'assets/images/login-warehouse.jpg',
            fit: BoxFit.cover,
            alignment: const Alignment(0, -0.35),
            excludeFromSemantics: true,
          ),
        ),
        const Positioned.fill(
          bottom: 34,
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xD9051127), Color(0xF2081A39)],
              ),
            ),
          ),
        ),
        Centered(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, top + 12, 20, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const LogoTile(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        name == null ? 'JB & Best Logistics' : 'Hi, $name',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.display(19,
                            color: Colors.white, weight: FontWeight.w600),
                      ),
                    ),
                    IconButton(
                      tooltip: 'Contact support',
                      onPressed: () => showSupport(context),
                      icon: const Icon(Icons.support_agent_rounded,
                          color: Colors.white),
                    ),
                    if (name != null)
                      IconButton(
                        tooltip: 'Notifications',
                        onPressed: () => context.push('/notifications'),
                        icon: const Icon(Icons.notifications_none_rounded,
                            color: Colors.white),
                      ),
                  ],
                ),
                const SizedBox(height: 34),
                Text.rich(
                  const TextSpan(
                    text: 'Shipping made ',
                    children: [
                      TextSpan(
                          text: 'personal.',
                          style: TextStyle(color: AppColors.coral)),
                    ],
                  ),
                  style: AppText.display(40, color: Colors.white),
                ),
                const SizedBox(height: 10),
                Text(
                  'Pickups, mailboxes and in-store services, backed by people you can call.',
                  style: AppText.body(15.5, color: AppColors.navy100),
                ),
                const SizedBox(height: 28),
                const TrackBox(elevated: true),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions();

  @override
  Widget build(BuildContext context) {
    final now = AtlantaTime.now();
    final open = PickupHours.isOpen(now);
    final sunday = now.weekday == DateTime.sunday;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Material(
          color: AppColors.navy,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () => context.push('/pickup'),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Schedule a pickup',
                            style: AppText.display(21, color: Colors.white)),
                        const SizedBox(height: 4),
                        Text(
                          open
                              ? 'Open today until ${sunday ? '8 PM' : '9 PM'}'
                              : 'Closed now, book ahead anytime',
                          style: AppText.body(13.5, color: AppColors.navy200),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 46,
                    height: 46,
                    decoration: const BoxDecoration(
                        color: AppColors.red, shape: BoxShape.circle),
                    child: const Icon(Icons.arrow_forward_rounded,
                        color: Colors.white),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _SmallAction(
                  icon: Icons.event_available_outlined,
                  title: 'Book a visit',
                  onTap: () => context.push('/visit'),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _SmallAction(
                  icon: Icons.markunread_mailbox_outlined,
                  title: 'My mailbox',
                  onTap: () => context.push('/mailbox'),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SmallAction extends StatelessWidget {
  const _SmallAction(
      {required this.icon, required this.title, required this.onTap});

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap,
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            IconTile(icon, size: 40),
            const SizedBox(height: 14),
            Text(title, style: AppText.body(15, weight: FontWeight.w700)),
          ],
        ),
      );
}

class _ServiceRail extends StatelessWidget {
  const _ServiceRail();

  @override
  Widget build(BuildContext context) => Transform.translate(
        offset: const Offset(0, -24),
        child: Centered(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final service in storeServices.take(6))
                    Container(
                      width: 164,
                      margin: const EdgeInsets.only(right: 12),
                      child: AppCard(
                        padding: const EdgeInsets.all(16),
                        onTap: () =>
                            context.push('/visit?service=${service.id}'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(service.icon,
                                size: 26, color: AppColors.red),
                            const SizedBox(height: 26),
                            const Spacer(),
                            Text(service.title,
                                style: AppText.body(14.5,
                                    weight: FontWeight.w700)),
                            const SizedBox(height: 2),
                            Text(service.price,
                                style: AppText.body(13,
                                    color: AppColors.textFaint)),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      );
}

class _StoreCard extends StatelessWidget {
  const _StoreCard();

  @override
  Widget build(BuildContext context) => AppCard(
        color: AppColors.navy50,
        borderColor: AppColors.navy100,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Visit us in Atlanta',
                style: AppText.display(19, weight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text('${Store.street}\n${Store.cityLine}',
                style: AppText.body(14.5, color: AppColors.textSoft)),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => openLink(context, Store.mapsUri),
                    child: const Text('Directions'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => openLink(context, Store.phoneUri),
                    child: const Text('Call us'),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
}
