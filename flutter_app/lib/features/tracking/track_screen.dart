import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/format.dart';
import '../../services/auth_service.dart';
import '../../services/logistics_api.dart';
import '../../services/recent_searches.dart';
import '../../widgets/shipment_widgets.dart';
import '../../widgets/ui.dart';
import 'track_box.dart';

class TrackScreen extends ConsumerWidget {
  const TrackScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final signedIn = ref.watch(authProvider).isCustomer;
    final recent = ref.watch(recentSearchesProvider);
    final shipments = ref.watch(shipmentsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Track a package'), toolbarHeight: 64),
      body: PageBody(
        onRefresh: () async {
          ref.invalidate(shipmentsProvider);
          try {
            await ref.read(shipmentsProvider.future);
          } catch (_) {}
        },
        children: [
          const TrackBox(),
          if (recent.isNotEmpty) ...[
            const SizedBox(height: 12),
            const SectionTitle('Recent'),
            GroupCard(children: [
              for (final id in recent)
                InkWell(
                  onTap: () => context.push('/shipment/$id'),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(18, 2, 6, 2),
                    child: Row(
                      children: [
                        const Icon(Icons.history_rounded,
                            size: 20, color: AppColors.textFaint),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(Fmt.tracking(id),
                              style: AppText.code(13.5)),
                        ),
                        IconButton(
                          tooltip: 'Remove $id',
                          onPressed: () => ref
                              .read(recentSearchesProvider.notifier)
                              .remove(id),
                          icon: const Icon(Icons.close_rounded,
                              size: 19, color: AppColors.textFaint),
                        ),
                      ],
                    ),
                  ),
                ),
            ]),
          ],
          if (signedIn) ...[
            const SizedBox(height: 12),
            const SectionTitle('Your shipments'),
            AsyncView(
              value: shipments,
              onRetry: () => ref.invalidate(shipmentsProvider),
              builder: (items) => items.isEmpty
                  ? EmptyState(
                      icon: Icons.inventory_2_outlined,
                      title: 'Nothing on the road',
                      message:
                          'Shipments you book while signed in show up here.',
                      action: 'Schedule a pickup',
                      onAction: () => context.push('/pickup'),
                    )
                  : Column(
                      children: [
                        for (final shipment in items)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: ShipmentCard(shipment),
                          ),
                      ],
                    ),
            ),
          ] else if (recent.isEmpty)
            EmptyState(
              icon: Icons.location_on_outlined,
              title: 'Follow it door to door',
              message:
                  'Enter the number from your confirmation, or scan the QR code on the label. Sign in to see all your shipments in one place.',
              action: 'Sign in',
              onAction: () => context.push('/login?next=/track'),
            ),
        ],
      ),
    );
  }
}
