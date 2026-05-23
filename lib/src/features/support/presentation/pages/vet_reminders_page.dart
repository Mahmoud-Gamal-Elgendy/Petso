import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:intl/intl.dart';
import 'package:petso/src/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:petso/src/features/auth/presentation/cubit/auth_state.dart';
import 'package:petso/src/features/care/data/smart_care_service.dart';
import 'package:petso/src/features/care/presentation/cubit/care_cubit.dart';
import 'package:petso/src/features/care/presentation/cubit/care_state.dart';

import '../../../../core/theme/app_colors.dart';

class VetRemindersPage extends StatefulWidget {
  const VetRemindersPage({super.key});

  @override
  State<VetRemindersPage> createState() => _VetRemindersPageState();
}

class _VetRemindersPageState extends State<VetRemindersPage> {
  String? _loadedUid;

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final uid = authState is AuthAuthenticated ? authState.user.uid : null;
    if (uid != null && _loadedUid != uid) {
      _loadedUid = uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<CareCubit>().loadCare(uid);
      });
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Smart Reminders')),
      body: BlocBuilder<CareCubit, CareState>(
        builder: (context, state) {
          if (state is CareLoading || state is CareInitial) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is CareError) {
            return _MessageList(
              icon: Icons.cloud_off_outlined,
              title: 'Unable to load reminders',
              detail: state.message,
            );
          }

          final plans = state is CareLoaded ? state.plans : const <CarePlan>[];
          final reminders = plans.expand((plan) => plan.reminders).toList()
            ..sort((a, b) => a.dueAt.compareTo(b.dueAt));
          final wakePeriods = plans.isEmpty
              ? const <WakePeriod>[]
              : plans.first.wakePeriods;

          return RefreshIndicator(
            onRefresh: () async {
              if (uid != null) await context.read<CareCubit>().loadCare(uid);
            },
            child: ListView(
              padding: EdgeInsets.all(20.w),
              children: [
                _WakePeriodPanel(wakePeriods: wakePeriods),
                SizedBox(height: 18.h),
                Text(
                  'Food, water, vaccines, sleep and play',
                  style: Theme.of(
                    context,
                  ).textTheme.headlineMedium?.copyWith(fontSize: 18.sp),
                ),
                SizedBox(height: 12.h),
                if (plans.isEmpty)
                  const _MessageList(
                    icon: Icons.pets_outlined,
                    title: 'No pet schedules yet',
                    detail:
                        'Add a pet first. Petso will save generated reminders to Firebase.',
                  )
                else if (reminders.isEmpty)
                  const _EmptyReminders()
                else
                  ...reminders.map(
                    (reminder) => Padding(
                      padding: EdgeInsets.only(bottom: 12.h),
                      child: _ReminderCard(
                        reminder: reminder,
                        onDone: () {
                          if (uid == null) return;
                          context.read<CareCubit>().completeReminder(
                            uid: uid,
                            reminderId: reminder.id,
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('${reminder.title} completed'),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                SizedBox(height: 10.h),
                ElevatedButton.icon(
                  onPressed: plans.isEmpty || uid == null
                      ? null
                      : () => _showAddReminderSheet(uid: uid, plans: plans),
                  icon: const Icon(Icons.add_alert_outlined),
                  label: const Text('Add custom reminder'),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Future<void> _showAddReminderSheet({
    required String uid,
    required List<CarePlan> plans,
  }) async {
    final formKey = GlobalKey<FormState>();

    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        // Controllers are created and disposed inside the sheet's StatefulBuilder
        // so their lifecycle is tied to the sheet widget tree, not the outer method.
        return _AddReminderSheetContent(
          formKey: formKey,
          uid: uid,
          plans: plans,
        );
      },
    );
  }
}

class _WakePeriodPanel extends StatelessWidget {
  final List<WakePeriod> wakePeriods;

  const _WakePeriodPanel({required this.wakePeriods});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Two wake periods',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontSize: 18.sp),
            ),
            SizedBox(height: 10.h),
            if (wakePeriods.isEmpty)
              const Text('Wake periods appear after a pet is added.')
            else
              ...wakePeriods.map(
                (period) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(
                    Icons.wb_sunny_outlined,
                    color: AppColors.primary,
                  ),
                  title: Text(period.label),
                  subtitle: Text(
                    '${DateFormat('h:mm a').format(period.startsAt)} - '
                    '${DateFormat('h:mm a').format(period.endsAt)}',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _ReminderCard extends StatelessWidget {
  final CareReminder reminder;
  final VoidCallback onDone;

  const _ReminderCard({required this.reminder, required this.onDone});

  @override
  Widget build(BuildContext context) {
    final color = reminder.urgent ? AppColors.error : _typeColor(reminder.type);

    return Card(
      child: Container(
        decoration: BoxDecoration(
          border: Border(left: BorderSide(color: color, width: 4)),
        ),
        child: ListTile(
          leading: CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.12),
            child: Icon(_typeIcon(reminder.type), color: color),
          ),
          title: Text(
            reminder.title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            '${reminder.petName} - ${reminder.detail}\n'
            '${DateFormat('EEE, h:mm a').format(reminder.dueAt)}',
          ),
          isThreeLine: true,
          trailing: IconButton(
            tooltip: 'Mark done',
            onPressed: onDone,
            icon: const Icon(Icons.check_circle_outline),
          ),
        ),
      ),
    );
  }

  Color _typeColor(CareReminderType type) {
    return switch (type) {
      CareReminderType.food => AppColors.primary,
      CareReminderType.water => AppColors.info,
      CareReminderType.vaccine => AppColors.warning,
      CareReminderType.play => AppColors.secondary,
      CareReminderType.sleep => Colors.indigo,
      CareReminderType.wake => AppColors.success,
      CareReminderType.vet => AppColors.error,
    };
  }

  IconData _typeIcon(CareReminderType type) {
    return switch (type) {
      CareReminderType.food => Icons.restaurant,
      CareReminderType.water => Icons.water_drop_outlined,
      CareReminderType.vaccine => Icons.vaccines_outlined,
      CareReminderType.play => Icons.sports_tennis,
      CareReminderType.sleep => Icons.bedtime_outlined,
      CareReminderType.wake => Icons.alarm,
      CareReminderType.vet => Icons.local_hospital_outlined,
    };
  }
}

class _MessageList extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;

  const _MessageList({
    required this.icon,
    required this.title,
    required this.detail,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          children: [
            Icon(icon, size: 48.w, color: AppColors.secondary),
            SizedBox(height: 12.h),
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            SizedBox(height: 8.h),
            Text(detail, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

class _EmptyReminders extends StatelessWidget {
  const _EmptyReminders();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          children: [
            Icon(Icons.task_alt, size: 48.w, color: AppColors.success),
            SizedBox(height: 12.h),
            Text(
              'All clear',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            const Text('Every scheduled care item has been completed.'),
          ],
        ),
      ),
    );
  }
}

/// A StatefulWidget that owns its own [TextEditingController]s so they are
/// disposed when the bottom sheet is removed from the tree — not after the
/// sheet's close animation finishes.
class _AddReminderSheetContent extends StatefulWidget {
  final GlobalKey<FormState> formKey;
  final String uid;
  final List<CarePlan> plans;

  const _AddReminderSheetContent({
    required this.formKey,
    required this.uid,
    required this.plans,
  });

  @override
  State<_AddReminderSheetContent> createState() =>
      _AddReminderSheetContentState();
}

class _AddReminderSheetContentState extends State<_AddReminderSheetContent> {
  late final TextEditingController _titleController;
  late final TextEditingController _detailController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _detailController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _detailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        20.w,
        8.h,
        20.w,
        MediaQuery.of(context).viewInsets.bottom + 20.h,
      ),
      child: Form(
        key: widget.formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Custom reminder',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontSize: 20.sp),
            ),
            SizedBox(height: 16.h),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Title'),
              validator: (value) => value == null || value.trim().isEmpty
                  ? 'Title is required'
                  : null,
            ),
            SizedBox(height: 12.h),
            TextFormField(
              controller: _detailController,
              decoration: const InputDecoration(labelText: 'Details'),
              minLines: 2,
              maxLines: 3,
            ),
            SizedBox(height: 16.h),
            ElevatedButton(
              onPressed: () {
                if (!widget.formKey.currentState!.validate() ||
                    widget.plans.isEmpty) {
                  return;
                }
                final firstPet = widget.plans.first.pet;
                final reminder = CareReminder(
                  id: '',
                  petId: firstPet.id,
                  petName: firstPet.name,
                  type: CareReminderType.vet,
                  title: _titleController.text.trim(),
                  detail: _detailController.text.trim().isEmpty
                      ? 'Manual care reminder'
                      : _detailController.text.trim(),
                  dueAt: DateTime.now().add(const Duration(hours: 1)),
                );
                context.read<CareCubit>().createReminder(
                  uid: widget.uid,
                  reminder: reminder,
                );
                Navigator.pop(context);
              },
              child: const Text('Save reminder'),
            ),
          ],
        ),
      ),
    );
  }
}
