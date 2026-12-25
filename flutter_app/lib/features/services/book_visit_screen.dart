import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/business.dart';
import '../../core/format.dart';
import '../../core/services_catalog.dart';
import '../../models/records.dart';
import '../../services/auth_service.dart';
import '../../services/logistics_api.dart';
import '../../widgets/ui.dart';

class BookVisitScreen extends ConsumerStatefulWidget {
  const BookVisitScreen({super.key, this.serviceId});

  final String? serviceId;

  @override
  ConsumerState<BookVisitScreen> createState() => _BookVisitScreenState();
}

class _BookVisitScreenState extends ConsumerState<BookVisitScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _notes = TextEditingController();

  late StoreService _service = StoreService.byId(widget.serviceId);
  late final DateTime _now = AtlantaTime.now();
  late final List<DateTime> _days = [
    for (var i = 0; i < 21; i++)
      DateTime.utc(_now.year, _now.month, _now.day + i),
  ].where((day) => _slotsOn(day).isNotEmpty).toList();
  late DateTime _day = _days.first;
  String? _slot;
  String? _error;
  bool _busy = false;
  Appointment? _booked;

  List<String> _slotsOn(DateTime day) => [
        for (final slot in appointmentSlots)
          if (slotOn(day, slot).isAfter(_now)) slot,
      ];

  @override
  void initState() {
    super.initState();
    final user = ref.read(authProvider).user;
    if (user != null) {
      _name.text = user.name;
      _email.text = user.email;
      _phone.text = user.phone ?? '';
    }
    ref.read(profileProvider.future).then((profile) {
      if (!mounted || profile == null) return;
      if (_phone.text.isEmpty) _phone.text = profile.phone;
    }, onError: (_) {});
  }

  @override
  void dispose() {
    for (final controller in [_name, _email, _phone, _notes]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    final valid = _form.currentState!.validate();
    if (_slot == null || !valid) {
      setState(() => _error = _slot == null
          ? 'Choose a time for your visit.'
          : 'Check the highlighted details.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final notes = _notes.text.trim();
      final booked = await ref.read(logisticsApiProvider).bookAppointment({
        'serviceType': _service.id,
        'appointmentDate': Fmt.isoDay(_day),
        'timeSlot': _slot,
        'customerName': _name.text.trim(),
        'customerEmail': _email.text.trim(),
        'customerPhone': _phone.text.trim(),
        if (notes.isNotEmpty) 'notes': '${_service.detailLabel}: $notes',
      });
      ref.invalidate(appointmentsProvider);
      if (mounted) setState(() => _booked = booked);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pickService() async {
    final picked = await showModalBottomSheet<StoreService>(
      context: context,
      isScrollControlled: true,
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.7,
        maxChildSize: 0.92,
        builder: (context, controller) => ListView(
          controller: controller,
          padding: const EdgeInsets.only(bottom: 24),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: Text('Choose a service', style: AppText.display(22)),
            ),
            for (final service in storeServices)
              MenuRow(
                icon: service.icon,
                title: service.title,
                subtitle: '${service.price}, about ${service.duration}',
                trailing: service.id == _service.id
                    ? const Icon(Icons.check_circle_rounded,
                        color: AppColors.navy600)
                    : const SizedBox.shrink(),
                onTap: () => Navigator.pop(context, service),
              ),
          ],
        ),
      ),
    );
    if (picked != null) setState(() => _service = picked);
  }

  @override
  Widget build(BuildContext context) {
    if (_booked != null) return _Confirmed(_booked!, _service);
    final signedIn = ref.watch(authProvider).isCustomer;
    final slots = _slotsOn(_day);

    return Scaffold(
      appBar: AppBar(title: const Text('Book a visit')),
      body: Form(
        key: _form,
        child: PageBody(children: [
          AppCard(
            onTap: _pickService,
            child: Row(
              children: [
                IconTile(_service.icon, size: 50),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(_service.title,
                          style: AppText.display(18, weight: FontWeight.w600)),
                      Text('${_service.price}, about ${_service.duration}',
                          style:
                              AppText.body(13.5, color: AppColors.textSoft)),
                    ],
                  ),
                ),
                Text('Change',
                    style: AppText.body(14,
                        color: AppColors.navy600, weight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Notice(_service.bring, icon: Icons.badge_outlined),
          const SizedBox(height: 14),
          const SectionTitle('Pick a day'),
          DayStrip(
            days: _days,
            selected: _day,
            onSelect: (day) => setState(() {
              _day = day;
              if (!_slotsOn(day).contains(_slot)) _slot = null;
            }),
          ),
          const SizedBox(height: 14),
          const SectionTitle('Pick a time'),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final slot in slots)
                ChoiceTile(
                  selected: slot == _slot,
                  onTap: () => setState(() {
                    _slot = slot;
                    _error = null;
                  }),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                  child: Text(
                      slot.startsWith('0') ? slot.substring(1) : slot,
                      style: AppText.body(14.5, weight: FontWeight.w600)),
                ),
            ],
          ),
          const SizedBox(height: 14),
          const SectionTitle('Your details'),
          Field('Full name',
              controller: _name,
              enabled: !signedIn,
              keyboard: TextInputType.name,
              capitalize: TextCapitalization.words,
              autofill: AutofillHints.name),
          Field('Email',
              controller: _email,
              enabled: !signedIn,
              keyboard: TextInputType.emailAddress,
              autofill: AutofillHints.email,
              validator: Validate.email),
          Field('Phone',
              controller: _phone,
              keyboard: TextInputType.phone,
              autofill: AutofillHints.telephoneNumber,
              validator: Validate.phone),
          Field(_service.detailLabel,
              controller: _notes,
              hint: _service.detailHint,
              optional: true,
              capitalize: TextCapitalization.sentences,
              action: TextInputAction.done),
          if (_error != null) ...[
            Notice(_error!, tone: Tone.bad),
            const SizedBox(height: 14),
          ],
          SizedBox(
            width: double.infinity,
            child: BusyButton(
              label: _slot == null
                  ? 'Book visit'
                  : 'Book ${Fmt.day(_day)}, ${_slot!.replaceFirst(RegExp('^0'), '')}',
              busy: _busy,
              onPressed: _submit,
            ),
          ),
        ]),
      ),
    );
  }
}

class _Confirmed extends StatelessWidget {
  const _Confirmed(this.appointment, this.service);

  final Appointment appointment;
  final StoreService service;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: PageBody(children: [
          const IconTile(Icons.check_rounded,
              size: 64,
              color: AppColors.green,
              background: AppColors.green50),
          const SizedBox(height: 18),
          Text('You’re booked in', style: AppText.display(30)),
          const SizedBox(height: 6),
          Text(
            '${service.title} on ${Fmt.day(appointment.date)} at '
            '${appointment.slot.replaceFirst(RegExp('^0'), '')}.',
            style: AppText.body(16, color: AppColors.textSoft),
          ),
          const SizedBox(height: 20),
          Notice(service.bring, icon: Icons.badge_outlined),
          const SizedBox(height: 12),
          GroupCard(children: [
            MenuRow(
              icon: Icons.storefront_outlined,
              title: Store.street,
              subtitle: Store.cityLine,
              onTap: () => openLink(context, Store.mapsUri),
            ),
            MenuRow(
              icon: Icons.call_outlined,
              title: 'Need to change it? Call us',
              subtitle: Store.phoneDisplay,
              onTap: () => openLink(context, Store.phoneUri),
            ),
          ]),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => context.go('/home'),
              child: const Text('Done'),
            ),
          ),
        ]),
      );
}
