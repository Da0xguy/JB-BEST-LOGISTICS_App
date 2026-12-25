import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/business.dart';

/// Tracking number entry with a QR shortcut. Opens the shipment page.
class TrackBox extends StatefulWidget {
  const TrackBox({super.key, this.elevated = false});

  final bool elevated;

  @override
  State<TrackBox> createState() => _TrackBoxState();
}

class _TrackBoxState extends State<TrackBox> {
  final _controller = TextEditingController();
  String? _error;

  void _open(String raw) {
    final id = parseTrackingId(raw.replaceAll(RegExp(r'\s'), ''));
    if (id == null) {
      setState(() => _error = raw.trim().isEmpty
          ? 'Enter a tracking number'
          : 'That doesn’t look like a JB & Best tracking number');
      return;
    }
    setState(() => _error = null);
    FocusManager.instance.primaryFocus?.unfocus();
    context.push('/shipment/$id');
  }

  Future<void> _scan() async {
    final code = await context.push<String>('/scan');
    if (code == null || !mounted) return;
    _controller.text = code;
    _open(code);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                  color: _error == null ? AppColors.line : AppColors.red),
              boxShadow: widget.elevated
                  ? const [
                      BoxShadow(
                          color: Color(0x1F0B234A),
                          blurRadius: 24,
                          offset: Offset(0, 10)),
                    ]
                  : null,
            ),
            padding: const EdgeInsets.fromLTRB(4, 7, 7, 7),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Scan a QR code',
                  onPressed: _scan,
                  icon: const Icon(Icons.qr_code_scanner_rounded,
                      color: AppColors.navy600),
                ),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.search,
                    textCapitalization: TextCapitalization.characters,
                    autocorrect: false,
                    enableSuggestions: false,
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(
                          RegExp(r'[A-Za-z0-9\- ]')),
                    ],
                    onSubmitted: _open,
                    style: AppText.body(15.5, weight: FontWeight.w600),
                    decoration: const InputDecoration(
                      hintText: 'Tracking number',
                      filled: false,
                      isDense: true,
                      contentPadding: EdgeInsets.symmetric(vertical: 12),
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                FilledButton(
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(64, 48),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  onPressed: () => _open(_controller.text),
                  child: const Text('Track'),
                ),
              ],
            ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Semantics(
                liveRegion: true,
                child: Text(_error!,
                    style: AppText.body(13.5,
                        color: AppColors.red, weight: FontWeight.w600)),
              ),
            ),
        ],
      );
}
