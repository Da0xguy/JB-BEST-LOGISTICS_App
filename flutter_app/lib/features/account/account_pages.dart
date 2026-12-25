import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/business.dart';
import '../../core/format.dart';
import '../../core/services_catalog.dart';
import '../../models/records.dart';
import '../../services/logistics_api.dart';
import '../../widgets/shipment_widgets.dart';
import '../../widgets/ui.dart';

/// A titled page showing one provider, with refresh, loading and error states.
class DataPage<T> extends ConsumerWidget {
  const DataPage({
    super.key,
    required this.title,
    required this.provider,
    required this.builder,
  });

  final String title;
  final FutureProvider<T> provider;
  final List<Widget> Function(BuildContext context, T data) builder;

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: Text(title)),
        body: PageBody(
          onRefresh: () async {
            ref.invalidate(provider);
            try {
              await ref.read(provider.future);
            } catch (_) {}
          },
          children: [
            AsyncView<T>(
              value: ref.watch(provider),
              onRetry: () => ref.invalidate(provider),
              builder: (data) => Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: builder(context, data),
              ),
            ),
          ],
        ),
      );
}

class MyShipmentsScreen extends StatelessWidget {
  const MyShipmentsScreen({super.key});

  @override
  Widget build(BuildContext context) => DataPage(
        title: 'My shipments',
        provider: shipmentsProvider,
        builder: (context, shipments) {
          if (shipments.isEmpty) {
            return [
              EmptyState(
                icon: Icons.inventory_2_outlined,
                title: 'No shipments yet',
                message: 'Book a pickup and follow it from here.',
                action: 'Schedule a pickup',
                onAction: () => context.push('/pickup'),
              ),
            ];
          }
          final active = shipments.where((s) => !s.status.isClosed).toList();
          final past = shipments.where((s) => s.status.isClosed).toList();
          return [
            for (final (title, group) in [
              ('On the move', active),
              ('Past', past),
            ])
              if (group.isNotEmpty) ...[
                SectionTitle(title),
                for (final shipment in group)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: ShipmentCard(shipment),
                  ),
              ],
          ];
        },
      );
}

Tone appointmentTone(String status) => switch (status) {
      'confirmed' || 'completed' => Tone.good,
      'cancelled' => Tone.bad,
      'pending' => Tone.warn,
      _ => Tone.neutral,
    };

class AppointmentCard extends StatelessWidget {
  const AppointmentCard(this.appointment, {super.key, this.showCustomer = false});

  final Appointment appointment;
  final bool showCustomer;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 56,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.navy50,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                children: [
                  Text('${appointment.date?.day ?? '–'}',
                      style: AppText.display(22)),
                  Text(
                      appointment.date == null
                          ? ''
                          : Fmt.day(appointment.date).split(' ')[1],
                      style: AppText.body(12, color: AppColors.textSoft)),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(StoreService.titleFor(appointment.serviceType),
                      style: AppText.body(15.5, weight: FontWeight.w700)),
                  Text(
                      '${Fmt.day(appointment.date).split(',').first}, ${appointment.slot.replaceFirst(RegExp('^0'), '')}',
                      style: AppText.body(14, color: AppColors.textSoft)),
                  if (showCustomer)
                    Text(
                        [appointment.customerName, appointment.customerPhone]
                            .where((part) => part.isNotEmpty)
                            .join('\n'),
                        style: AppText.body(14, color: AppColors.textSoft)),
                  if (appointment.notes.isNotEmpty)
                    Text(appointment.notes,
                        style:
                            AppText.body(13.5, color: AppColors.textFaint)),
                  const SizedBox(height: 8),
                  Pill(Fmt.capital(appointment.status.replaceAll('_', ' ')),
                      tone: appointmentTone(appointment.status)),
                ],
              ),
            ),
            if (showCustomer && appointment.customerPhone.isNotEmpty)
              IconButton(
                tooltip: 'Call ${appointment.customerName}',
                onPressed: () =>
                    openLink(context, phoneLink(appointment.customerPhone)),
                icon: const Icon(Icons.call_outlined,
                    color: AppColors.navy600),
              ),
          ],
        ),
      );
}

class AppointmentsScreen extends StatelessWidget {
  const AppointmentsScreen({super.key});

  @override
  Widget build(BuildContext context) => DataPage(
        title: 'Appointments',
        provider: appointmentsProvider,
        builder: (context, items) => items.isEmpty
            ? [
                EmptyState(
                  icon: Icons.event_outlined,
                  title: 'No visits booked',
                  message:
                      'Reserve a time for notary, fingerprints, photos and more.',
                  action: 'Book a visit',
                  onAction: () => context.push('/visit'),
                ),
              ]
            : [
                for (final item in items)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppointmentCard(item),
                  ),
                OutlinedButton(
                  onPressed: () => context.push('/visit'),
                  child: const Text('Book another visit'),
                ),
              ],
      );
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context) => DataPage(
        title: 'Notifications',
        provider: notificationsProvider,
        builder: (context, items) => items.isEmpty
            ? const [
                EmptyState(
                  icon: Icons.notifications_none_rounded,
                  title: 'All quiet',
                  message: 'Shipment updates will show up here.',
                ),
              ]
            : [NotificationList(items)],
      );
}

class NotificationList extends StatelessWidget {
  const NotificationList(this.items, {super.key});

  final List<NotificationItem> items;

  @override
  Widget build(BuildContext context) => GroupCard(children: [
        for (final item in items)
          Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Text(item.title,
                          style: AppText.body(15, weight: FontWeight.w700)),
                    ),
                    const SizedBox(width: 10),
                    Text(Fmt.ago(item.at),
                        style: AppText.body(13, color: AppColors.textFaint)),
                  ],
                ),
                Text(item.body,
                    style: AppText.body(14, color: AppColors.textSoft)),
              ],
            ),
          ),
      ]);
}

class BillsScreen extends StatelessWidget {
  const BillsScreen({super.key});

  @override
  Widget build(BuildContext context) => DataPage(
        title: 'Bills',
        provider: shipmentsProvider,
        builder: (context, shipments) {
          final billed = shipments
              .where((s) => s.status.name != 'cancelled')
              .toList();
          if (billed.isEmpty) {
            return const [
              EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'Nothing to pay',
                message: 'Payment status for your shipments shows up here.',
              ),
            ];
          }
          return [
            const Notice(
              'Pay by cash or card at our counter, or call to settle a balance. Have your tracking number ready.',
              icon: Icons.payments_outlined,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => openLink(context, Store.phoneUri),
                    child: const Text('Call'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => openLink(context, Store.mapsUri),
                    child: const Text('Directions'),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            GroupCard(children: [
              for (final shipment in billed)
                InkWell(
                  onTap: () =>
                      context.push('/shipment/${shipment.trackingId}'),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('To ${shipment.receiver.name}',
                                  style: AppText.body(15,
                                      weight: FontWeight.w700)),
                              Text(Fmt.tracking(shipment.trackingId),
                                  style: AppText.code(12,
                                      color: AppColors.textFaint)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        switch (shipment.paymentStatus) {
                          'paid' => const Pill('Paid', tone: Tone.good),
                          'partial' =>
                            const Pill('Part paid', tone: Tone.warn),
                          'pending' =>
                            const Pill('Processing', tone: Tone.neutral),
                          _ => const Pill('Unpaid', tone: Tone.warn),
                        },
                      ],
                    ),
                  ),
                ),
            ]),
          ];
        },
      );
}

class MailboxScreen extends ConsumerStatefulWidget {
  const MailboxScreen({super.key});

  @override
  ConsumerState<MailboxScreen> createState() => _MailboxScreenState();
}

class _MailboxScreenState extends ConsumerState<MailboxScreen> {
  final _form = GlobalKey<FormState>();
  final _company = TextEditingController();
  String _plan = 'personal';
  bool _busy = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _company.dispose();
    super.dispose();
  }

  Future<void> _request() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(logisticsApiProvider).requestMailbox(
          _plan, _plan == 'personal' ? '' : _company.text.trim());
      ref.invalidate(profileProvider);
      if (mounted) setState(() => _sent = true);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => DataPage<CustomerProfile?>(
        title: 'Mailbox',
        provider: profileProvider,
        builder: (context, profile) {
          final mailboxes = profile?.mailboxes ?? const <Mailbox>[];
          return [
            for (final mailbox in mailboxes)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: MailboxCard(mailbox),
              ),
            if (_sent)
              const Notice(
                'Request sent. We’ll contact you to finish setup.',
                tone: Tone.good,
              )
            else ...[
              SectionTitle(mailboxes.isEmpty
                  ? 'Request a mailbox'
                  : 'Request another mailbox'),
              for (final plan in mailboxPlans)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: ChoiceTile(
                    selected: plan.id == _plan,
                    onTap: () => setState(() => _plan = plan.id),
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(plan.title,
                            style:
                                AppText.body(15.5, weight: FontWeight.w700)),
                        Text(plan.pitch,
                            style: AppText.body(13.5,
                                color: AppColors.textSoft)),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              Form(
                key: _form,
                child: _plan == 'personal'
                    ? const SizedBox.shrink()
                    : Field('Company name',
                        controller: _company,
                        capitalize: TextCapitalization.words,
                        autofill: AutofillHints.organizationName,
                        action: TextInputAction.done),
              ),
              if (_error != null) ...[
                Notice(_error!, tone: Tone.bad),
                const SizedBox(height: 12),
              ],
              BusyButton(
                  label: 'Send request', busy: _busy, onPressed: _request),
            ],
          ];
        },
      );
}

class MailboxCard extends StatelessWidget {
  const MailboxCard(this.mailbox, {super.key});

  final Mailbox mailbox;

  @override
  Widget build(BuildContext context) {
    if (!mailbox.isActive) {
      return AppCard(
        child: Row(
          children: [
            const IconTile(Icons.markunread_mailbox_outlined),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${Fmt.capital(mailbox.plan)} mailbox',
                      style: AppText.body(15.5, weight: FontWeight.w700)),
                  Text(mailbox.number,
                      style: AppText.body(13, color: AppColors.textFaint)),
                ],
              ),
            ),
            Pill(mailbox.status == 'pending' ? 'In review' : 'Suspended',
                tone: mailbox.status == 'pending' ? Tone.warn : Tone.bad),
          ],
        ),
      );
    }
    final waiting = mailbox.packagesHeld;
    return AppCard(
      color: AppColors.navy,
      borderColor: AppColors.navy,
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
              '${Fmt.capital(mailbox.plan)} mailbox'
              '${mailbox.company.isEmpty ? '' : ', ${mailbox.company}'}',
              style: AppText.body(14, color: AppColors.navy200)),
          Text(mailbox.number,
              style: AppText.display(36, color: Colors.white)),
          const SizedBox(height: 14),
          Text(
            waiting == 0
                ? 'Nothing waiting for you'
                : '$waiting ${waiting == 1 ? 'package' : 'packages'} ready to collect',
            style: AppText.body(16,
                color: waiting == 0 ? AppColors.navy200 : Colors.white,
                weight: FontWeight.w700),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Divider(color: Color(0x33FFFFFF)),
          ),
          Text('${Store.street}\n${Store.cityLine}',
              style: AppText.body(14, color: AppColors.navy200)),
          const SizedBox(height: 6),
          Text(
            [
              if (mailbox.renewal != null)
                'Renews ${Fmt.fullDate(mailbox.renewal)}',
              if (mailbox.keyFob.isNotEmpty) 'Key fob ${mailbox.keyFob}',
            ].join('. '),
            style: AppText.body(14, color: AppColors.navy200),
          ),
        ],
      ),
    );
  }
}
