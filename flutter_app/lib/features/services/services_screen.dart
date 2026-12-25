import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../app/theme/app_colors.dart';
import '../../app/theme/app_theme.dart';
import '../../core/services_catalog.dart';
import '../../widgets/ui.dart';

class ServicesScreen extends ConsumerWidget {
  const ServicesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => Scaffold(
        appBar: AppBar(title: const Text('Services'), toolbarHeight: 64),
        body: PageBody(
          children: [
            Text('Walk in any day, or book a time and skip the wait.',
                style: AppText.body(15, color: AppColors.textSoft)),
            const SizedBox(height: 16),
            GroupCard(children: [
              for (final service in storeServices)
                InkWell(
                  onTap: () => context.push('/visit?service=${service.id}'),
                  child: Padding(
                    padding: const EdgeInsets.all(18),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        IconTile(service.icon),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(service.title,
                                  style: AppText.body(15.5,
                                      weight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(service.description,
                                  style: AppText.body(13.5,
                                      color: AppColors.textSoft)),
                              const SizedBox(height: 6),
                              Text(service.price,
                                  style: AppText.body(13.5,
                                      color: AppColors.navy600,
                                      weight: FontWeight.w700)),
                            ],
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.only(left: 4, top: 10),
                          child: Icon(Icons.chevron_right_rounded,
                              color: AppColors.navy300),
                        ),
                      ],
                    ),
                  ),
                ),
            ]),
            const SizedBox(height: 20),
            const SectionTitle('Private mailboxes'),
            Text(
                'A real street address, not a P.O. box. \$0 for now on every plan.',
                style: AppText.body(14.5, color: AppColors.textSoft)),
            const SizedBox(height: 14),
            for (final plan in mailboxPlans)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _PlanCard(plan),
              ),
            OutlinedButton(
              onPressed: () => context.push('/mailbox'),
              child: const Text('Request a mailbox'),
            ),
            const SizedBox(height: 20),
            const SectionTitle('Good to know'),
            GroupCard(children: [
              for (final (question, answer) in faqs)
                Theme(
                  data: Theme.of(context)
                      .copyWith(dividerColor: Colors.transparent),
                  child: ExpansionTile(
                    tilePadding: const EdgeInsets.symmetric(horizontal: 18),
                    childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                    iconColor: AppColors.navy600,
                    collapsedIconColor: AppColors.navy300,
                    expandedAlignment: Alignment.topLeft,
                    title: Text(question,
                        style:
                            AppText.body(14.5, weight: FontWeight.w600)),
                    children: [
                      Text(answer,
                          style:
                              AppText.body(14, color: AppColors.textSoft)),
                    ],
                  ),
                ),
            ]),
          ],
        ),
      );
}

class _PlanCard extends StatelessWidget {
  const _PlanCard(this.plan);

  final MailboxPlan plan;

  @override
  Widget build(BuildContext context) => AppCard(
        borderColor: plan.popular ? AppColors.navy600 : AppColors.line,
        borderWidth: plan.popular ? 1.8 : 1,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(plan.title,
                      style: AppText.display(18, weight: FontWeight.w600)),
                ),
                if (plan.popular) const Pill('Most popular'),
              ],
            ),
            Text(plan.pitch,
                style: AppText.body(13.5, color: AppColors.textSoft)),
            const SizedBox(height: 10),
            for (final feature in plan.features)
              Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(Icons.check_rounded,
                          size: 17, color: AppColors.green),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                        child: Text(feature, style: AppText.body(13.5))),
                  ],
                ),
              ),
          ],
        ),
      );
}
