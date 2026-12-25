import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../app/workspace.dart';
import '../../core/business.dart';
import '../../core/format.dart';
import '../../core/services_catalog.dart';
import '../../models/records.dart';
import '../../models/shipment.dart';
import '../../services/logistics_api.dart';
import '../../widgets/shipment_widgets.dart';
import '../../widgets/ui.dart';
import '../account/account_pages.dart';

class StaffScreen extends StatelessWidget {
  const StaffScreen({super.key});

  @override
  Widget build(BuildContext context) => const Workspace(
        subtitle: 'Warehouse',
        tabs: [
          WorkspaceTab('Shipments', Icons.inventory_2_outlined,
              Icons.inventory_2_rounded, ShipmentsTab()),
          WorkspaceTab('Receive', Icons.qr_code_scanner_rounded,
              Icons.qr_code_scanner_rounded, _ReceiveTab()),
          WorkspaceTab('Visits', Icons.event_outlined, Icons.event_rounded,
              _VisitsTab()),
          WorkspaceTab('Mailboxes', Icons.markunread_mailbox_outlined,
              Icons.markunread_mailbox_rounded, _MailboxesTab()),
        ],
      );
}

/// Searchable list of every shipment.
class ShipmentsTab extends ConsumerStatefulWidget {
  const ShipmentsTab({super.key});

  @override
  ConsumerState<ShipmentsTab> createState() => _ShipmentsTabState();
}

class _ShipmentsTabState extends ConsumerState<ShipmentsTab> {
  final _search = TextEditingController();
  ShipmentStatus? _status;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool _matches(Shipment shipment) {
    final query = _search.text.toLowerCase().replaceAll(' ', '');
    return [
      shipment.trackingId,
      shipment.sender.name,
      shipment.receiver.name,
      shipment.receiver.city,
    ].any((text) => text.toLowerCase().replaceAll(' ', '').contains(query));
  }

  @override
  Widget build(BuildContext context) => PageBody(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        onRefresh: () => refreshAll(ref, [shipmentsProvider]),
        children: [
          Field('Find a shipment',
              controller: _search,
              hint: 'Tracking number, name or city',
              prefixIcon: Icons.search_rounded,
              action: TextInputAction.search,
              onChanged: (_) => setState(() {})),
          AsyncView(
            value: ref.watch(shipmentsProvider),
            onRetry: () => ref.invalidate(shipmentsProvider),
            builder: (all) {
              final present = ShipmentStatus.values
                  .where((status) => all.any((s) => s.status == status))
                  .toList();
              final shown = all
                  .where((s) => _status == null || s.status == _status)
                  .where(_matches)
                  .toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (present.length > 1)
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      clipBehavior: Clip.none,
                      child: Row(
                        children: [
                          for (final status in [null, ...present])
                            Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: ChoiceTile(
                                selected: status == _status,
                                onTap: () =>
                                    setState(() => _status = status),
                                child: Text(
                                  status == null
                                      ? 'All ${all.length}'
                                      : '${status.label} ${all.where((s) => s.status == status).length}',
                                  style: AppText.body(13.5,
                                      weight: FontWeight.w600),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 14),
                  if (shown.isEmpty)
                    const EmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'No shipments found',
                      message: 'Try another search or status.',
                    ),
                  for (final shipment in shown)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: ShipmentCard(shipment),
                    ),
                ],
              );
            },
          ),
        ],
      );
}

class _ReceiveTab extends ConsumerStatefulWidget {
  const _ReceiveTab();

  @override
  ConsumerState<_ReceiveTab> createState() => _ReceiveTabState();
}

class _ReceiveTabState extends ConsumerState<_ReceiveTab> {
  final _form = GlobalKey<FormState>();
  final _id = TextEditingController();
  Shipment? _found;
  bool _finding = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _id.dispose();
    super.dispose();
  }

  Future<void> _scan() async {
    final id = await context.push<String>('/scan');
    if (id == null || !mounted) return;
    _id.text = id;
    await _find();
  }

  Future<void> _find() async {
    if (!_form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _finding = true;
      _error = null;
      _found = null;
    });
    try {
      final found = await ref
          .read(logisticsApiProvider)
          .track(parseTrackingId(_id.text) ?? _id.text.trim());
      if (mounted) setState(() => _found = found);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _finding = false);
    }
  }

  Future<void> _move(Shipment shipment, ShipmentStatus status) async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      final api = ref.read(logisticsApiProvider);
      await api.updateStatus(shipment.id, status,
          note: status == ShipmentStatus.atWarehouse
              ? 'Received at warehouse'
              : 'Dispatched from warehouse');
      HapticFeedback.mediumImpact();
      ref.invalidate(shipmentsProvider);
      final fresh = await api.track(shipment.trackingId);
      if (mounted) setState(() => _found = fresh);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final shipment = _found;
    return PageBody(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      children: [
        AppCard(
          onTap: _scan,
          color: AppColors.navy,
          borderColor: AppColors.navy,
          padding: const EdgeInsets.symmetric(vertical: 30, horizontal: 20),
          child: Column(
            children: [
              const Icon(Icons.qr_code_scanner_rounded,
                  size: 54, color: Colors.white),
              const SizedBox(height: 12),
              Text('Scan a label',
                  style: AppText.display(22, color: Colors.white)),
              Text('Receive or dispatch a package',
                  style: AppText.body(14, color: AppColors.navy200)),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Form(
          key: _form,
          child: Field('Tracking number',
              controller: _id,
              capitalize: TextCapitalization.characters,
              action: TextInputAction.search,
              onSubmitted: (_) => _find()),
        ),
        SizedBox(
          width: double.infinity,
          child: BusyButton(
              label: 'Find package',
              color: AppColors.navy,
              busy: _finding,
              onPressed: _find),
        ),
        if (_error != null) ...[
          const SizedBox(height: 14),
          Notice(_error!, tone: Tone.bad),
        ],
        if (shipment != null) ...[
          const SizedBox(height: 20),
          ShipmentCard(shipment),
          const SizedBox(height: 12),
          _action(shipment),
        ],
      ],
    );
  }

  Widget _action(Shipment shipment) {
    final status = shipment.status;
    if (status == ShipmentStatus.atWarehouse) {
      return BusyButton(
        label: 'Dispatch package',
        busy: _saving,
        onPressed: () => _move(shipment, ShipmentStatus.inTransit),
      );
    }
    final arriving = status == ShipmentStatus.assigned ||
        status == ShipmentStatus.pickedUp;
    if (arriving && shipment.isInternational) {
      return BusyButton(
        label: 'Receive into warehouse',
        busy: _saving,
        onPressed: () => _move(shipment, ShipmentStatus.atWarehouse),
      );
    }
    return Notice(
      arriving
          ? 'Local deliveries go straight to the recipient with the rider, so there’s nothing to receive.'
          : 'Nothing to do here. This package is ${status.label.toLowerCase()}.',
    );
  }
}

class _VisitsTab extends ConsumerWidget {
  const _VisitsTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = Fmt.isoDay(AtlantaTime.now());
    return PageBody(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 32),
      onRefresh: () => refreshAll(ref, [appointmentsProvider]),
      children: [
        AsyncView(
          value: ref.watch(appointmentsProvider),
          onRetry: () => ref.invalidate(appointmentsProvider),
          builder: (items) {
            String key(Appointment item) =>
                item.date == null ? '' : Fmt.isoDay(item.date!);
            final sorted = [...items]..sort((a, b) =>
                (a.date ?? DateTime(0)).compareTo(b.date ?? DateTime(0)));
            final groups = [
              ('Today', sorted.where((item) => key(item) == today)),
              (
                'Coming up',
                sorted.where((item) => key(item).compareTo(today) > 0)
              ),
              (
                'Earlier',
                sorted.reversed
                    .where((item) => key(item).compareTo(today) < 0)
              ),
            ];
            if (items.isEmpty) {
              return const EmptyState(
                icon: Icons.event_outlined,
                title: 'No visits booked',
                message: 'Customer appointments will show up here.',
              );
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final (title, group) in groups)
                  if (group.isNotEmpty) ...[
                    SectionTitle(title),
                    for (final item in group)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: AppointmentCard(item, showCustomer: true),
                      ),
                  ],
              ],
            );
          },
        ),
      ],
    );
  }
}

class _MailboxesTab extends ConsumerWidget {
  const _MailboxesTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) => PageBody(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        onRefresh: () => refreshAll(ref, [warehouseMailboxesProvider]),
        children: [
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => showFormSheet(context, const _AssignMailbox()),
              child: const Text('Assign a mailbox'),
            ),
          ),
          const SizedBox(height: 16),
          AsyncView(
            value: ref.watch(warehouseMailboxesProvider),
            onRetry: () => ref.invalidate(warehouseMailboxesProvider),
            builder: (items) => items.isEmpty
                ? const EmptyState(
                    icon: Icons.markunread_mailbox_outlined,
                    title: 'No mailboxes yet',
                    message: 'Assigned and requested mailboxes show up here.',
                  )
                : GroupCard(children: [
                    for (final mailbox in items)
                      Padding(
                        padding: const EdgeInsets.all(18),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(mailbox.number,
                                      style: AppText.body(15.5,
                                          weight: FontWeight.w700)),
                                  Text(
                                    [
                                      if (mailbox.company.isNotEmpty)
                                        mailbox.company,
                                      mailbox.customerName,
                                    ].join(', '),
                                    style: AppText.body(14,
                                        color: AppColors.textSoft),
                                  ),
                                  Text(
                                    '${Fmt.capital(mailbox.plan)}, renews ${Fmt.fullDate(mailbox.renewal)}',
                                    style: AppText.body(13,
                                        color: AppColors.textFaint),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Pill(
                              Fmt.capital(mailbox.status),
                              tone: switch (mailbox.status) {
                                'active' => Tone.good,
                                'pending' => Tone.warn,
                                _ => Tone.bad,
                              },
                            ),
                          ],
                        ),
                      ),
                  ]),
          ),
        ],
      );
}

class _AssignMailbox extends ConsumerStatefulWidget {
  const _AssignMailbox();

  @override
  ConsumerState<_AssignMailbox> createState() => _AssignMailboxState();
}

class _AssignMailboxState extends ConsumerState<_AssignMailbox> {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _number = TextEditingController();
  final _company = TextEditingController();
  final _fob = TextEditingController();
  String _plan = 'personal';
  bool _busy = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [_email, _number, _company, _fob]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final now = AtlantaTime.now();
    try {
      await ref.read(logisticsApiProvider).assignMailbox({
        'customerEmail': _email.text.trim(),
        'mailboxNumber': _number.text.trim(),
        'plan': _plan,
        if (_plan != 'personal') 'companyName': _company.text.trim(),
        if (_fob.text.trim().isNotEmpty) 'keyFobId': _fob.text.trim(),
        'renewalDate':
            Fmt.isoDay(DateTime.utc(now.year + 1, now.month, now.day)),
      });
      ref.invalidate(warehouseMailboxesProvider);
      if (!mounted) return;
      showMessage(context, 'Mailbox ${_number.text.trim()} assigned');
      Navigator.pop(context);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Assign a mailbox', style: AppText.display(24)),
            const SizedBox(height: 4),
            Text('Renews one year from today.',
                style: AppText.body(14.5, color: AppColors.textSoft)),
            const SizedBox(height: 18),
            Field('Customer email',
                controller: _email,
                keyboard: TextInputType.emailAddress,
                validator: Validate.email),
            Field('Mailbox number',
                controller: _number,
                hint: 'JB-205',
                capitalize: TextCapitalization.characters),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final plan in mailboxPlans)
                  ChoiceTile(
                    selected: plan.id == _plan,
                    onTap: () => setState(() => _plan = plan.id),
                    child: Text(Fmt.capital(plan.id),
                        style: AppText.body(14, weight: FontWeight.w600)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (_plan != 'personal')
              Field('Company name',
                  controller: _company, capitalize: TextCapitalization.words),
            Field('Key fob ID',
                controller: _fob,
                optional: true,
                capitalize: TextCapitalization.characters,
                action: TextInputAction.done),
            if (_error != null) ...[
              Notice(_error!, tone: Tone.bad),
              const SizedBox(height: 12),
            ],
            BusyButton(label: 'Assign mailbox', busy: _busy, onPressed: _save),
          ],
        ),
      );
}
