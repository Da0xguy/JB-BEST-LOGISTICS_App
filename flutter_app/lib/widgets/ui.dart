import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../app/theme/app_colors.dart';
import '../app/theme/app_theme.dart';
import '../core/business.dart';
import '../models/shipment.dart';

/// Widest a phone layout grows on tablets.
const contentWidth = 620.0;

class Centered extends StatelessWidget {
  const Centered({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: contentWidth),
          child: SizedBox(width: double.infinity, child: child),
        ),
      );
}

class AppCard extends StatelessWidget {
  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.onTap,
    this.color = AppColors.surface,
    this.borderColor = AppColors.line,
    this.borderWidth = 1,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color color;
  final Color borderColor;
  final double borderWidth;

  @override
  Widget build(BuildContext context) => Material(
        color: color,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: borderColor, width: borderWidth),
        ),
        child: InkWell(
          onTap: onTap,
          child: Padding(padding: padding, child: child),
        ),
      );
}

/// A card of rows divided by hairlines.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < children.length; i++) ...[
              if (i > 0) const Divider(indent: 18, endIndent: 18),
              children[i],
            ],
          ],
        ),
      );
}

class MenuRow extends StatelessWidget {
  const MenuRow({
    super.key,
    required this.icon,
    required this.title,
    this.subtitle,
    this.onTap,
    this.trailing,
    this.iconColor = AppColors.navy600,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final Widget? trailing;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
          child: Row(
            children: [
              Icon(icon, size: 22, color: iconColor),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title,
                        style: AppText.body(15, weight: FontWeight.w600)),
                    if (subtitle != null)
                      Text(subtitle!,
                          style:
                              AppText.body(13, color: AppColors.textFaint)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              trailing ??
                  (onTap == null
                      ? const SizedBox.shrink()
                      : const Icon(Icons.chevron_right_rounded,
                          color: AppColors.navy300)),
            ],
          ),
        ),
      );
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.title, {super.key, this.action, this.onAction});

  final String title;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          Expanded(
            child: Semantics(
              header: true,
              child: Text(title,
                  style: AppText.display(20, weight: FontWeight.w600)),
            ),
          ),
          if (action != null)
            TextButton(onPressed: onAction, child: Text(action!))
          else
            const SizedBox(height: 48),
        ],
      );
}

class IconTile extends StatelessWidget {
  const IconTile(this.icon,
      {super.key,
      this.size = 44,
      this.color = AppColors.navy600,
      this.background = AppColors.navy50});

  final IconData icon;
  final double size;
  final Color color;
  final Color background;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(size * 0.3),
        ),
        child: Icon(icon, size: size * 0.5, color: color),
      );
}

enum Tone {
  neutral(AppColors.navy600, AppColors.navy50),
  good(AppColors.green, AppColors.green50),
  warn(AppColors.amber, AppColors.amber50),
  bad(AppColors.red, AppColors.red50);

  const Tone(this.color, this.background);

  final Color color;
  final Color background;
}

class Pill extends StatelessWidget {
  const Pill(this.label, {super.key, this.tone = Tone.neutral});

  Pill.status(ShipmentStatus status, {super.key})
      : label = status.label,
        tone = switch (status) {
          ShipmentStatus.delivered => Tone.good,
          ShipmentStatus.exception => Tone.warn,
          ShipmentStatus.cancelled => Tone.bad,
          _ => Tone.neutral,
        };

  final String label;
  final Tone tone;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: tone.background,
          borderRadius: BorderRadius.circular(99),
        ),
        child: Text(label,
            style: AppText.body(12, color: tone.color, weight: FontWeight.w700)
                .copyWith(height: 1.3)),
      );
}

class Notice extends StatelessWidget {
  const Notice(this.message,
      {super.key, this.tone = Tone.neutral, this.icon, this.action});

  final String message;
  final Tone tone;
  final IconData? icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: tone == Tone.bad,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: tone.background,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                icon ??
                    switch (tone) {
                      Tone.good => Icons.check_circle_outline_rounded,
                      Tone.bad || Tone.warn => Icons.error_outline_rounded,
                      Tone.neutral => Icons.info_outline_rounded,
                    },
                size: 20,
                color: tone.color,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(message,
                        style: AppText.body(13.5,
                            color: tone.color, weight: FontWeight.w600)),
                    if (action != null) action!,
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}

/// Text field with its label above, so the label never disappears.
class Field extends StatelessWidget {
  const Field(
    this.label, {
    super.key,
    required this.controller,
    this.hint,
    this.keyboard,
    this.autofill,
    this.validator,
    this.obscure = false,
    this.suffix,
    this.prefixIcon,
    this.optional = false,
    this.enabled = true,
    this.capitalize = TextCapitalization.none,
    this.formatters,
    this.onChanged,
    this.onSubmitted,
    this.action = TextInputAction.next,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final TextInputType? keyboard;
  final String? autofill;
  final String? Function(String value)? validator;
  final bool obscure;
  final Widget? suffix;
  final IconData? prefixIcon;
  final bool optional;
  final bool enabled;
  final TextCapitalization capitalize;
  final List<TextInputFormatter>? formatters;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExcludeSemantics(
              child: Text.rich(
                TextSpan(text: label, children: [
                  if (optional)
                    TextSpan(
                        text: '  Optional',
                        style: AppText.body(12.5, color: AppColors.textFaint)),
                ]),
                style: AppText.body(13.5, weight: FontWeight.w600),
              ),
            ),
            const SizedBox(height: 7),
            Semantics(
              label: label,
              child: TextFormField(
                controller: controller,
                enabled: enabled,
                obscureText: obscure,
                keyboardType: keyboard,
                textCapitalization: capitalize,
                inputFormatters: formatters,
                autofillHints: autofill == null ? null : [autofill!],
                autocorrect: !obscure && keyboard == null,
                enableSuggestions: !obscure,
                textInputAction: action,
                onChanged: onChanged,
                onFieldSubmitted: onSubmitted,
                autovalidateMode: AutovalidateMode.onUserInteraction,
                style: AppText.body(15.5,
                    color: enabled ? AppColors.text : AppColors.textFaint),
                validator: (value) {
                  final text = (value ?? '').trim();
                  if (validator != null) return validator!(text);
                  return !optional && text.isEmpty
                      ? 'Enter ${_article(label)}'
                      : null;
                },
                decoration: InputDecoration(
                  hintText: hint,
                  suffixIcon: suffix,
                  prefixIcon: prefixIcon == null
                      ? null
                      : Icon(prefixIcon, size: 21, color: AppColors.textFaint),
                ),
              ),
            ),
          ],
        ),
      );

  static String _article(String label) {
    final lower = label[0].toLowerCase() + label.substring(1);
    return lower.startsWith('your ') ? lower : 'the $lower';
  }
}

abstract final class Validate {
  static String? email(String value) =>
      RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value)
          ? null
          : 'Enter an email like name@example.com';

  static String? phone(String value) =>
      value.replaceAll(RegExp(r'\D'), '').length >= 10
          ? null
          : 'Enter a 10-digit phone number';

  static String? zip(String value) => RegExp(r'^3[019]\d{3}(-\d{4})?$')
          .hasMatch(value)
      ? null
      : 'Enter a Georgia ZIP';

  static String? code(String value) =>
      RegExp(r'^\d{6}$').hasMatch(value) ? null : 'Enter the 6-digit code';

  static String? Function(String) password(int length) => (value) =>
      value.length >= length ? null : 'Use at least $length characters';

  static String? positive(String value) =>
      (double.tryParse(value) ?? 0) > 0 ? null : 'Enter a number above 0';
}

/// Filled button that shows progress in place.
class BusyButton extends StatelessWidget {
  const BusyButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.busy = false,
    this.icon,
    this.color,
  });

  final String label;
  final VoidCallback? onPressed;
  final bool busy;
  final IconData? icon;
  final Color? color;

  @override
  Widget build(BuildContext context) => FilledButton(
        onPressed: busy ? null : onPressed,
        style: color == null
            ? null
            : FilledButton.styleFrom(backgroundColor: color),
        child: busy
            ? Semantics(
                label: '$label, in progress',
                child: const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(
                      strokeWidth: 2.4, color: AppColors.navy500),
                ),
              )
            : Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(child: Text(label, textAlign: TextAlign.center)),
                  if (icon != null) ...[
                    const SizedBox(width: 8),
                    Icon(icon, size: 19),
                  ],
                ],
              ),
      );
}

class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconTile(icon, size: 64),
            const SizedBox(height: 18),
            Text(title,
                textAlign: TextAlign.center,
                style: AppText.display(19, weight: FontWeight.w600)),
            const SizedBox(height: 6),
            Text(message,
                textAlign: TextAlign.center,
                style: AppText.body(14.5, color: AppColors.textSoft)),
            if (action != null) ...[
              const SizedBox(height: 20),
              FilledButton(onPressed: onAction, child: Text(action!)),
            ],
          ],
        ),
      );
}

class _Skeleton extends StatefulWidget {
  const _Skeleton();

  @override
  State<_Skeleton> createState() => _SkeletonState();
}

class _SkeletonState extends State<_Skeleton>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 900));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _pulse.stop();
    } else if (!_pulse.isAnimating) {
      _pulse.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        child: FadeTransition(
          opacity: Tween(begin: 1.0, end: 0.45).animate(_pulse),
          child: Column(
            children: [
              for (var i = 0; i < 3; i++)
                Container(
                  height: 96,
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: AppColors.navy100,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
            ],
          ),
        ),
      );
}

/// Loading, error and data states for a provider. Keeps showing earlier data
/// while it refreshes.
class AsyncView<T> extends StatelessWidget {
  const AsyncView({
    super.key,
    required this.value,
    required this.onRetry,
    required this.builder,
  });

  final AsyncValue<T> value;
  final VoidCallback onRetry;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue) return builder(value.requireValue);
    if (value.hasError) {
      return EmptyState(
        icon: Icons.cloud_off_rounded,
        title: 'Couldn’t load this',
        message: '${value.error}',
        action: 'Try again',
        onAction: onRetry,
      );
    }
    return const _Skeleton();
  }
}

/// Standard scrolling page body with pull to refresh.
class PageBody extends StatelessWidget {
  const PageBody({
    super.key,
    required this.children,
    this.onRefresh,
    this.padding = const EdgeInsets.fromLTRB(20, 8, 20, 32),
  });

  final List<Widget> children;
  final Future<void> Function()? onRefresh;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final list = ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: padding,
      children: [for (final child in children) Centered(child: child)],
    );
    return onRefresh == null
        ? list
        : RefreshIndicator(
            color: AppColors.red,
            backgroundColor: Colors.white,
            onRefresh: onRefresh!,
            child: list,
          );
  }
}

/// Runs [onTick] on an interval while the app is in the foreground and this
/// part of the app is on screen.
class Polling extends StatefulWidget {
  const Polling({
    super.key,
    required this.every,
    required this.onTick,
    required this.child,
  });

  final Duration every;
  final VoidCallback onTick;
  final Widget child;

  @override
  State<Polling> createState() => _PollingState();
}

class _PollingState extends State<Polling> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(widget.every, (_) {
      final state = WidgetsBinding.instance.lifecycleState;
      final foreground = state == null || state == AppLifecycleState.resumed;
      if (mounted && foreground && TickerMode.valuesOf(context).enabled) widget.onTick();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// Selectable card used for days, slots, plans and sizes.
class ChoiceTile extends StatelessWidget {
  const ChoiceTile({
    super.key,
    required this.selected,
    required this.onTap,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    this.width,
  });

  final bool selected;
  final VoidCallback onTap;
  final Widget child;
  final EdgeInsets padding;
  final double? width;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: selected,
        child: SizedBox(
          width: width,
          child: Material(
            color: selected ? AppColors.navy50 : AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: BorderSide(
                color: selected ? AppColors.navy600 : AppColors.line,
                width: selected ? 1.8 : 1,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () {
                HapticFeedback.selectionClick();
                onTap();
              },
              child: Padding(padding: padding, child: child),
            ),
          ),
        ),
      );
}

/// Horizontal strip of the next days.
class DayStrip extends StatelessWidget {
  const DayStrip({
    super.key,
    required this.days,
    required this.selected,
    required this.onSelect,
  });

  final List<DateTime> days;
  final DateTime selected;
  final ValueChanged<DateTime> onSelect;

  static const _names = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
  static const _months = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', //
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        clipBehavior: Clip.none,
        child: Row(
          children: [
            for (final day in days)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceTile(
                  selected: day == selected,
                  onTap: () => onSelect(day),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Column(
                    children: [
                      Text(_names[day.weekday - 1],
                          style:
                              AppText.body(12.5, color: AppColors.textSoft)),
                      Text('${day.day}',
                          style:
                              AppText.display(21, weight: FontWeight.w600)),
                      Text(_months[day.month - 1],
                          style:
                              AppText.body(12, color: AppColors.textFaint)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      );
}

/// White tile holding the logo mark, readable on any background.
class LogoTile extends StatelessWidget {
  const LogoTile({super.key, this.size = 44});

  final double size;

  @override
  Widget build(BuildContext context) => Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * 0.08),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(size * 0.27),
        ),
        child: Image.asset('assets/images/jb-mark.png',
            semanticLabel: Store.name),
      );
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

Future<void> openLink(BuildContext context, String uri) async {
  var opened = false;
  try {
    opened = await launchUrl(Uri.parse(uri),
        mode: LaunchMode.externalApplication);
  } catch (_) {}
  if (!opened && context.mounted) {
    showMessage(context, 'No app on this phone can open that.');
  }
}

String phoneLink(String phone) =>
    'tel:${phone.replaceAll(RegExp(r'[^\d+]'), '')}';

String mapLink(Address address) => Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': address.oneLine,
    }).toString();

Future<void> copyTracking(BuildContext context, String id) async {
  await Clipboard.setData(ClipboardData(text: id));
  if (context.mounted) showMessage(context, 'Tracking number copied');
}

void showSupport(BuildContext context) => showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('How can we help?', style: AppText.display(24)),
              const SizedBox(height: 4),
              Text('Talk to the JB & Best team directly.',
                  style: AppText.body(14.5, color: AppColors.textSoft)),
              const SizedBox(height: 18),
              GroupCard(children: [
                MenuRow(
                  icon: Icons.call_outlined,
                  iconColor: AppColors.red,
                  title: 'Call ${Store.phoneDisplay}',
                  onTap: () => openLink(context, Store.phoneUri),
                ),
                MenuRow(
                  icon: Icons.mail_outline_rounded,
                  iconColor: AppColors.red,
                  title: 'Email support',
                  subtitle: Store.email,
                  onTap: () => openLink(context, 'mailto:${Store.email}'),
                ),
                MenuRow(
                  icon: Icons.storefront_outlined,
                  iconColor: AppColors.red,
                  title: 'Visit the store',
                  subtitle: Store.address,
                  onTap: () => openLink(context, Store.mapsUri),
                ),
              ]),
            ],
          ),
        ),
      ),
    );

Future<bool> confirmAction(
  BuildContext context, {
  required String title,
  required String message,
  required String confirm,
  String cancel = 'Keep',
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(cancel),
          ),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: AppColors.red),
            onPressed: () => Navigator.pop(context, true),
            child: Text(confirm),
          ),
        ],
      ),
    ) ??
    false;

/// Bottom sheet for a short form. Scrolls and stays above the keyboard.
Future<T?> showFormSheet<T>(BuildContext context, Widget form) =>
    showModalBottomSheet<T>(
      context: context,
      useRootNavigator: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => Padding(
        padding:
            EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: form,
          ),
        ),
      ),
    );
