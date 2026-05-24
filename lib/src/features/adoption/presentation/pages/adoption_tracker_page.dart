import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:petso/src/core/notifications/notification_service.dart';
import '../../../../core/theme/app_colors.dart';

class AdoptionTrackerPage extends StatelessWidget {
  const AdoptionTrackerPage({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Adoption Requests'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Sent'),
              Tab(text: 'Received'),
            ],
          ),
        ),
        body: uid == null
            ? const Center(child: Text('Login is required to view requests.'))
            : TabBarView(
                children: [
                  _ApplicationList(uid: uid, received: false),
                  _ApplicationList(uid: uid, received: true),
                ],
              ),
      ),
    );
  }
}

class _ApplicationList extends StatelessWidget {
  final String uid;
  final bool received;

  const _ApplicationList({required this.uid, required this.received});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection(received ? 'receivedApplications' : 'applications')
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
          return Center(
            child: Text(
              received
                  ? 'No adoption requests received yet.'
                  : 'No adoption applications sent yet.',
            ),
          );
        }

        return ListView.separated(
          padding: EdgeInsets.all(20.w),
          itemCount: applications.length,
          separatorBuilder: (context, index) => SizedBox(height: 12.h),
          itemBuilder: (context, index) {
            final doc = applications[index];
            final data = doc.data();
            final status = data['status'] as String? ?? 'submitted';
            final petName = data['petName'] as String? ?? 'Pet';
            final applicantName =
                data['applicantName'] as String? ?? 'Applicant';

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
                            style: Theme.of(context).textTheme.headlineMedium
                                ?.copyWith(fontSize: 18.sp),
                          ),
                        ),
                        _StatusChip(label: status, color: _statusColor(status)),
                      ],
                    ),
                    SizedBox(height: 8.h),
                    Text(
                      received
                          ? 'Requested by $applicantName'
                          : 'Submitted ${_formatDate(data['submittedAt'])}',
                    ),
                    if (received) ...[
                      SizedBox(height: 4.h),
                      Text('Submitted ${_formatDate(data['submittedAt'])}'),
                    ],
                    SizedBox(height: 18.h),
                    _Timeline(status: status),
                    if (received && status == 'submitted') ...[
                      SizedBox(height: 18.h),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () => _reviewRequest(
                                context,
                                ownerId: uid,
                                applicationId: doc.id,
                                data: data,
                                approved: false,
                              ),
                              icon: const Icon(Icons.close),
                              label: const Text('Reject'),
                            ),
                          ),
                          SizedBox(width: 12.w),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _reviewRequest(
                                context,
                                ownerId: uid,
                                applicationId: doc.id,
                                data: data,
                                approved: true,
                              ),
                              icon: const Icon(Icons.check),
                              label: const Text('Approve'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _reviewRequest(
    BuildContext context, {
    required String ownerId,
    required String applicationId,
    required Map<String, dynamic> data,
    required bool approved,
  }) async {
    final applicantId = data['applicantId'] as String? ?? '';
    final petId = data['petId'] as String? ?? '';
    if (applicantId.isEmpty || petId.isEmpty) return;

    final status = approved ? 'approved' : 'rejected';
    final adoptionStatus = approved ? 'adopted' : 'available';
    final firestore = FirebaseFirestore.instance;
    final batch = firestore.batch();

    final ownerApplicationRef = firestore
        .collection('users')
        .doc(ownerId)
        .collection('receivedApplications')
        .doc(applicationId);
    final applicantApplicationRef = firestore
        .collection('users')
        .doc(applicantId)
        .collection('applications')
        .doc(applicationId);
    final publicPetRef = firestore.collection('adoption_pets').doc(petId);
    final ownerPetRef = firestore
        .collection('users')
        .doc(ownerId)
        .collection('pets')
        .doc(petId);

    batch.update(ownerApplicationRef, {
      'status': status,
      'reviewedAt': FieldValue.serverTimestamp(),
    });
    batch.set(applicantApplicationRef, {
      ...data,
      'status': status,
      'reviewedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
    batch.update(publicPetRef, {
      'adoptionStatus': adoptionStatus,
      'approvedApplicantId': approved ? applicantId : FieldValue.delete(),
      'pendingApplicantId': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    batch.update(ownerPetRef, {
      'adoptionStatus': adoptionStatus,
      'approvedApplicantId': approved ? applicantId : FieldValue.delete(),
      'pendingApplicantId': FieldValue.delete(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    await batch.commit();
    await NotificationService.instance.queueUserNotification(
      recipientId: applicantId,
      title: approved
          ? 'Adoption request approved'
          : 'Adoption request rejected',
      body: approved
          ? 'Your request to adopt ${data['petName'] ?? 'this pet'} was approved.'
          : 'Your request to adopt ${data['petName'] ?? 'this pet'} was rejected.',
      type: approved ? 'adoption_approved' : 'adoption_rejected',
      data: {
        'applicationId': applicationId,
        'petId': petId,
        'ownerId': ownerId,
      },
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(approved ? 'Request approved' : 'Request rejected'),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusChip({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Text(
        label.replaceAll('_', ' '),
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.bold,
          fontSize: 12.sp,
        ),
      ),
    );
  }
}

class _Timeline extends StatelessWidget {
  final String status;

  const _Timeline({required this.status});

  @override
  Widget build(BuildContext context) {
    final steps = ['submitted', 'approved', 'completed'];
    final activeIndex = status == 'rejected'
        ? 0
        : steps.indexOf(status).clamp(0, steps.length - 1);
    return Column(
      children: [
        for (var i = 0; i < steps.length; i++)
          _TimelineStep(
            title: _label(steps[i]),
            isDone: i <= activeIndex && status != 'rejected',
            isLast: i == steps.length - 1,
          ),
        if (status == 'rejected')
          const _TimelineStep(title: 'Rejected', isDone: true, isLast: true),
      ],
    );
  }

  String _label(String status) {
    return switch (status) {
      'submitted' => 'Submitted',
      'approved' => 'Approved',
      'completed' => 'Completed',
      _ => status,
    };
  }
}

class _TimelineStep extends StatelessWidget {
  final String title;
  final bool isDone;
  final bool isLast;

  const _TimelineStep({
    required this.title,
    required this.isDone,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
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
}

Color _statusColor(String status) {
  return switch (status) {
    'completed' => AppColors.success,
    'approved' => AppColors.secondary,
    'rejected' => AppColors.error,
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
