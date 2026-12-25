import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/format.dart';
import '../../models/shipment.dart';
import '../../services/api_client.dart';
import '../../services/logistics_api.dart';
import '../../services/recent_searches.dart';
import '../../widgets/shipment_widgets.dart';
import '../../widgets/ui.dart';

class ShipmentScreen extends ConsumerWidget {
  const ShipmentScreen({super.key, required this.trackingId});

  final String trackingId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final provider = trackedShipmentProvider(trackingId);
    final value = ref.watch(provider);
    ref.listen(provider, (_, next) {
      if (next.hasValue && !next.isLoading) {
        ref.read(recentSearchesProvider.notifier).add(trackingId);
      }
    });
    final shipment = value.valueOrNull;
    final error = value.error;
    final missing = error is ApiException && error.statusCode == 404;

    return Scaffold(
      appBar: AppBar(
        backgroundColor: shipment == null ? null : AppColors.navy,
        foregroundColor: shipment == null ? null : Colors.white,
        systemOverlayStyle: shipment == null ? null : AppTheme.lightStatusBar,
        titleTextStyle: AppText.display(18,
            weight: FontWeight.w600,
            color: shipment == null ? AppColors.text : Colors.white),
        title: const Text('Shipment'),
        actions: [
          IconButton(
            tooltip: 'Copy tracking number',
            onPressed: () => copyTracking(context, trackingId),
            icon: const Icon(Icons.copy_rounded, size: 21),
          ),
        ],
      ),
      body: shipment != null
          ? Polling(
              every: const Duration(seconds: 15),
              onTick: () {
                if (!shipment.status.isClosed) ref.invalidate(provider);
              },
              child: _Details(
                shipment: shipment,
                onRefresh: () async {
                  ref.invalidate(provider);
                  try {
                    await ref.read(provider.future);
                  } catch (_) {}
                },
              ),
            )
          : missing
              ? SingleChildScrollView(
                  child: EmptyState(
                    icon: Icons.search_off_rounded,
                    title: 'No match for that number',
                    message:
                        'Check ${Fmt.tracking(trackingId)} against your confirmation. New bookings can be tracked right away.',
                    action: 'Contact support',
                    onAction: () => showSupport(context),
                  ),
                )
              : PageBody(children: [
                  AsyncView(
                    value: value,
                    onRetry: () => ref.invalidate(provider),
                    builder: (_) => const SizedBox.shrink(),
                  ),
                ]),
    );
  }
}

class _Details extends StatelessWidget {
  const _Details({required this.shipment, required this.onRefresh});

  final Shipment shipment;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) => RefreshIndicator(
        color: AppColors.red,
        backgroundColor: Colors.white,
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.zero,
          children: [
            AnnotatedRegion<SystemUiOverlayStyle>(
              value: AppTheme.lightStatusBar,
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.navy,
                  borderRadius:
                      BorderRadius.vertical(bottom: Radius.circular(26)),
                ),
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 26),
                child: Centered(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Semantics(
                        liveRegion: true,
                        child: Text(shipment.status.label,
                            style: AppText.display(34, color: Colors.white)),
                      ),
                      const SizedBox(height: 4),
                      Text(shipment.status.summary,
                          style: AppText.body(15, color: AppColors.navy200)),
                      const SizedBox(height: 14),
                      RouteLine(
                          status: shipment.status, height: 86, onDark: true),
                      const SizedBox(height: 8),
                      RouteEnds(shipment, onDark: true),
                    ],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
              child: Centered(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (shipment.status.isProblem) ...[
                      Notice(
                        'Our team can tell you what happened and what comes next.',
                        tone: Tone.warn,
                        action: TextButton(
                          onPressed: () => showSupport(context),
                          child: const Text('Contact support'),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    const SectionTitle('Progress'),
                    AppCard(child: Timeline(shipment.events)),
                    const SizedBox(height: 8),
                    const SectionTitle('Details'),
                    AppCard(
                      child: Column(
                        children: [
                          for (final (label, text) in [
                            (
                              'Pickup window',
                              Fmt.window(
                                  shipment.windowStart, shipment.windowEnd)
                            ),
                            if (shipment.riderName != null)
                              ('Rider', shipment.riderName!),
                            (
                              'Package',
                              '${shipment.quantity == 1 ? '1 box' : '${shipment.quantity} boxes'}, ${shipment.dimensions}'
                            ),
                            (
                              'Weight',
                              '${shipment.weightLbs.toStringAsFixed(1)} lb'
                            ),
                          ])
                            Padding(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 7),
                              child: DetailRow(label, text),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    const SectionTitle('Label'),
                    ShippingLabel(
                      trackingId: shipment.trackingId,
                      from: shipment.sender,
                      to: shipment.receiver,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}

class Timeline extends StatelessWidget {
  const Timeline(this.events, {super.key});

  final List<ShipmentEvent> events;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) {
      return Text('Updates appear here as your package moves.',
          style: AppText.body(14.5, color: AppColors.textSoft));
    }
    return Column(
      children: [
        for (var i = 0; i < events.length; i++)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  width: 22,
                  child: Column(
                    children: [
                      const SizedBox(height: 4),
                      Container(
                        width: i == 0 ? 15 : 11,
                        height: i == 0 ? 15 : 11,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: i == 0 ? AppColors.red : AppColors.navy300,
                          border: i == 0
                              ? Border.all(
                                  color: const Color(0xFFFFD9DA), width: 3)
                              : null,
                        ),
                      ),
                      if (i < events.length - 1)
                        Expanded(
                          child: Container(
                            width: 2,
                            margin: const EdgeInsets.only(top: 4),
                            color: AppColors.navy100,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                        bottom: i < events.length - 1 ? 20 : 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(events[i].status.label,
                            style: AppText.body(15,
                                weight: i == 0
                                    ? FontWeight.w700
                                    : FontWeight.w600)),
                        if (_note(events[i]) case final note?)
                          Text(note,
                              style: AppText.body(13.5,
                                  color: AppColors.textSoft)),
                        Text(Fmt.dateTime(events[i].at),
                            style:
                                AppText.body(13, color: AppColors.textFaint)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  /// Automatic notes only repeat the status, so they are left out.
  static String? _note(ShipmentEvent event) =>
      event.note.isEmpty || event.note.startsWith('Status updated to')
          ? null
          : event.note;
}
