import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/format.dart';
import '../../models/records.dart';
import '../../services/location.dart';
import '../../services/logistics_api.dart';
import '../../widgets/ui.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(profileProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('Your profile')),
      body: PageBody(children: [
        AsyncView(
          value: value,
          onRetry: () => ref.invalidate(profileProvider),
          builder: (profile) =>
              profile == null ? const SizedBox.shrink() : _Editor(profile),
        ),
      ]),
    );
  }
}

class _Editor extends ConsumerStatefulWidget {
  const _Editor(this.profile);

  final CustomerProfile profile;

  @override
  ConsumerState<_Editor> createState() => _EditorState();
}

class _EditorState extends ConsumerState<_Editor> {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.profile.name);
  late final _phone = TextEditingController(text: widget.profile.phone);
  late final _street =
      TextEditingController(text: widget.profile.address.street);
  late final _suite =
      TextEditingController(text: widget.profile.address.suite);
  late final _city = TextEditingController(text: widget.profile.address.city);
  late final _state = TextEditingController(
      text: widget.profile.address.state.isEmpty
          ? 'GA'
          : widget.profile.address.state);
  late final _zip =
      TextEditingController(text: widget.profile.address.postalCode);
  late List<double>? _point = widget.profile.address.point;
  bool _busy = false;
  bool _locating = false;
  String? _error;

  @override
  void dispose() {
    for (final controller in [
      _name, _phone, _street, _suite, _city, _state, _zip, //
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      final point = await currentPoint();
      if (mounted) setState(() => _point = point);
    } on LocationException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      setState(() => _error = 'Check the highlighted details.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final saved = widget.profile.address;
    // A location pinned at the old address is wrong for a new one.
    final moved = saved.street != _street.text.trim() ||
        saved.postalCode != _zip.text.trim();
    final point =
        moved && identical(_point, saved.point) ? null : _point;
    try {
      await ref.read(logisticsApiProvider).saveProfile({
        'name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'address': {
          'street': _street.text.trim(),
          if (_suite.text.trim().isNotEmpty) 'suite': _suite.text.trim(),
          'city': _city.text.trim(),
          'state': _state.text.trim(),
          'postalCode': _zip.text.trim(),
          'country': saved.country.isEmpty ? 'USA' : saved.country,
        },
        if (point != null)
          'location': {'type': 'Point', 'coordinates': point},
      });
      ref.invalidate(profileProvider);
      if (mounted) {
        showMessage(context, 'Profile saved. New bookings will use it.');
      }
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
          children: [
            Field('Full name',
                controller: _name,
                keyboard: TextInputType.name,
                capitalize: TextCapitalization.words,
                autofill: AutofillHints.name),
            Field('Phone',
                controller: _phone,
                keyboard: TextInputType.phone,
                autofill: AutofillHints.telephoneNumber,
                validator: Validate.phone),
            const SectionTitle('Default pickup address'),
            Field('Street address',
                controller: _street,
                keyboard: TextInputType.streetAddress,
                capitalize: TextCapitalization.words,
                autofill: AutofillHints.streetAddressLine1),
            Field('Apartment, suite or unit',
                controller: _suite,
                optional: true,
                autofill: AutofillHints.streetAddressLine2),
            Field('City',
                controller: _city,
                capitalize: TextCapitalization.words,
                autofill: AutofillHints.addressCity),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Field('State',
                      controller: _state,
                      capitalize: TextCapitalization.characters,
                      autofill: AutofillHints.addressState),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Field('ZIP code',
                      controller: _zip,
                      keyboard: TextInputType.number,
                      autofill: AutofillHints.postalCode,
                      action: TextInputAction.done),
                ),
              ],
            ),
            AppCard(
              padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      _point == null
                          ? 'Pin the exact spot while you’re there.'
                          : 'Exact pickup point saved.',
                      style: AppText.body(14, color: AppColors.textSoft),
                    ),
                  ),
                  TextButton(
                    onPressed: _locating ? null : _locate,
                    child: Text(_locating
                        ? 'Finding…'
                        : _point == null
                            ? 'Pin location'
                            : 'Update'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (_error != null) ...[
              Notice(_error!, tone: Tone.bad),
              const SizedBox(height: 12),
            ],
            BusyButton(label: 'Save profile', busy: _busy, onPressed: _save),
            if (widget.profile.activities.isNotEmpty) ...[
              const SizedBox(height: 24),
              const SectionTitle('Recent activity'),
              GroupCard(children: [
                for (final activity in widget.profile.activities.take(8))
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 18, vertical: 13),
                    child: Row(
                      children: [
                        Expanded(
                            child: Text(activity.description,
                                style: AppText.body(14))),
                        const SizedBox(width: 12),
                        Text(Fmt.ago(activity.at),
                            style: AppText.body(13,
                                color: AppColors.textFaint)),
                      ],
                    ),
                  ),
              ]),
            ],
          ],
        ),
      );
}
