import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/business.dart';
import '../../core/format.dart';
import '../../models/shipment.dart';
import '../../services/auth_service.dart';
import '../../services/location.dart';
import '../../services/logistics_api.dart';
import '../../widgets/shipment_widgets.dart';
import '../../widgets/ui.dart';

class _AddressInputs {
  final name = TextEditingController();
  final phone = TextEditingController();
  final email = TextEditingController();
  final street = TextEditingController();
  final suite = TextEditingController();
  final city = TextEditingController();
  final zip = TextEditingController();

  List<TextEditingController> get all =>
      [name, phone, email, street, suite, city, zip];

  Address toAddress() => Address(
        name: name.text.trim(),
        phone: phone.text.trim(),
        email: email.text.trim(),
        street: street.text.trim(),
        suite: suite.text.trim(),
        city: city.text.trim(),
        state: 'GA',
        postalCode: zip.text.trim(),
        country: 'USA',
      );
}

class _Size {
  const _Size(this.label, this.example, this.icon, this.length, this.width,
      this.height, this.weight);

  final String label;
  final String example;
  final IconData icon;
  final int length;
  final int width;
  final int height;
  final int weight;
}

const _sizes = [
  _Size('Small', 'Shoebox', Icons.mail_outline_rounded, 10, 8, 5, 4),
  _Size('Medium', 'Microwave', Icons.inventory_2_outlined, 14, 10, 8, 12),
  _Size('Large', 'Suitcase', Icons.luggage_outlined, 22, 16, 12, 40),
  _Size('Freight', 'Pallet', Icons.pallet, 40, 30, 24, 120),
];

const _titles = [
  'Where do we collect?',
  'Where is it going?',
  'What and when?',
  'Check and book',
];

class PickupScreen extends ConsumerStatefulWidget {
  const PickupScreen({super.key});

  @override
  ConsumerState<PickupScreen> createState() => _PickupScreenState();
}

class _PickupScreenState extends ConsumerState<PickupScreen> {
  final _forms = List.generate(4, (_) => GlobalKey<FormState>());
  final _scroll = ScrollController();
  final _from = _AddressInputs();
  final _to = _AddressInputs();
  final _length = TextEditingController();
  final _width = TextEditingController();
  final _height = TextEditingController();
  final _weight = TextEditingController();

  int _step = 0;
  int _quantity = 1;
  int _miles = 15;
  String _milesFor = '';
  Address? _saved;
  List<double>? _livePoint;
  bool _locating = false;
  late final DateTime _now = AtlantaTime.now();
  late final List<DateTime> _days = [
    for (var i = 0; i < 15; i++)
      DateTime.utc(_now.year, _now.month, _now.day + i),
  ].where((day) => PickupHours.windows(day, _now).isNotEmpty).toList();
  late DateTime _day = _days.first;
  late PickupWindow _window = PickupHours.windows(_day, _now).first;
  String? _error;
  bool _busy = false;
  String? _bookedId;

  @override
  void initState() {
    super.initState();
    _applySize(_sizes[1]);
    ref.read(profileProvider.future).then((profile) {
      if (!mounted || profile == null) return;
      final address = profile.address;
      setState(() {
        void fill(TextEditingController field, String value) {
          if (field.text.isEmpty) field.text = value;
        }

        fill(_from.name, profile.name);
        fill(_from.phone, profile.phone);
        fill(_from.email, profile.email);
        // Courier pickup only runs in Georgia.
        if (const {'GA', 'GEORGIA'}.contains(address.state.toUpperCase()) &&
            _from.street.text.isEmpty) {
          _saved = address;
          _from.street.text = address.street;
          _from.suite.text = address.suite;
          _from.city.text = address.city;
          _from.zip.text = address.postalCode;
        }
      });
    }, onError: (_) {});
  }

  @override
  void dispose() {
    _scroll.dispose();
    for (final controller in [
      ..._from.all,
      ..._to.all,
      _length,
      _width,
      _height,
      _weight,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void _applySize(_Size size) {
    _length.text = '${size.length}';
    _width.text = '${size.width}';
    _height.text = '${size.height}';
    _weight.text = '${size.weight}';
  }

  double _number(TextEditingController field) =>
      double.tryParse(field.text) ?? 0;

  PickupEstimate get _estimate => PickupEstimate.of(
        length: _number(_length),
        width: _number(_width),
        height: _number(_height),
        weightLbs: _number(_weight),
        miles: _miles,
      );

  void _goTo(int step) {
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _step = step;
      _error = null;
    });
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  void _next() {
    if (!_forms[_step].currentState!.validate()) {
      setState(() => _error = 'Check the highlighted details.');
      return;
    }
    if (_step == 1) {
      // Suggest a distance once per pair of cities; the slider stays editable.
      final pair = '${_from.city.text}>${_to.city.text}'.toLowerCase();
      if (pair != _milesFor) {
        _milesFor = pair;
        _miles =
            GeorgiaCities.miles(_from.city.text, _to.city.text) ?? _miles;
      }
    }
    _step == 3 ? _book() : _goTo(_step + 1);
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    try {
      final point = await currentPoint();
      if (mounted) setState(() => _livePoint = point);
    } on LocationException catch (error) {
      if (mounted) showMessage(context, error.message);
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  List<double> get _pickupPoint {
    if (_livePoint != null) return _livePoint!;
    final saved = _saved;
    final unchanged = saved != null &&
        saved.street == _from.street.text.trim() &&
        saved.postalCode == _from.zip.text.trim();
    return (unchanged ? saved.point : null) ??
        GeorgiaCities.find(_from.city.text) ??
        GeorgiaCities.atlanta;
  }

  Future<void> _book() async {
    final start = _window.startOn(_day);
    if (!start.isAfter(AtlantaTime.now())) {
      setState(() =>
          _error = 'That pickup window has started. Choose a later one.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    Json point(List<double> coordinates) =>
        {'type': 'Point', 'coordinates': coordinates};
    final from = _from.toAddress();
    final to = _to.toAddress();
    try {
      final id = await ref.read(logisticsApiProvider).bookPickup({
        'sender': from.toJson(),
        'receiver': {
          ...to.toJson(),
          if (to.phone.isEmpty) 'phone': from.phone,
        },
        'package': {
          'length': _number(_length),
          'width': _number(_width),
          'height': _number(_height),
          'quantity': _quantity,
          'weight': _number(_weight) * poundsToKg,
          'unit': 'in',
          'fragile': false,
        },
        'deliveryOption': 'standard',
        'transport': 'road',
        'carrier': 'jb_freight',
        'pickupLocation': point(_pickupPoint),
        'deliveryLocation':
            point(GeorgiaCities.find(to.city) ?? GeorgiaCities.atlanta),
        'appointmentWindow': {
          'start': AtlantaTime.toInstant(start).toIso8601String(),
          'end':
              AtlantaTime.toInstant(_window.endOn(_day)).toIso8601String(),
          'slot': _window.slot,
        },
      });
      ref.invalidate(shipmentsProvider);
      HapticFeedback.mediumImpact();
      if (mounted) setState(() => _bookedId = id);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_bookedId != null) {
      return _Booked(
        trackingId: _bookedId!,
        from: _from.toAddress(),
        to: _to.toAddress(),
        window: '${Fmt.day(_day)}, ${_window.hours}',
        estimate: _estimate,
        signedIn: ref.watch(authProvider).isCustomer,
      );
    }

    return PopScope(
      canPop: _step == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !_busy) _goTo(_step - 1);
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Schedule a pickup'),
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(18),
            child: Centered(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Semantics(
                  label: 'Step ${_step + 1} of 4',
                  child: Row(
                    children: [
                      for (var i = 0; i < 4; i++)
                        Expanded(
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            height: 5,
                            margin: EdgeInsets.only(right: i < 3 ? 6 : 0),
                            decoration: BoxDecoration(
                              color: i <= _step
                                  ? AppColors.red
                                  : AppColors.navy100,
                              borderRadius: BorderRadius.circular(9),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        body: Form(
          key: _forms[_step],
          child: SingleChildScrollView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
            child: Centered(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(_titles[_step], style: AppText.display(28)),
                  ),
                  const SizedBox(height: 18),
                  ...switch (_step) {
                    0 => _fromStep(),
                    1 => _toStep(),
                    2 => _packageStep(),
                    _ => _reviewStep(),
                  },
                  if (_error != null) ...[
                    const SizedBox(height: 4),
                    Notice(_error!, tone: Tone.bad),
                  ],
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: _BottomBar(
          estimate: _step >= 2 ? _estimate : null,
          label: _step == 3 ? 'Book pickup' : 'Continue',
          busy: _busy,
          onPressed: _next,
        ),
      ),
    );
  }

  List<Widget> _addressFields(_AddressInputs inputs) => [
        Field('Street address',
            controller: inputs.street,
            hint: '3500 Lenox Rd NE',
            keyboard: TextInputType.streetAddress,
            capitalize: TextCapitalization.words,
            autofill: AutofillHints.streetAddressLine1),
        Field('Apartment, suite or floor',
            controller: inputs.suite,
            optional: true,
            capitalize: TextCapitalization.words,
            autofill: AutofillHints.streetAddressLine2),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: Field('City',
                  controller: inputs.city,
                  hint: 'Atlanta',
                  capitalize: TextCapitalization.words,
                  autofill: AutofillHints.addressCity),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: Field('ZIP code',
                  controller: inputs.zip,
                  hint: '30326',
                  keyboard: TextInputType.number,
                  autofill: AutofillHints.postalCode,
                  validator: Validate.zip),
            ),
          ],
        ),
      ];

  List<Widget> _fromStep() => [
        const Notice('We collect and deliver anywhere in Georgia.',
            icon: Icons.location_on_outlined),
        const SizedBox(height: 18),
        Field('Your name',
            controller: _from.name,
            keyboard: TextInputType.name,
            capitalize: TextCapitalization.words,
            autofill: AutofillHints.name),
        Field('Phone',
            controller: _from.phone,
            hint: '(404) 555-0123',
            keyboard: TextInputType.phone,
            autofill: AutofillHints.telephoneNumber,
            validator: Validate.phone),
        Field('Email for your confirmation',
            controller: _from.email,
            optional: true,
            keyboard: TextInputType.emailAddress,
            autofill: AutofillHints.email,
            validator: (value) =>
                value.isEmpty ? null : Validate.email(value)),
        ..._addressFields(_from),
        AppCard(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _livePoint == null
                      ? 'At the pickup address now? Share your location so the rider finds you faster.'
                      : 'Exact pickup point saved.',
                  style: AppText.body(13.5, color: AppColors.textSoft),
                ),
              ),
              if (_livePoint == null)
                TextButton(
                  onPressed: _locating ? null : _locate,
                  child: Text(_locating ? 'Finding…' : 'Share'),
                )
              else
                TextButton(
                  onPressed: () => setState(() => _livePoint = null),
                  child: const Text('Remove'),
                ),
            ],
          ),
        ),
      ];

  List<Widget> _toStep() => [
        Field('Recipient name or business',
            controller: _to.name, capitalize: TextCapitalization.words),
        Field('Recipient phone',
            controller: _to.phone,
            optional: true,
            keyboard: TextInputType.phone,
            validator: (value) =>
                value.isEmpty ? null : Validate.phone(value)),
        ..._addressFields(_to),
      ];

  List<Widget> _packageStep() {
    final windows = PickupHours.windows(_day, _now);
    void refresh(String _) => setState(() {});
    final digits = [
      FilteringTextInputFormatter.allow(RegExp(r'^\d{0,4}\.?\d{0,1}')),
    ];
    Widget number(String label, TextEditingController controller) => Field(
          label,
          controller: controller,
          keyboard: const TextInputType.numberWithOptions(decimal: true),
          formatters: digits,
          validator: Validate.positive,
          onChanged: refresh,
        );
    bool matches(_Size size) =>
        _number(_length) == size.length &&
        _number(_width) == size.width &&
        _number(_height) == size.height;

    return [
      LayoutBuilder(
        builder: (context, box) => Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            for (final size in _sizes)
              ChoiceTile(
                width: (box.maxWidth - 10) / 2,
                selected: matches(size),
                onTap: () => setState(() => _applySize(size)),
                child: Row(
                  children: [
                    Icon(size.icon, size: 24, color: AppColors.navy600),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(size.label,
                              style:
                                  AppText.body(15, weight: FontWeight.w700)),
                          Text(size.example,
                              style: AppText.body(12.5,
                                  color: AppColors.textFaint)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      const SizedBox(height: 18),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: number('Length, in', _length)),
          const SizedBox(width: 10),
          Expanded(child: number('Width, in', _width)),
          const SizedBox(width: 10),
          Expanded(child: number('Height, in', _height)),
        ],
      ),
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: number('Total weight, lb', _weight)),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Packages',
                  style: AppText.body(13.5, weight: FontWeight.w600)),
              const SizedBox(height: 7),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  border: Border.all(color: AppColors.line),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    IconButton(
                      tooltip: 'Fewer packages',
                      onPressed: _quantity > 1
                          ? () => setState(() => _quantity--)
                          : null,
                      icon: const Icon(Icons.remove_rounded),
                    ),
                    SizedBox(
                      width: 26,
                      child: Text('$_quantity',
                          textAlign: TextAlign.center,
                          style: AppText.body(16, weight: FontWeight.w700)),
                    ),
                    IconButton(
                      tooltip: 'More packages',
                      onPressed: _quantity < 99
                          ? () => setState(() => _quantity++)
                          : null,
                      icon: const Icon(Icons.add_rounded),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      const SizedBox(height: 4),
      const SectionTitle('Pickup day'),
      DayStrip(
        days: _days,
        selected: _day,
        onSelect: (day) => setState(() {
          _day = day;
          final open = PickupHours.windows(day, _now);
          if (!open.contains(_window)) _window = open.first;
        }),
      ),
      const SizedBox(height: 14),
      const SectionTitle('Pickup window'),
      for (final window in windows)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: ChoiceTile(
            selected: window == _window,
            onTap: () => setState(() => _window = window),
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(window.label,
                      style: AppText.body(15, weight: FontWeight.w700)),
                ),
                Text(window.hours,
                    style: AppText.body(14, color: AppColors.textSoft)),
              ],
            ),
          ),
        ),
      const SizedBox(height: 12),
      SectionTitle('About $_miles miles'),
      Text(
        'From ${_from.city.text.trim()} to ${_to.city.text.trim()}. Adjust it if you know the driving distance.',
        style: AppText.body(13.5, color: AppColors.textSoft),
      ),
      Slider(
        value: _miles.toDouble().clamp(1, 500),
        min: 1,
        max: 500,
        activeColor: AppColors.navy600,
        inactiveColor: AppColors.navy100,
        label: '$_miles miles',
        semanticFormatterCallback: (value) => '${value.round()} miles',
        onChanged: (value) => setState(() => _miles = value.round()),
      ),
    ];
  }

  List<Widget> _reviewStep() {
    final estimate = _estimate;
    Widget party(String label, Address address, int step) => Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(label,
                        style: AppText.body(13, color: AppColors.textFaint)),
                    Text(address.name,
                        style: AppText.body(15, weight: FontWeight.w700)),
                    Text(address.oneLine,
                        style:
                            AppText.body(13.5, color: AppColors.textSoft)),
                  ],
                ),
              ),
              TextButton(
                  onPressed: _busy ? null : () => _goTo(step),
                  child: const Text('Edit')),
            ],
          ),
        );

    return [
      GroupCard(children: [
        party('Collect from', _from.toAddress(), 0),
        party('Deliver to', _to.toAddress(), 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 8, 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Pickup',
                        style: AppText.body(13, color: AppColors.textFaint)),
                    Text('${Fmt.day(_day)}, ${_window.hours}',
                        style: AppText.body(15, weight: FontWeight.w700)),
                    Text(
                        '$_quantity ${_quantity == 1 ? 'package' : 'packages'}, '
                        '${_length.text} × ${_width.text} × ${_height.text} in, '
                        '${_weight.text} lb',
                        style:
                            AppText.body(13.5, color: AppColors.textSoft)),
                  ],
                ),
              ),
              TextButton(
                  onPressed: _busy ? null : () => _goTo(2),
                  child: const Text('Edit')),
            ],
          ),
        ),
      ]),
      const SizedBox(height: 14),
      AppCard(
        child: Column(
          children: [
            DetailRow('${estimate.tier} package', Fmt.money(estimate.baseRate)),
            const SizedBox(height: 10),
            DetailRow('${estimate.miles} miles at \$1.75',
                Fmt.money(estimate.mileageCost)),
            const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider()),
            DetailRow('Estimated total', Fmt.money(estimate.total),
                strong: true),
            const SizedBox(height: 10),
            DetailRow('50% deposit', Fmt.money(estimate.deposit)),
            const SizedBox(height: 10),
            DetailRow('Due on collection or arrival',
                Fmt.money(estimate.balance)),
          ],
        ),
      ),
      const SizedBox(height: 14),
      const Notice(
        'Nothing is charged in the app. Pay the deposit at our counter, or call us to arrange it.',
        icon: Icons.payments_outlined,
      ),
      const SizedBox(height: 14),
    ];
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({
    required this.estimate,
    required this.label,
    required this.busy,
    required this.onPressed,
  });

  final PickupEstimate? estimate;
  final String label;
  final bool busy;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Padding(
        // Keeps the button above the keyboard.
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(top: BorderSide(color: AppColors.line)),
          ),
          child: SafeArea(
            top: false,
            child: Center(
              heightFactor: 1,
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: contentWidth),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                  child: Row(
                    children: [
                      if (estimate != null) ...[
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text('Estimate',
                                  style: AppText.body(12.5,
                                      color: AppColors.textFaint)),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(Fmt.money(estimate!.total),
                                    style: AppText.display(24)),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                      ],
                      Expanded(
                        flex: estimate == null ? 1 : 2,
                        child: BusyButton(
                            label: label, busy: busy, onPressed: onPressed),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

class _Booked extends StatelessWidget {
  const _Booked({
    required this.trackingId,
    required this.from,
    required this.to,
    required this.window,
    required this.estimate,
    required this.signedIn,
  });

  final String trackingId;
  final Address from;
  final Address to;
  final String window;
  final PickupEstimate estimate;
  final bool signedIn;

  @override
  Widget build(BuildContext context) => AnnotatedRegion<SystemUiOverlayStyle>(
        value: AppTheme.lightStatusBar,
        child: Scaffold(
          backgroundColor: AppColors.navy,
          body: SafeArea(
            child: PageBody(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 28),
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Pickup booked',
                        style: AppText.display(34, color: Colors.white)),
                    const SizedBox(height: 6),
                    Text(
                      'We’re finding a rider. Show this label when they arrive.',
                      style: AppText.body(15.5, color: AppColors.navy200),
                    ),
                    const SizedBox(height: 22),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: MediaQuery.disableAnimationsOf(context)
                          ? Duration.zero
                          : const Duration(milliseconds: 520),
                      curve: Curves.easeOutCubic,
                      builder: (context, value, child) => Opacity(
                        opacity: value,
                        child: Transform.translate(
                            offset: Offset(0, 36 * (1 - value)),
                            child: child),
                      ),
                      child: ShippingLabel(
                        trackingId: trackingId,
                        from: from,
                        to: to,
                        rows: [
                          ('Pickup', window),
                          ('Estimate', Fmt.money(estimate.total)),
                          ('Deposit at counter', Fmt.money(estimate.deposit)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton(
                      onPressed: () {
                        final router = GoRouter.of(context)..go('/home');
                        router.push('/shipment/$trackingId');
                      },
                      child: const Text('Track this shipment'),
                    ),
                    const SizedBox(height: 6),
                    TextButton(
                      style: TextButton.styleFrom(
                          foregroundColor: Colors.white),
                      onPressed: () => context.go('/home'),
                      child: const Text('Back to home'),
                    ),
                    if (!signedIn)
                      Text(
                        'Save the tracking number. Bookings made without an account don’t appear under your shipments.',
                        textAlign: TextAlign.center,
                        style: AppText.body(13.5, color: AppColors.navy200),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
}
