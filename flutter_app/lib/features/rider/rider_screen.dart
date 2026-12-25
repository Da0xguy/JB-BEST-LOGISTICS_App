import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../app/workspace.dart';
import '../../core/format.dart';
import '../../models/records.dart';
import '../../models/shipment.dart';
import '../../services/api_client.dart';
import '../../services/location.dart';
import '../../services/logistics_api.dart';
import '../../widgets/shipment_widgets.dart';
import '../../widgets/ui.dart';

class RiderScreen extends StatelessWidget {
  const RiderScreen({super.key});

  @override
  Widget build(BuildContext context) => const Workspace(
        subtitle: 'Rider',
        tabs: [
          WorkspaceTab('Jobs', Icons.route_outlined, Icons.route_rounded,
              _RiderBody()),
        ],
      );
}

class _RiderBody extends ConsumerStatefulWidget {
  const _RiderBody();

  @override
  ConsumerState<_RiderBody> createState() => _RiderBodyState();
}

class _RiderBodyState extends ConsumerState<_RiderBody> {
  bool? _online;
  bool _switching = false;
  bool _polling = false;
  String? _error;
  List<PickupOffer> _offers = const [];
  final _answered = <String>{};
  int _ticks = 0;

  LogisticsApi get _api => ref.read(logisticsApiProvider);

  @override
  void initState() {
    super.initState();
    _loadStatus();
  }

  Future<void> _loadStatus() async {
    try {
      final online = await _api.riderOnline();
      if (!mounted) return;
      setState(() {
        _online = online;
        _error = null;
      });
      if (online) await _loadOffers();
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    }
  }

  Future<void> _loadOffers() async {
    if (_polling) return;
    _polling = true;
    try {
      final offers = (await _api.offers())
          .where((offer) => !_answered.contains(offer.id))
          .toList();
      if (!mounted || _online != true) return;
      final known = _offers.map((offer) => offer.id).toSet();
      if (offers.any((offer) => !known.contains(offer.id))) {
        HapticFeedback.heavyImpact();
      }
      setState(() => _offers = offers);
    } catch (_) {
      // A missed poll is retried in five seconds.
    } finally {
      _polling = false;
    }
  }

  void _tick() {
    _ticks++;
    if (_online == true) _loadOffers();
    if (_ticks % 6 == 0) ref.invalidate(jobsProvider);
  }

  Future<void> _setOnline(bool online) async {
    setState(() {
      _switching = true;
      _error = null;
    });
    try {
      if (online) {
        // Offers go to riders near the pickup, so location comes first.
        final point = demoMode ? const [-84.39, 33.75] : await currentPoint();
        await _api.sendRiderLocation(point[0], point[1]);
      }
      await _api.setRiderOnline(online);
      if (!mounted) return;
      setState(() {
        _online = online;
        _offers = const [];
      });
      if (online) await _loadOffers();
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _switching = false);
    }
  }

  Future<void> _answer(PickupOffer offer, bool accept) async {
    try {
      await _api.answerOffer(offer.id, accept: accept);
      if (accept) {
        HapticFeedback.mediumImpact();
        ref.invalidate(jobsProvider);
      }
    } catch (error) {
      if (mounted) showMessage(context, '$error');
    } finally {
      _answered.add(offer.id);
      if (mounted) {
        setState(() => _offers =
            _offers.where((other) => other.id != offer.id).toList());
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final jobs = ref.watch(jobsProvider);
    return Polling(
      every: const Duration(seconds: 5),
      onTick: _tick,
      child: PageBody(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        onRefresh: () async {
          await Future.wait([
            _loadStatus(),
            refreshAll(ref, [jobsProvider]),
          ]);
        },
        children: [
          _OnlineCard(
            online: _online,
            switching: _switching,
            onChanged: _setOnline,
          ),
          if (_error != null) ...[
            const SizedBox(height: 12),
            Notice(_error!, tone: Tone.bad),
          ],
          for (final offer in _offers) ...[
            const SizedBox(height: 16),
            _OfferCard(
              key: ValueKey(offer.id),
              offer: offer,
              onAnswer: (accept) => _answer(offer, accept),
              onExpired: () => setState(() => _offers =
                  _offers.where((other) => other.id != offer.id).toList()),
            ),
          ],
          const SizedBox(height: 14),
          AsyncView(
            value: jobs,
            onRetry: () => ref.invalidate(jobsProvider),
            builder: (all) {
              final open = all
                  .where((job) => !job.shipment.status.isClosed)
                  .where((job) =>
                      job.shipment.status != ShipmentStatus.atWarehouse)
                  .toList();
              final done = all.length - open.length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SectionTitle('Your jobs'),
                  if (open.isEmpty)
                    AppCard(
                      child: EmptyState(
                        icon: Icons.route_outlined,
                        title: 'No open jobs',
                        message: _online == true
                            ? 'Offers near you pop up here.'
                            : 'Go online to get pickup offers.',
                      ),
                    ),
                  for (final job in open)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: _JobCard(job, key: ValueKey(job.id)),
                    ),
                  if (done > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Text(
                        '$done finished ${done == 1 ? 'job' : 'jobs'}',
                        textAlign: TextAlign.center,
                        style: AppText.body(14, color: AppColors.textFaint),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _OnlineCard extends StatelessWidget {
  const _OnlineCard({
    required this.online,
    required this.switching,
    required this.onChanged,
  });

  final bool? online;
  final bool switching;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final on = online == true;
    return AppCard(
      color: on ? AppColors.green50 : AppColors.surface,
      borderColor: on ? AppColors.green : AppColors.line,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(on ? 'You’re online' : 'You’re offline',
                    style: AppText.display(20, weight: FontWeight.w600)),
                Text(
                  on
                      ? 'Keep the app open to catch offers.'
                      : 'Go online to receive pickup offers.',
                  style: AppText.body(14, color: AppColors.textSoft),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          if (switching || online == null)
            const SizedBox.square(
              dimension: 26,
              child: CircularProgressIndicator(
                  strokeWidth: 2.6, color: AppColors.navy500),
            )
          else
            Semantics(
              label: 'Available for pickups',
              child: Switch(
                value: on,
                activeTrackColor: AppColors.green,
                onChanged: onChanged,
              ),
            ),
        ],
      ),
    );
  }
}

class _OfferCard extends StatefulWidget {
  const _OfferCard({
    super.key,
    required this.offer,
    required this.onAnswer,
    required this.onExpired,
  });

  final PickupOffer offer;
  final Future<void> Function(bool accept) onAnswer;
  final VoidCallback onExpired;

  @override
  State<_OfferCard> createState() => _OfferCardState();
}

class _OfferCardState extends State<_OfferCard> {
  late final Timer _timer;
  late int _left = _secondsLeft;
  bool _busy = false;

  int get _secondsLeft =>
      widget.offer.expiresAt.difference(DateTime.now()).inSeconds.clamp(0, 99);

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_busy) return;
      setState(() => _left = _secondsLeft);
      if (_left == 0) widget.onExpired();
    });
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  Future<void> _answer(bool accept) async {
    setState(() => _busy = true);
    await widget.onAnswer(accept);
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    final shipment = widget.offer.shipment;
    return AppCard(
      color: AppColors.navy,
      borderColor: AppColors.navy,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text('New pickup',
                    style: AppText.display(24, color: Colors.white)),
              ),
              Semantics(
                label: '$_left seconds left',
                child: ExcludeSemantics(
                  child: SizedBox.square(
                    dimension: 46,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        SizedBox.expand(
                          child: CircularProgressIndicator(
                            value: (_left / 30).clamp(0, 1),
                            strokeWidth: 4,
                            color: AppColors.coral,
                            backgroundColor: const Color(0x33FFFFFF),
                          ),
                        ),
                        Text('$_left',
                            style: AppText.body(15,
                                color: Colors.white,
                                weight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final (label, address) in [
            ('Collect', shipment.sender),
            ('Deliver', shipment.receiver),
          ]) ...[
            Text(label, style: AppText.body(13, color: AppColors.navy200)),
            Text(address.oneLine,
                style: AppText.body(15.5,
                    color: Colors.white, weight: FontWeight.w600)),
            const SizedBox(height: 10),
          ],
          Text(
            '${shipment.weightLbs.toStringAsFixed(1)} lb, ${shipment.dimensions}\n'
            '${Fmt.window(shipment.windowStart, shipment.windowEnd)}',
            style: AppText.body(14, color: AppColors.navy200),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white,
                    backgroundColor: Colors.transparent,
                    side: const BorderSide(color: Color(0x66FFFFFF)),
                  ),
                  onPressed: _busy ? null : () => _answer(false),
                  child: const Text('Decline'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: BusyButton(
                  label: 'Accept',
                  busy: _busy,
                  onPressed: () => _answer(true),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _JobCard extends ConsumerStatefulWidget {
  const _JobCard(this.job, {super.key});

  final PickupJob job;

  @override
  ConsumerState<_JobCard> createState() => _JobCardState();
}

class _JobCardState extends ConsumerState<_JobCard> {
  bool _busy = false;

  Future<void> _advance(ShipmentStatus next) async {
    if (next == ShipmentStatus.delivered) {
      final sure = await confirmAction(
        context,
        title: 'Package handed over?',
        message:
            'This closes the job and tells the customer it was delivered.',
        confirm: 'Mark delivered',
        cancel: 'Not yet',
      );
      if (!sure || !mounted) return;
    }
    setState(() => _busy = true);
    try {
      await ref
          .read(logisticsApiProvider)
          .updateStatus(widget.job.shipment.id, next);
      HapticFeedback.mediumImpact();
      ref.invalidate(jobsProvider);
      await ref.read(jobsProvider.future);
    } catch (error) {
      if (mounted) showMessage(context, '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shipment = widget.job.shipment;
    final collecting = shipment.status == ShipmentStatus.assigned;
    // International packages continue from our warehouse, not by rider.
    final toWarehouse = shipment.isInternational &&
        shipment.status == ShipmentStatus.pickedUp;
    final stop = collecting ? shipment.sender : shipment.receiver;
    final next = toWarehouse ? null : shipment.status.riderNext;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(Fmt.tracking(shipment.trackingId),
                    style: AppText.code(12, color: AppColors.textFaint)),
              ),
              const SizedBox(width: 8),
              ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 150),
                  child: Pill.status(shipment.status),
                ),
            ],
          ),
          const SizedBox(height: 4),
          RouteLine(status: shipment.status, height: 56),
          const SizedBox(height: 8),
          Text(collecting ? 'Collect from' : 'Deliver to',
              style: AppText.body(13, color: AppColors.textFaint)),
          Text(stop.name, style: AppText.display(19, weight: FontWeight.w600)),
          Text(stop.oneLine,
              style: AppText.body(14.5, color: AppColors.textSoft)),
          if (collecting) ...[
            const SizedBox(height: 4),
            Text(Fmt.window(shipment.windowStart, shipment.windowEnd),
                style: AppText.body(14, weight: FontWeight.w600)),
          ],
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => openLink(context, mapLink(stop)),
                  icon: const Icon(Icons.near_me_outlined, size: 19),
                  label: const Text('Directions'),
                ),
              ),
              if (stop.phone.isNotEmpty) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => openLink(context, phoneLink(stop.phone)),
                    icon: const Icon(Icons.call_outlined, size: 19),
                    label: const Text('Call'),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          if (toWarehouse)
            const Notice(
                'Take this international package to the warehouse. Staff will receive it there.',
                icon: Icons.warehouse_outlined)
          else if (next != null)
            BusyButton(
              label: switch (next) {
                ShipmentStatus.pickedUp => 'Mark picked up',
                ShipmentStatus.inTransit => 'Start the trip',
                ShipmentStatus.outForDelivery => 'Out for delivery',
                _ => 'Mark delivered',
              },
              busy: _busy,
              onPressed: () => _advance(next),
            ),
        ],
      ),
    );
  }
}
