import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_colors.dart';

class VerificationPage extends StatefulWidget {
  const VerificationPage({super.key});

  @override
  State<VerificationPage> createState() => _VerificationPageState();
}

class _VerificationPageState extends State<VerificationPage> {
  XFile? _idImage;
  Uint8List? _previewBytes;
  bool _submitting = false;

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final image = await picker.pickImage(source: ImageSource.gallery);
    if (image == null) return;
    final bytes = await image.readAsBytes();
    if (!mounted) return;
    setState(() {
      _idImage = image;
      _previewBytes = bytes;
    });
  }

  Future<void> _submit() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final image = _idImage;
    final bytes = _previewBytes;
    if (uid == null || image == null || bytes == null) return;

    setState(() => _submitting = true);
    try {
      final ref = FirebaseStorage.instance.ref(
        'verification_requests/$uid/${DateTime.now().millisecondsSinceEpoch}_${image.name}',
      );
      await ref.putData(bytes);
      final url = await ref.getDownloadURL();
      await FirebaseFirestore.instance
          .collection('users')
          .doc(uid)
          .collection('verificationRequests')
          .add({
            'documentUrl': url,
            'status': 'pending',
            'submittedAt': FieldValue.serverTimestamp(),
          });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Verification request submitted')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ID Verification')),
      body: Padding(
        padding: EdgeInsets.all(24.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Get Verified Badge',
              style: Theme.of(
                context,
              ).textTheme.displayLarge?.copyWith(fontSize: 24.sp),
            ),
            SizedBox(height: 12.h),
            Text(
              'Verified profiles build trust in the community. Upload a clear photo of your National ID or Passport for review.',
              style: Theme.of(context).textTheme.bodyLarge,
            ),
            SizedBox(height: 32.h),
            GestureDetector(
              onTap: _pickImage,
              child: Container(
                width: double.infinity,
                height: 200.h,
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.textDisabled.withValues(alpha: 0.3),
                  ),
                ),
                child: _previewBytes == null
                    ? Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.cloud_upload_outlined,
                            size: 48.w,
                            color: AppColors.primary,
                          ),
                          SizedBox(height: 12.h),
                          const Text('Tap to upload ID document'),
                        ],
                      )
                    : ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: Image.memory(_previewBytes!, fit: BoxFit.cover),
                      ),
              ),
            ),
            const Spacer(),
            ElevatedButton(
              onPressed: _idImage == null || _submitting ? null : _submit,
              child: _submitting
                  ? const CircularProgressIndicator()
                  : const Text('Submit for Review'),
            ),
            SizedBox(height: 32.h),
          ],
        ),
      ),
    );
  }
}
