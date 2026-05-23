import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';

class AdoptionTrackerPage extends StatelessWidget {
  const AdoptionTrackerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('My Applications')),
      body: uid == null
          ? const Center(child: Text('Login is required to view applications.'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('applications')
                  .orderBy('submittedAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text(snapshot.error.toString()));
                }
                final applications = snapshot.data?.docs ?? [];
                if (applications.isEmpty) {
                  return const Center(
                    child: Text('No adoption applications yet.'),
                  );
                }

                return ListView.separated(
                  padding: EdgeInsets.all(20.w),
                  itemCount: applications.length,
                  separatorBuilder: (context, index) => SizedBox(height: 12.h),
                  itemBuilder: (context, index) {
                    final data = applications[index].data();
                    final status = data['status'] as String? ?? 'submitted';
                    final petName = data['petName'] as String? ?? 'Pet';
                    return Card(
                      child: Padding(
                        padding: EdgeInsets.all(16.w),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    petName,
                                    overflow: TextOverflow.ellipsis,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineMedium
                                        ?.copyWith(fontSize: 18.sp),
                                  ),
                                ),
                                _buildStatusChip(status, _statusColor(status)),
                              ],
                            ),
                            SizedBox(height: 12.h),
                            Text(
                              'Submitted ${_formatDate(data['submittedAt'])}',
                            ),
                            SizedBox(height: 24.h),
                            _buildTimeline(context, status),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
    );
  }

  Widget _buildStatusChip(String label, Color color) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12.sp,
        ),
      ),
    );
  }

  Widget _buildTimeline(BuildContext context, String status) {
    final steps = ['submitted', 'under_review', 'approved', 'completed'];
    final activeIndex = steps.indexOf(status).clamp(0, steps.length - 1);
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          _buildTimelineStep(
            context,
            _label(steps[i]),
            i <= activeIndex,
            i == steps.length - 1,
          ),
      ],
    );
  }

  Widget _buildTimelineStep(
    BuildContext context,
    String title,
    bool isDone,
    bool isLast,
  ) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Column(
          children: [
            Container(
              width: 20.w,
              height: 20.w,
              decoration: BoxDecoration(
                color: isDone ? AppColors.success : Colors.grey[300],
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 2),
              ),
              child: isDone
                  ? Icon(Icons.check, size: 12.w, color: Colors.white)
                  : null,
            ),
            if (!isLast)
              Container(
                width: 2.w,
                height: 40.h,
                color: isDone ? AppColors.success : Colors.grey[300],
              ),
          ],
        ),
        SizedBox(width: 16.w),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: isDone ? AppColors.textHeading : AppColors.textDisabled,
            ),
          ),
        ),
      ],
    );
  }

  String _label(String status) {
    return switch (status) {
      'submitted' => 'Submitted',
      'under_review' => 'Under Review',
      'approved' => 'Approved / Meet & Greet',
      'completed' => 'Completed',
      _ => status,
    };
  }

  Color _statusColor(String status) {
    return switch (status) {
      'completed' => AppColors.success,
      'approved' => AppColors.secondary,
      'under_review' => AppColors.warning,
      _ => AppColors.info,
    };
  }

  String _formatDate(dynamic value) {
    if (value is Timestamp) {
      final date = value.toDate();
      return '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    }
    return '';
  }
}
