import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/theme/app_colors.dart';
import '../../models/shipment.dart';
import '../../services/logistics_api.dart';

class TrackingScreen extends ConsumerStatefulWidget {
  final String? initialTrackingNumber;
  const TrackingScreen({super.key, this.initialTrackingNumber});

  @override
  ConsumerState<TrackingScreen> createState() => _TrackingScreenState();
}

class _TrackingScreenState extends ConsumerState<TrackingScreen> {
  late final TextEditingController _controller;
  Shipment? _shipment;
  String? _error;
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialTrackingNumber ?? '');
    if (widget.initialTrackingNumber != null) _track();
  }

  Future<void> _track() async {
    if (_controller.text.trim().isEmpty) return;
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final shipment = await ref.read(logisticsApiProvider).track(_controller.text);
      if (mounted) setState(() => _shipment = shipment);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logs = _shipment?.trackingLogs ?? const <TrackingLog>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Live Tracking')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _controller,
              decoration: InputDecoration(
                hintText: 'Enter tracking number',
                suffixIcon: IconButton(
                  icon: const Icon(Icons.search_rounded, color: AppColors.primaryBlue),
                  onPressed: _isLoading ? null : _track,
                ),
              ),
              onSubmitted: (_) => _track(),
            ),
            if (_isLoading) const LinearProgressIndicator(),
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(_error!, style: const TextStyle(color: Colors.red)),
              ),
            const SizedBox(height: 16),
            Container(
              height: 160,
              decoration: BoxDecoration(
                color: AppColors.navyCommand,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Text(
                  _shipment == null
                      ? 'Enter a tracking number to view the live route'
                      : '${_shipment!.senderCity} -> ${_shipment!.recipientCity}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              _shipment == null
                  ? 'TRACKING TIMELINE'
                  : 'STATUS: ${_shipment!.currentStatus.name.replaceAll('_', ' ').toUpperCase()}',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12, color: AppColors.textSecondary),
            ),
            const SizedBox(height: 12),
            if (logs.isEmpty)
              _buildTimelineTile('No tracking events yet', 'Shipment history will appear here.', '', true)
            else
              ...logs.map((log) => _buildTimelineTile(
                    log.title,
                    log.description,
                    log.timestamp,
                    log.status == _shipment!.currentStatus,
                  )),
          ],
        ),
      ),
    );
  }

  Widget _buildTimelineTile(String title, String desc, String time, bool isCurrent) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            isCurrent ? Icons.radio_button_checked_rounded : Icons.check_circle_rounded,
            color: isCurrent ? AppColors.primaryBlue : AppColors.successGreen,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: isCurrent ? AppColors.primaryBlue : null)),
                Text(desc, style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
          ),
          Text(time, style: const TextStyle(color: AppColors.textMuted, fontSize: 11)),
        ],
      ),
    );
  }
}
