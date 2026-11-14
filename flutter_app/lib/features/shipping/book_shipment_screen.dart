import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../services/logistics_api.dart';

class BookShipmentScreen extends ConsumerStatefulWidget {
  const BookShipmentScreen({super.key});

  @override
  ConsumerState<BookShipmentScreen> createState() => _BookShipmentScreenState();
}

class _BookShipmentScreenState extends ConsumerState<BookShipmentScreen> {
  final _sender = TextEditingController(text: 'Ayobami Oketona');
  final _receiver = TextEditingController();
  final _from = TextEditingController(text: 'Atlanta, GA');
  final _to = TextEditingController();
  final _weight = TextEditingController(text: '4');
  final _phone = TextEditingController();
  int _step = 0;
  bool _loading = false;
  String? _error;
  List<Map<String, dynamic>> _quotes = [];
  Map<String, dynamic>? _selectedQuote;
  String _deliveryOption = 'standard';
  String _transport = 'road';
  String _paymentMethod = 'pay_on_dropoff';
  bool _paymentConfirmed = false;
  Map<String, dynamic>? _result;

  Future<void> _continue() async {
    if (_step == 0 && (_sender.text.isEmpty || _from.text.isEmpty)) {
      setState(() => _error = 'Enter pickup details.');
      return;
    }
    if (_step == 1 && (_receiver.text.isEmpty || _to.text.isEmpty)) {
      setState(() => _error = 'Enter destination details.');
      return;
    }
    if (_step == 2) {
      setState(() {
        _loading = true;
        _error = null;
      });
      try {
        final response = await ref.read(logisticsApiProvider).quote({
          'length': 12,
          'width': 10,
          'height': 8,
          'weight': double.tryParse(_weight.text) ?? 1,
          'deliveryOption': _deliveryOption,
          'transport': _transport,
        });
        setState(() {
          _quotes = (response['quotes'] as List<dynamic>? ?? [])
              .whereType<Map<String, dynamic>>()
              .toList();
          _step++;
        });
      } catch (error) {
        setState(() => _error = error.toString());
      } finally {
        if (mounted) setState(() => _loading = false);
      }
      return;
    }
    if (_step == 3) {
      if (_selectedQuote == null) {
        setState(() => _error = 'Choose a carrier rate before continuing.');
        return;
      }
      setState(() => _step++);
      return;
    }
    if (_step == 4) {
      if (_paymentMethod == 'card' && !_paymentConfirmed) {
        setState(
            () => _error = 'Confirm the simulated card payment to continue.');
        return;
      }
      setState(() => _loading = true);
      try {
        _result = await ref.read(logisticsApiProvider).bookShipment({
          'sender': {
            'name': _sender.text,
            'phone': _phone.text,
            'city': _from.text
          },
          'receiver': {
            'name': _receiver.text,
            'phone': _phone.text,
            'city': _to.text
          },
          'package': {
            'length': 12,
            'width': 10,
            'height': 8,
            'weight': double.tryParse(_weight.text) ?? 1,
            'weightLbs': double.tryParse(_weight.text) ?? 1,
            'packageType': 'box'
          },
          'deliveryOption': _deliveryOption,
          'transport': _transport,
          'total': _selectedQuote?['amount'],
          'paymentMethod': _paymentMethod,
        });
        setState(() => _step++);
      } catch (error) {
        setState(() => _error = error.toString());
      } finally {
        if (mounted) setState(() => _loading = false);
      }
      return;
    }
    if (_step == 5) Navigator.of(context).pop(true);
  }

  @override
  void dispose() {
    _sender.dispose();
    _receiver.dispose();
    _from.dispose();
    _to.dispose();
    _weight.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tracking = (_result?['trackingId'] as String?) ??
        ((_result?['shipment'] as Map<String, dynamic>?)?['trackingId']
            as String?) ??
        'Pending';
    return Scaffold(
      appBar: AppBar(title: const Text('Book Shipment')),
      body: Column(
        children: [
          if (_error != null)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.fromLTRB(16, 12, 16, 0),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.red.shade50,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(_error!, style: const TextStyle(color: Colors.red)),
            ),
          Expanded(
            child: Stepper(
              currentStep: _step,
              onStepContinue: _loading ? null : _continue,
              onStepCancel: _step == 0 ? null : () => setState(() => _step--),
              controlsBuilder: (context, details) => Row(
                children: [
                  ElevatedButton(
                    onPressed: details.onStepContinue,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(0, 48),
                    ),
                    child: _loading
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Text(_step == 5 ? 'Done' : 'Continue'),
                  ),
                  const SizedBox(width: 12),
                  if (_step > 0)
                    TextButton(
                        onPressed: details.onStepCancel,
                        child: const Text('Back')),
                ],
              ),
              steps: [
                Step(
                    title: const Text('Pickup details'),
                    isActive: _step >= 0,
                    content: Column(children: [
                      _field(_sender, 'Sender name'),
                      _field(_phone, 'Contact phone'),
                      _field(_from, 'Pickup city/state')
                    ])),
                Step(
                    title: const Text('Destination'),
                    isActive: _step >= 1,
                    content: Column(children: [
                      _field(_receiver, 'Recipient name'),
                      _field(_to, 'Destination city/state')
                    ])),
                Step(
                    title: const Text('Package'),
                    isActive: _step >= 2,
                    content: _field(_weight, 'Weight (lbs)', numeric: true)),
                Step(
                  title: const Text('Carrier rates'),
                  isActive: _step >= 3,
                  content: _quotes.isEmpty
                      ? const Text(
                          'Rates will be calculated from your package details.')
                      : Column(children: [
                          DropdownButtonFormField<String>(
                            value: _deliveryOption,
                            decoration: const InputDecoration(
                                labelText: 'Delivery speed'),
                            items: const [
                              DropdownMenuItem(
                                  value: 'standard', child: Text('Standard')),
                              DropdownMenuItem(
                                  value: 'premium_overnight',
                                  child: Text('Premium overnight')),
                              DropdownMenuItem(
                                  value: 'same_day', child: Text('Same day')),
                            ],
                            onChanged: (value) => setState(
                                () => _deliveryOption = value ?? 'standard'),
                          ),
                          const SizedBox(height: 8),
                          ..._quotes.map((quote) => Card(
                                color: identical(quote, _selectedQuote)
                                    ? AppColors.brandRedLight
                                    : null,
                                child: ListTile(
                                  onTap: () =>
                                      setState(() => _selectedQuote = quote),
                                  leading: Radio<Map<String, dynamic>>(
                                    value: quote,
                                    groupValue: _selectedQuote,
                                    onChanged: (value) =>
                                        setState(() => _selectedQuote = value),
                                  ),
                                  title: Text(
                                      '${quote['carrier']} · ${quote['serviceLevel']}'),
                                  trailing: Text(
                                    '\$${(quote['amount'] as num).toStringAsFixed(2)}',
                                    style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.primaryBlue),
                                  ),
                                ),
                              )),
                        ]),
                ),
                Step(
                    title: const Text('Payment'),
                    isActive: _step >= 5,
                    content: Column(
                      children: [
                        RadioListTile<String>(
                          value: 'pay_on_dropoff',
                          groupValue: _paymentMethod,
                          title: const Text('Pay on drop-off'),
                          onChanged: (value) => setState(() {
                            _paymentMethod = value!;
                            _paymentConfirmed = false;
                          }),
                        ),
                        RadioListTile<String>(
                          value: 'card',
                          groupValue: _paymentMethod,
                          title: const Text('Card (simulation)'),
                          onChanged: (value) => setState(() {
                            _paymentMethod = value!;
                            _paymentConfirmed = false;
                          }),
                        ),
                        if (_paymentMethod == 'card')
                          CheckboxListTile(
                            value: _paymentConfirmed,
                            title: const Text('Confirm simulated payment'),
                            onChanged: (value) => setState(
                                () => _paymentConfirmed = value ?? false),
                          ),
                      ],
                    )),
                Step(
                    title: const Text('Confirmation'),
                    isActive: _step >= 4,
                    content: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.check_circle,
                              color: AppColors.successGreen, size: 48),
                          const SizedBox(height: 8),
                          Text('Tracking number: $tracking',
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                          const Text('Your shipment has been booked.')
                        ]))
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _field(TextEditingController controller, String label,
      {bool numeric = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: TextField(
          controller: controller,
          keyboardType: numeric ? TextInputType.number : null,
          decoration: InputDecoration(labelText: label)),
    );
  }
}
