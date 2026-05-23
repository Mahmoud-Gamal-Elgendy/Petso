import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../../../core/theme/app_colors.dart';

class LostAndFoundPage extends StatelessWidget {
  const LostAndFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Lost & Found Pets')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: FirebaseFirestore.instance
            .collection('lost_found_reports')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString()));
          }
          final reports = snapshot.data?.docs ?? [];
          if (reports.isEmpty) {
            return const Center(child: Text('No lost or found reports yet.'));
          }

          return GridView.builder(
            padding: EdgeInsets.all(20.w),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 16.w,
              mainAxisSpacing: 16.h,
              childAspectRatio: 0.8,
            ),
            itemCount: reports.length,
            itemBuilder: (context, index) {
              final data = reports[index].data();
              final status = data['status'] as String? ?? 'lost';
              final name = data['petName'] as String? ?? 'Unnamed pet';
              final breed = data['breed'] as String? ?? '';
              final distance = data['distanceLabel'] as String? ?? '';
              final photoUrl = data['photoUrl'] as String?;
              final color = status == 'found'
                  ? AppColors.success
                  : AppColors.error;

              return Card(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          color: color.withValues(alpha: 0.1),
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(12),
                          ),
                        ),
                        child: photoUrl == null || photoUrl.isEmpty
                            ? Center(
                                child: Icon(
                                  Icons.pets,
                                  color: color,
                                  size: 40.w,
                                ),
                              )
                            : ClipRRect(
                                borderRadius: const BorderRadius.vertical(
                                  top: Radius.circular(12),
                                ),
                                child: Image.network(
                                  photoUrl,
                                  fit: BoxFit.cover,
                                ),
                              ),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.all(12.w),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${status.toUpperCase()}: $name',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: color,
                              fontSize: 14.sp,
                            ),
                          ),
                          Text(
                            breed,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12.sp),
                          ),
                          if (distance.isNotEmpty) ...[
                            SizedBox(height: 4.h),
                            Row(
                              children: [
                                Icon(
                                  Icons.location_on,
                                  size: 12.w,
                                  color: AppColors.textDisabled,
                                ),
                                Expanded(
                                  child: Text(
                                    distance,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 10.sp,
                                      color: AppColors.textDisabled,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showReportSheet(context),
        backgroundColor: AppColors.error,
        icon: const Icon(Icons.campaign, color: Colors.white),
        label: const Text(
          'Report Missing Pet',
          style: TextStyle(color: Colors.white),
        ),
      ),
    );
  }

  void _showReportSheet(BuildContext context) {
    final nameController = TextEditingController();
    final breedController = TextEditingController();
    final locationController = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.all(20.w),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(labelText: 'Pet name'),
              ),
              SizedBox(height: 12.h),
              TextField(
                controller: breedController,
                decoration: const InputDecoration(labelText: 'Breed'),
              ),
              SizedBox(height: 12.h),
              TextField(
                controller: locationController,
                decoration: const InputDecoration(labelText: 'Location'),
              ),
              SizedBox(height: 16.h),
              ElevatedButton(
                onPressed: () async {
                  if (nameController.text.trim().isEmpty) return;
                  await FirebaseFirestore.instance
                      .collection('lost_found_reports')
                      .add({
                        'petName': nameController.text.trim(),
                        'breed': breedController.text.trim(),
                        'distanceLabel': locationController.text.trim(),
                        'status': 'lost',
                        'createdAt': FieldValue.serverTimestamp(),
                      });
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Submit report'),
              ),
            ],
          ),
        );
      },
    );
  }
}
