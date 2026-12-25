import 'dart:ui' show PathMetric;

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_theme.dart';
import '../core/business.dart';
import '../core/format.dart';
import '../models/shipment.dart';
import 'ui.dart';

/// The route from pickup to destination, with the parcel where it is now.
class RouteLine extends StatelessWidget {
  const RouteLine({
    super.key,
    required this.status,
    this.height = 64,
    this.onDark = false,
  });

  final ShipmentStatus status;
  final double height;
  final bool onDark;

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: status.progress),
          duration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 1100),
          curve: Curves.easeOutCubic,
          builder: (context, value, _) => CustomPaint(
            size: Size(double.infinity, height),
            painter: _RoutePainter(value, status, onDark),
          ),
        ),
      );
}

class _RoutePainter extends CustomPainter {
  _RoutePainter(this.progress, this.status, this.onDark);

  final double progress;
  final ShipmentStatus status;
  final bool onDark;

  @override
  void paint(Canvas canvas, Size size) {
    final y = size.height - 14;
    final start = Offset(9, y);
    final end = Offset(size.width - 9, y);
    final path = Path()
      ..moveTo(start.dx, start.dy)
      ..cubicTo(size.width * 0.3, 2, size.width * 0.7, 2, end.dx, end.dy);
    final PathMetric metric = path.computeMetrics().first;
    final done = metric.length * progress;
    final accent = onDark ? AppColors.coral : AppColors.red;
    final rest = Paint()
      ..color = onDark ? const Color(0x66FFFFFF) : AppColors.navy200
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    for (var at = done + 4; at < metric.length - 6; at += 9) {
      canvas.drawPath(metric.extractPath(at, at + 3.5), rest);
    }
    canvas.drawPath(
      metric.extractPath(0, done),
      Paint()
        ..color = accent
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke,
    );

    final hole = Paint()
      ..color = onDark ? AppColors.navy : AppColors.surface;
    void stop(Offset at, bool reached) {
      canvas
        ..drawCircle(at, 6.5, hole)
        ..drawCircle(
          at,
          5.5,
          Paint()
            ..color = reached
                ? accent
                : (onDark ? const Color(0x99FFFFFF) : AppColors.navy300)
            ..strokeWidth = 3
            ..style = PaintingStyle.stroke,
        );
    }

    stop(start, true);
    stop(end, status == ShipmentStatus.delivered);
    if (status == ShipmentStatus.cancelled) return;

    final at = metric.getTangentForOffset(done)!.position;
    canvas
      ..drawCircle(at, 15, hole)
      ..drawCircle(at, 13, Paint()..color = accent);
    final icon = switch (status) {
      ShipmentStatus.delivered => Icons.check_rounded,
      ShipmentStatus.exception => Icons.priority_high_rounded,
      ShipmentStatus.booked => Icons.inventory_2_rounded,
      ShipmentStatus.atWarehouse => Icons.warehouse_rounded,
      _ => Icons.local_shipping_rounded,
    };
    final glyph = TextPainter(
      textDirection: TextDirection.ltr,
      text: TextSpan(
        text: String.fromCharCode(icon.codePoint),
        style: TextStyle(
          fontFamily: icon.fontFamily,
          package: icon.fontPackage,
          fontSize: 15,
          color: Colors.white,
        ),
      ),
    )..layout();
    glyph.paint(canvas, at - Offset(glyph.width / 2, glyph.height / 2));
  }

  @override
  bool shouldRepaint(_RoutePainter old) =>
      old.progress != progress || old.status != status;
}

class RouteEnds extends StatelessWidget {
  const RouteEnds(this.shipment, {super.key, this.onDark = false});

  final Shipment shipment;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    final style = AppText.body(14.5,
        weight: FontWeight.w700,
        color: onDark ? Colors.white : AppColors.text);
    return Row(
      children: [
        Expanded(child: Text(shipment.sender.cityState, style: style)),
        const SizedBox(width: 16),
        Expanded(
          child: Text(shipment.receiver.cityState,
              textAlign: TextAlign.end, style: style),
        ),
      ],
    );
  }
}

class ShipmentCard extends StatelessWidget {
  const ShipmentCard(this.shipment, {super.key, this.onTap});

  final Shipment shipment;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap ?? () => context.push('/shipment/${shipment.trackingId}'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    shipment.receiver.name.isEmpty
                        ? 'Shipment'
                        : 'To ${shipment.receiver.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.body(15.5, weight: FontWeight.w700),
                  ),
                ),
                const SizedBox(width: 10),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 150),
                  child: Pill.status(shipment.status),
                ),
              ],
            ),
            Text(Fmt.tracking(shipment.trackingId),
                style: AppText.code(12, color: AppColors.textFaint)),
            const SizedBox(height: 6),
            RouteLine(status: shipment.status, height: 58),
            const SizedBox(height: 6),
            RouteEnds(shipment),
          ],
        ),
      );
}

/// A shipping label: details above the tear line, QR code below it.
class ShippingLabel extends StatelessWidget {
  const ShippingLabel({
    super.key,
    required this.trackingId,
    required this.from,
    required this.to,
    this.rows = const [],
  });

  final String trackingId;
  final Address from;
  final Address to;
  final List<(String, String)> rows;

  @override
  Widget build(BuildContext context) {
    Widget party(String label, Address address, CrossAxisAlignment align) {
      final end = align == CrossAxisAlignment.end;
      return Expanded(
        child: Column(
          crossAxisAlignment: align,
          children: [
            Text(label, style: AppText.body(12.5, color: AppColors.textFaint)),
            Text(address.city,
                textAlign: end ? TextAlign.end : null,
                style: AppText.display(20, weight: FontWeight.w600)),
            Text(address.name,
                textAlign: end ? TextAlign.end : null,
                style: AppText.body(13, color: AppColors.textSoft)),
          ],
        ),
      );
    }

    return Column(
      children: [
        _LabelPiece(
          top: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Image.asset('assets/images/jb-mark.png', height: 34),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('JB & Best Courier',
                        style: AppText.body(14, weight: FontWeight.w700)),
                  ),
                ],
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Divider(),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  party('From', from, CrossAxisAlignment.start),
                  const Padding(
                    padding: EdgeInsets.fromLTRB(8, 20, 8, 0),
                    child: Icon(Icons.arrow_forward_rounded,
                        size: 20, color: AppColors.red),
                  ),
                  party('To', to, CrossAxisAlignment.end),
                ],
              ),
              for (final (label, value) in rows)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: DetailRow(label, value),
                ),
            ],
          ),
        ),
        _LabelPiece(
          top: false,
          child: Column(
            children: [
              QrImageView(
                data: '${Store.trackUrl}$trackingId',
                size: 148,
                padding: EdgeInsets.zero,
                semanticsLabel: 'QR code for tracking number $trackingId',
                eyeStyle: const QrEyeStyle(
                    eyeShape: QrEyeShape.square, color: AppColors.navy),
                dataModuleStyle: const QrDataModuleStyle(
                    dataModuleShape: QrDataModuleShape.square,
                    color: AppColors.navy),
              ),
              const SizedBox(height: 12),
              Text(Fmt.tracking(trackingId),
                  textAlign: TextAlign.center, style: AppText.code(15)),
              TextButton.icon(
                onPressed: () => copyTracking(context, trackingId),
                icon: const Icon(Icons.copy_rounded, size: 17),
                label: const Text('Copy number'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LabelPiece extends StatelessWidget {
  const _LabelPiece({required this.top, required this.child});

  final bool top;
  final Widget child;

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _LabelPainter(top),
        child: Padding(
          padding: EdgeInsets.fromLTRB(22, 22, 22, top ? 22 : 10),
          child: SizedBox(width: double.infinity, child: child),
        ),
      );
}

class _LabelPainter extends CustomPainter {
  const _LabelPainter(this.top);

  final bool top;

  @override
  void paint(Canvas canvas, Size size) {
    const radius = Radius.circular(22);
    const notch = 10.0;
    final edge = top ? size.height : 0.0;
    final body = Path()
      ..addRRect(RRect.fromRectAndCorners(
        Offset.zero & size,
        topLeft: top ? radius : Radius.zero,
        topRight: top ? radius : Radius.zero,
        bottomLeft: top ? Radius.zero : radius,
        bottomRight: top ? Radius.zero : radius,
      ));
    final holes = Path()
      ..addOval(Rect.fromCircle(center: Offset(0, edge), radius: notch))
      ..addOval(
          Rect.fromCircle(center: Offset(size.width, edge), radius: notch));
    canvas.drawPath(Path.combine(PathOperation.difference, body, holes),
        Paint()..color = Colors.white);
    if (!top) return;
    final dash = Paint()
      ..color = AppColors.navy200
      ..strokeWidth = 1.6;
    for (var x = notch + 8; x < size.width - notch - 8; x += 10) {
      canvas.drawLine(Offset(x, edge), Offset(x + 5, edge), dash);
    }
  }

  @override
  bool shouldRepaint(_LabelPainter old) => old.top != top;
}

class DetailRow extends StatelessWidget {
  const DetailRow(this.label, this.value, {super.key, this.strong = false});

  final String label;
  final String value;
  final bool strong;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        // The value drops below its label when both can't fit on one line.
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          spacing: 16,
          children: [
            Text(label,
                style: AppText.body(14,
                    color: strong ? AppColors.text : AppColors.textFaint,
                    weight: strong ? FontWeight.w700 : null)),
            Text(value,
                style: AppText.body(strong ? 16 : 14,
                    weight: strong ? FontWeight.w700 : FontWeight.w600)),
          ],
        ),
      );
}
