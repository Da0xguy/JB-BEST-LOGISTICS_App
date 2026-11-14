import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../app/theme/app_colors.dart';
import '../../../services/logistics_api.dart';

class AppointmentsScreen extends ConsumerStatefulWidget {
  const AppointmentsScreen({super.key});

  @override
  ConsumerState<AppointmentsScreen> createState() => _AppointmentsScreenState();
}

class _AppointmentsScreenState extends ConsumerState<AppointmentsScreen> {
  List<Map<String, dynamic>> _appointments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final items = await ref.read(logisticsApiProvider).appointments();
      if (mounted) setState(() => _appointments = items);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _book() async {
    final service = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(children: [
          for (final item in ['Notary', 'Fingerprinting', 'Packing'])
            ListTile(
              leading: const Icon(Icons.event_available,
                  color: AppColors.primaryBlue),
              title: Text(item),
              onTap: () => Navigator.pop(context, item.toLowerCase()),
            ),
        ]),
      ),
    );
    if (service == null) return;
    await ref.read(logisticsApiProvider).createAppointment({
      'serviceType': service,
      'date': DateTime.now().toIso8601String().substring(0, 10),
      'time': '3:30 PM',
    });
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Appointments')),
      floatingActionButton: FloatingActionButton.extended(
        heroTag: 'appointments-book-service',
        onPressed: _book,
        label: const Text('Book service'),
        icon: const Icon(Icons.add),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: _appointments.isEmpty
                  ? const Center(child: Text('No appointments booked yet.'))
                  : ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: _appointments.length,
                      itemBuilder: (context, index) {
                        final item = _appointments[index];
                        return Card(
                          child: ListTile(
                            leading:
                                const CircleAvatar(child: Icon(Icons.event)),
                            title: Text(
                                '${item['serviceName'] ?? item['serviceType'] ?? 'Service'}'),
                            subtitle: Text(
                                '${item['date'] ?? ''} · ${item['time'] ?? ''}'),
                            trailing: Text('${item['status'] ?? 'confirmed'}'),
                          ),
                        );
                      },
                    ),
            ),
    );
  }
}
