import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../app/workspace.dart';
import '../../core/format.dart';
import '../../models/records.dart';
import '../../models/shipment.dart';
import '../../models/user.dart';
import '../../services/auth_service.dart';
import '../../services/logistics_api.dart';
import '../../widgets/shipment_widgets.dart';
import '../../widgets/ui.dart';
import '../account/account_pages.dart';
import '../staff/staff_screen.dart';

class AdminScreen extends StatelessWidget {
  const AdminScreen({super.key});

  @override
  Widget build(BuildContext context) => const Workspace(
        subtitle: 'Admin',
        tabs: [
          WorkspaceTab('Overview', Icons.insights_outlined,
              Icons.insights_rounded, _OverviewTab()),
          WorkspaceTab('Dispatch', Icons.alt_route_rounded,
              Icons.alt_route_rounded, _DispatchTab()),
          WorkspaceTab('Shipments', Icons.inventory_2_outlined,
              Icons.inventory_2_rounded, ShipmentsTab()),
          WorkspaceTab('Team', Icons.groups_outlined, Icons.groups_rounded,
              _TeamTab()),
        ],
      );
}

class _OverviewTab extends ConsumerWidget {
  const _OverviewTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) => PageBody(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        onRefresh: () =>
            refreshAll(ref, [reportProvider, notificationsProvider]),
        children: [
          AsyncView(
            value: ref.watch(reportProvider),
            onRetry: () => ref.invalidate(reportProvider),
            builder: _report,
          ),
          const SizedBox(height: 14),
          const SectionTitle('Notifications'),
          AsyncView(
            value: ref.watch(notificationsProvider),
            onRetry: () => ref.invalidate(notificationsProvider),
            builder: (items) => items.isEmpty
                ? Text('Nothing new.',
                    style: AppText.body(14.5, color: AppColors.textSoft))
                : NotificationList(items.take(10).toList()),
          ),
        ],
      );

  Widget _report(ReportSummary report) {
    final counts = [
      for (final status in ShipmentStatus.values)
        if ((report.counts[status] ?? 0) > 0) (status, report.counts[status]!),
    ];
    final largest = counts.fold(1, (max, row) => row.$2 > max ? row.$2 : max);
    Widget figure(String label, String value) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(value,
                    style: AppText.display(32, color: Colors.white)),
              ),
              Text(label,
                  style: AppText.body(13.5, color: AppColors.navy200)),
            ],
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AppCard(
          color: AppColors.navy,
          borderColor: AppColors.navy,
          padding: const EdgeInsets.all(22),
          child: Row(
            children: [
              figure('Active shipments', '${report.active}'),
              const SizedBox(width: 16),
              figure('Paid revenue', Fmt.money(report.paidRevenue)),
            ],
          ),
        ),
        const SizedBox(height: 14),
        SectionTitle('${report.total} shipments by status'),
        AppCard(
          child: Column(
            children: [
              if (counts.isEmpty)
                Text('No shipments yet.',
                    style: AppText.body(14.5, color: AppColors.textSoft)),
              for (final (status, count) in counts)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      Expanded(
                        flex: 5,
                        child: Text(status.label, style: AppText.body(14)),
                      ),
                      Expanded(
                        flex: 6,
                        child: ExcludeSemantics(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: FractionallySizedBox(
                              widthFactor: count / largest,
                              child: Container(
                                height: 10,
                                decoration: BoxDecoration(
                                  color: status.isProblem
                                      ? AppColors.red
                                      : AppColors.navy600,
                                  borderRadius: const BorderRadius.horizontal(
                                      right: Radius.circular(4)),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 44,
                        child: Text('$count',
                            textAlign: TextAlign.end,
                            style:
                                AppText.body(15, weight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _DispatchTab extends ConsumerStatefulWidget {
  const _DispatchTab();

  @override
  ConsumerState<_DispatchTab> createState() => _DispatchTabState();
}

class _DispatchTabState extends ConsumerState<_DispatchTab> {
  bool _switching = false;

  Future<void> _setAuto(bool enabled) async {
    setState(() => _switching = true);
    try {
      await ref.read(logisticsApiProvider).setAutoDispatch(enabled);
      ref.invalidate(autoDispatchProvider);
      await ref.read(autoDispatchProvider.future);
    } catch (error) {
      if (mounted) showMessage(context, '$error');
    } finally {
      if (mounted) setState(() => _switching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final auto = ref.watch(autoDispatchProvider);
    void reload() => ref
      ..invalidate(jobsProvider)
      ..invalidate(teamProvider);
    return Polling(
      every: const Duration(seconds: 20),
      onTick: reload,
      child: PageBody(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        onRefresh: () => refreshAll(
            ref, [jobsProvider, teamProvider, autoDispatchProvider]),
        children: [
          AppCard(
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Automatic dispatch',
                          style: AppText.body(16, weight: FontWeight.w700)),
                      Text(
                        auto.hasError && !auto.hasValue
                            ? '${auto.error}'
                            : auto.valueOrNull == false
                                ? 'Off. Assign each pickup yourself.'
                                : 'Offers new pickups to the nearest free rider.',
                        style: AppText.body(14, color: AppColors.textSoft),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Semantics(
                  label: 'Automatic dispatch',
                  child: Switch(
                    value: auto.valueOrNull ?? false,
                    activeTrackColor: AppColors.green,
                    onChanged:
                        _switching || !auto.hasValue ? null : _setAuto,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          AsyncView(
            value: ref.watch(jobsProvider),
            onRetry: reload,
            builder: (jobs) {
              final waiting = jobs
                  .where(
                      (job) => job.shipment.status == ShipmentStatus.booked)
                  .toList();
              final moving = jobs
                  .where((job) =>
                      job.shipment.status != ShipmentStatus.booked &&
                      !job.shipment.status.isClosed)
                  .toList();
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionTitle(waiting.isEmpty
                      ? 'Waiting for a rider'
                      : 'Waiting for a rider (${waiting.length})'),
                  if (waiting.isEmpty)
                    const Notice('Every pickup has a rider.',
                        tone: Tone.good),
                  for (final job in waiting)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: AppCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            RouteEnds(job.shipment),
                            const SizedBox(height: 10),
                            Text(
                              Fmt.window(job.shipment.windowStart,
                                  job.shipment.windowEnd),
                              style:
                                  AppText.body(14, weight: FontWeight.w600),
                            ),
                            Text(
                              '${job.shipment.weightLbs.toStringAsFixed(1)} lb, ${job.shipment.dimensions}',
                              style: AppText.body(14,
                                  color: AppColors.textSoft),
                            ),
                            const SizedBox(height: 14),
                            FilledButton(
                              onPressed: () => showFormSheet(
                                  context, _AssignRider(job)),
                              child: const Text('Assign a rider'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (moving.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    const SectionTitle('On the move'),
                    for (final job in moving)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: ShipmentCard(job.shipment),
                      ),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class _AssignRider extends ConsumerStatefulWidget {
  const _AssignRider(this.job);

  final PickupJob job;

  @override
  ConsumerState<_AssignRider> createState() => _AssignRiderState();
}

class _AssignRiderState extends ConsumerState<_AssignRider> {
  String? _busyId;
  String? _error;

  Future<void> _assign(TeamMember rider) async {
    setState(() {
      _busyId = rider.user.id;
      _error = null;
    });
    try {
      await ref.read(logisticsApiProvider).assignRider(
          widget.job.shipment.id,
          rider.user.id,
          widget.job.scheduledAt ?? widget.job.shipment.windowStart);
      ref
        ..invalidate(jobsProvider)
        ..invalidate(teamProvider)
        ..invalidate(shipmentsProvider)
        ..invalidate(reportProvider);
      if (!mounted) return;
      showMessage(context, '${rider.user.name} is on it');
      Navigator.pop(context);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Assign a rider', style: AppText.display(24)),
          const SizedBox(height: 4),
          Text('Only riders who are online and free can take this pickup.',
              style: AppText.body(14.5, color: AppColors.textSoft)),
          const SizedBox(height: 16),
          if (_error != null) ...[
            Notice(_error!, tone: Tone.bad),
            const SizedBox(height: 12),
          ],
          AsyncView(
            value: ref.watch(teamProvider),
            onRetry: () => ref.invalidate(teamProvider),
            builder: (team) {
              final riders = team
                  .where((member) => member.user.role == UserRole.rider)
                  .toList()
                ..sort((a, b) =>
                    (b.canTakeJob ? 1 : 0).compareTo(a.canTakeJob ? 1 : 0));
              if (riders.isEmpty) {
                return const Notice('Add a rider under Team first.');
              }
              return GroupCard(children: [
                for (final rider in riders)
                  MenuRow(
                    icon: Icons.two_wheeler_rounded,
                    iconColor: rider.canTakeJob
                        ? AppColors.green
                        : AppColors.navy300,
                    title: rider.user.name,
                    subtitle: riderState(rider),
                    onTap: rider.canTakeJob && _busyId == null
                        ? () => _assign(rider)
                        : null,
                    trailing: _busyId == rider.user.id
                        ? const SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2.4, color: AppColors.navy500),
                          )
                        : null,
                  ),
              ]);
            },
          ),
        ],
      );
}

String riderState(TeamMember member) => member.isSuspended
    ? 'Suspended'
    : !member.isOnline
        ? 'Offline'
        : member.isBusy
            ? 'On a job'
            : 'Free now';

String roleName(UserRole role) => switch (role) {
      UserRole.rider => 'Rider',
      UserRole.staff => 'Warehouse',
      UserRole.admin => 'Admin',
      UserRole.customer => 'Customer',
    };

class _TeamTab extends ConsumerWidget {
  const _TeamTab();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final me = ref.watch(authProvider).user;
    return PageBody(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
      onRefresh: () => refreshAll(ref, [teamProvider]),
      children: [
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => showFormSheet(context, const _AddMember()),
            child: const Text('Add a team member'),
          ),
        ),
        const SizedBox(height: 8),
        AsyncView(
          value: ref.watch(teamProvider),
          onRetry: () => ref.invalidate(teamProvider),
          builder: (team) => Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final (title, role) in const [
                ('Riders', UserRole.rider),
                ('Warehouse', UserRole.staff),
                ('Admins', UserRole.admin),
              ])
                if (team.any((member) => member.user.role == role)) ...[
                  SectionTitle(title),
                  GroupCard(children: [
                    for (final member
                        in team.where((member) => member.user.role == role))
                      MenuRow(
                        icon: switch (role) {
                          UserRole.rider => Icons.two_wheeler_rounded,
                          UserRole.staff => Icons.warehouse_outlined,
                          _ => Icons.shield_outlined,
                        },
                        title: member.user.name,
                        subtitle: member.user.email,
                        // You can't suspend or delete yourself.
                        onTap: member.user.id == me?.id
                            ? null
                            : () => showFormSheet(
                                context, _ManageMember(member)),
                        trailing: member.isSuspended
                            ? const Pill('Suspended', tone: Tone.bad)
                            : role == UserRole.rider
                                ? Pill(riderState(member),
                                    tone: member.canTakeJob
                                        ? Tone.good
                                        : Tone.neutral)
                                : null,
                      ),
                  ]),
                ],
            ],
          ),
        ),
      ],
    );
  }
}

class _ManageMember extends ConsumerStatefulWidget {
  const _ManageMember(this.member);

  final TeamMember member;

  @override
  ConsumerState<_ManageMember> createState() => _ManageMemberState();
}

class _ManageMemberState extends ConsumerState<_ManageMember> {
  bool _busy = false;
  String? _error;

  Future<void> _run(Future<void> Function() action, String done) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      ref.invalidate(teamProvider);
      if (!mounted) return;
      showMessage(context, done);
      Navigator.pop(context);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _delete() async {
    final member = widget.member.user;
    final sure = await confirmAction(
      context,
      title: 'Delete ${member.name}?',
      message: 'Their account is removed for good. This can’t be undone.',
      confirm: 'Delete account',
    );
    if (!sure || !mounted) return;
    await _run(
        () => ref.read(logisticsApiProvider).deleteTeamMember(member.id),
        '${member.name} deleted');
  }

  @override
  Widget build(BuildContext context) {
    final member = widget.member;
    final user = member.user;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(user.name, style: AppText.display(24)),
        Text('${roleName(user.role)}, ${user.email}',
            style: AppText.body(14.5, color: AppColors.textSoft)),
        const SizedBox(height: 18),
        if (_error != null) ...[
          Notice(_error!, tone: Tone.bad),
          const SizedBox(height: 12),
        ],
        if (user.phone?.isNotEmpty ?? false) ...[
          OutlinedButton(
            onPressed: () => openLink(context, phoneLink(user.phone!)),
            child: Text('Call ${user.phone}'),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton(
          onPressed: _busy
              ? null
              : () => _run(
                    () => ref
                        .read(logisticsApiProvider)
                        .setSuspended(user.id, !member.isSuspended),
                    member.isSuspended
                        ? '${user.name} can sign in again'
                        : '${user.name} suspended',
                  ),
          child: Text(
              member.isSuspended ? 'Restore access' : 'Suspend access'),
        ),
        const SizedBox(height: 4),
        TextButton(
          style: TextButton.styleFrom(foregroundColor: AppColors.red),
          onPressed: _busy ? null : _delete,
          child: const Text('Delete account'),
        ),
      ],
    );
  }
}

class _AddMember extends ConsumerStatefulWidget {
  const _AddMember();

  @override
  ConsumerState<_AddMember> createState() => _AddMemberState();
}

class _AddMemberState extends ConsumerState<_AddMember> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _phone = TextEditingController();
  final _capacity = TextEditingController(text: '50');
  String _role = 'rider';
  String _vehicle = 'van';
  bool _busy = false;
  String? _error;
  (String?, bool)? _created;

  @override
  void dispose() {
    for (final controller in [_name, _email, _phone, _capacity]) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final created = await ref.read(logisticsApiProvider).addTeamMember({
        'name': _name.text.trim(),
        'email': _email.text.trim(),
        'phone': _phone.text.trim(),
        'role': _role,
        if (_role == 'rider') ...{
          'vehicleType': _vehicle,
          'weightCapacityKg': double.parse(_capacity.text),
        },
      });
      ref.invalidate(teamProvider);
      if (mounted) setState(() => _created = created);
    } catch (error) {
      if (mounted) setState(() => _error = '$error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _choices(
          Map<String, String> options, String value, ValueChanged<String> set) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final MapEntry(:key, value: label) in options.entries)
              ChoiceTile(
                selected: key == value,
                onTap: () => setState(() => set(key)),
                child: Text(label,
                    style: AppText.body(14, weight: FontWeight.w600)),
              ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (_created case (final password, final emailed)) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${_name.text.trim()} added', style: AppText.display(24)),
          const SizedBox(height: 6),
          Text(
            emailed
                ? 'We emailed a temporary password. They choose their own when they sign in.'
                : 'The email didn’t go out. Share this temporary password privately. They choose their own when they sign in.',
            style: AppText.body(14.5, color: AppColors.textSoft),
          ),
          if (password != null && !emailed) ...[
            const SizedBox(height: 14),
            AppCard(
              onTap: () async {
                await Clipboard.setData(ClipboardData(text: password));
                if (context.mounted) showMessage(context, 'Password copied');
              },
              child: Row(
                children: [
                  Expanded(
                      child: Text(password, style: AppText.code(16))),
                  const Icon(Icons.copy_rounded,
                      size: 20, color: AppColors.navy600),
                ],
              ),
            ),
          ],
          const SizedBox(height: 18),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Done'),
          ),
        ],
      );
    }
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('Add a team member', style: AppText.display(24)),
          const SizedBox(height: 16),
          _choices(
              const {
                'rider': 'Rider',
                'warehouse': 'Warehouse',
                'admin': 'Admin',
              },
              _role,
              (value) => _role = value),
          Field('Full name',
              controller: _name, capitalize: TextCapitalization.words),
          Field('Email',
              controller: _email,
              keyboard: TextInputType.emailAddress,
              validator: Validate.email),
          Field('Phone',
              controller: _phone,
              keyboard: TextInputType.phone,
              validator: Validate.phone),
          if (_role == 'rider') ...[
            _choices(const {'bike': 'Bike', 'van': 'Van', 'truck': 'Truck'},
                _vehicle, (value) => _vehicle = value),
            Field('Carrying capacity, kg',
                controller: _capacity,
                keyboard:
                    const TextInputType.numberWithOptions(decimal: true),
                validator: Validate.positive,
                action: TextInputAction.done),
          ],
          if (_error != null) ...[
            Notice(_error!, tone: Tone.bad),
            const SizedBox(height: 12),
          ],
          BusyButton(label: 'Add member', busy: _busy, onPressed: _save),
        ],
      ),
    );
  }
}
