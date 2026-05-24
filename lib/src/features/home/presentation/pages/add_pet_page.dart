import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:petso/src/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:petso/src/features/auth/presentation/cubit/auth_state.dart';
import 'package:petso/src/features/care/data/smart_care_service.dart';
import 'package:petso/src/features/care/presentation/cubit/care_cubit.dart';

class AddPetPage extends StatefulWidget {
  const AddPetPage({super.key});

  @override
  State<AddPetPage> createState() => _AddPetPageState();
}

class _AddPetPageState extends State<AddPetPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _breedController = TextEditingController();
  final _ageController = TextEditingController();
  final _weightController = TextEditingController();
  final _traitsController = TextEditingController();
  final _descriptionController = TextEditingController();

  int _currentStep = 0;
  String _selectedCategory = 'Dog';
  String _selectedGender = 'Male';
  bool _submitting = false;

  final List<String> _categories = ['Dog', 'Cat', 'Bird', 'Rabbit', 'Other'];
  final List<String> _genders = ['Male', 'Female', 'Unknown'];

  File? _imageFile;
  File? _videoFile;
  String? _mediaError;

  Future<void> _pickMedia(bool isVideo) async {
    final picker = ImagePicker();

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 32.h),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              isVideo ? 'Choose Video Source' : 'Choose Photo Source',
              style: Theme.of(
                ctx,
              ).textTheme.headlineMedium?.copyWith(fontSize: 18.sp),
            ),
            SizedBox(height: 16.h),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: Text(
                isVideo ? 'Select video from gallery' : 'Choose from gallery',
              ),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt_outlined),
              title: Text(isVideo ? 'Record a video' : 'Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera),
            ),
          ],
        ),
      ),
    );

    if (source == null) return;

    try {
      XFile? pickedFile;
      if (isVideo) {
        pickedFile = await picker.pickVideo(
          source: source,
          maxDuration: const Duration(seconds: 30),
        );
      } else {
        pickedFile = await picker.pickImage(source: source, imageQuality: 85);
      }

      if (pickedFile == null) return;

      final file = File(pickedFile.path);
      final sizeInBytes = await file.length();
      final sizeInMb = sizeInBytes / (1024 * 1024);

      if (isVideo) {
        if (sizeInMb > 15.0) {
          setState(() {
            _mediaError =
                'Video is too large (${sizeInMb.toStringAsFixed(1)}MB). Max size is 15MB.';
          });
          return;
        }
        setState(() {
          _videoFile = file;
          _mediaError = null;
        });
      } else {
        if (sizeInMb > 5.0) {
          setState(() {
            _mediaError =
                'Photo is too large (${sizeInMb.toStringAsFixed(1)}MB). Max size is 5MB.';
          });
          return;
        }
        setState(() {
          _imageFile = file;
          _mediaError = null;
        });
      }
    } catch (e) {
      setState(() {
        _mediaError = 'Error selecting file: $e';
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _ageController.dispose();
    _weightController.dispose();
    _traitsController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (_currentStep < 2) {
      if (_currentStep == 0 && !_validateBasics()) return;
      setState(() => _currentStep += 1);
      return;
    }

    if (!_formKey.currentState!.validate()) return;
    final authState = context.read<AuthCubit>().state;
    if (authState is! AuthAuthenticated) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Login is required before adding a pet')),
      );
      return;
    }
    setState(() => _submitting = true);
    final now = DateTime.now();
    final pet = PetCareProfile(
      id: '',
      ownerId: authState.user.uid,
      name: _nameController.text.trim(),
      species: _selectedCategory,
      breed: _breedController.text.trim(),
      gender: _selectedGender,
      description: _descriptionController.text.trim(),
      ageMonths: int.parse(_ageController.text.trim()),
      weightKg: double.parse(_weightController.text.trim()),
      traits: _traitsController.text
          .split(',')
          .map((trait) => trait.trim())
          .where((trait) => trait.isNotEmpty)
          .toList(),
      lastFedAt: now,
      lastWaterAt: now,
      lastPlayAt: now,
      lastSleepAt: now,
      nextVaccineAt: now.add(const Duration(days: 30)),
      createdAt: now,
      adoptionStatus: 'available',
    );
    await context.read<CareCubit>().createPet(
      uid: authState.user.uid,
      pet: pet,
      imageFile: _imageFile,
      videoFile: _videoFile,
    );
    if (!mounted) return;
    setState(() => _submitting = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('${_nameController.text.trim()} was saved to Firebase'),
      ),
    );
    context.pop();
  }

  bool _validateBasics() {
    return _nameController.text.trim().length >= 2;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('List your Pet')),
      body: Form(
        key: _formKey,
        child: Stepper(
          type: StepperType.horizontal,
          currentStep: _currentStep,
          onStepContinue: _submitting ? null : _continue,
          onStepCancel: _currentStep == 0
              ? null
              : () => setState(() => _currentStep -= 1),
          controlsBuilder: (context, details) {
            return Padding(
              padding: EdgeInsets.only(top: 20.h),
              child: Row(
                children: [
                  Expanded(
                    child: ElevatedButton(
                      onPressed: details.onStepContinue,
                      child: _submitting
                          ? SizedBox(
                              width: 20.w,
                              height: 20.w,
                              child: const CircularProgressIndicator(
                                strokeWidth: 2,
                              ),
                            )
                          : Text(_currentStep == 2 ? 'Submit' : 'Continue'),
                    ),
                  ),
                  if (_currentStep > 0) ...[
                    SizedBox(width: 12.w),
                    OutlinedButton(
                      onPressed: details.onStepCancel,
                      child: const Text('Back'),
                    ),
                  ],
                ],
              ),
            );
          },
          steps: [
            Step(
              title: const Text('Basics'),
              isActive: _currentStep >= 0,
              state: _currentStep > 0 ? StepState.complete : StepState.indexed,
              content: Column(
                children: [
                  TextFormField(
                    controller: _nameController,
                    decoration: const InputDecoration(
                      labelText: 'Pet Name',
                      hintText: 'Enter pet name',
                    ),
                    validator: (value) =>
                        value == null || value.trim().length < 2
                        ? 'Enter at least 2 characters'
                        : null,
                  ),
                  SizedBox(height: 16.h),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedCategory,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: _categories
                        .map(
                          (category) => DropdownMenuItem(
                            value: category,
                            child: Text(category),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedCategory = value ?? 'Dog'),
                  ),
                ],
              ),
            ),
            Step(
              title: const Text('Details'),
              isActive: _currentStep >= 1,
              state: _currentStep > 1 ? StepState.complete : StepState.indexed,
              content: Column(
                children: [
                  TextFormField(
                    controller: _breedController,
                    decoration: const InputDecoration(
                      labelText: 'Breed',
                      hintText: 'e.g. Golden Retriever',
                    ),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Breed is required'
                        : null,
                  ),
                  SizedBox(height: 16.h),
                  TextFormField(
                    controller: _ageController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Age in months',
                      hintText: 'e.g. 24',
                    ),
                    validator: (value) {
                      final age = int.tryParse(value ?? '');
                      if (age == null || age < 0 || age > 360) {
                        return 'Enter a valid age';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 16.h),
                  TextFormField(
                    controller: _weightController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(
                      labelText: 'Weight in kg',
                      hintText: 'e.g. 12.5',
                    ),
                    validator: (value) {
                      final weight = double.tryParse(value ?? '');
                      if (weight == null || weight <= 0 || weight > 120) {
                        return 'Enter a valid weight';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 16.h),
                  DropdownButtonFormField<String>(
                    initialValue: _selectedGender,
                    decoration: const InputDecoration(labelText: 'Gender'),
                    items: _genders
                        .map(
                          (gender) => DropdownMenuItem(
                            value: gender,
                            child: Text(gender),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setState(() => _selectedGender = value ?? 'Unknown'),
                  ),
                  SizedBox(height: 16.h),
                  TextFormField(
                    controller: _traitsController,
                    decoration: const InputDecoration(
                      labelText: 'Traits',
                      hintText: 'friendly, active, calm',
                    ),
                  ),
                ],
              ),
            ),
            Step(
              title: const Text('Care'),
              isActive: _currentStep >= 2,
              content: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(16.w),
                    decoration: BoxDecoration(
                      color: Theme.of(context)
                          .colorScheme
                          .surfaceContainerHighest
                          .withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: Theme.of(
                          context,
                        ).colorScheme.outlineVariant.withValues(alpha: 0.5),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Attach Media',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16.sp,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        Text(
                          'Add a photo (max 5MB) or a short video (max 15MB)',
                          style: TextStyle(
                            fontSize: 12.sp,
                            color: Theme.of(
                              context,
                            ).colorScheme.onSurfaceVariant,
                          ),
                        ),
                        SizedBox(height: 16.h),
                        Row(
                          children: [
                            // PHOTO PICKER / PREVIEW
                            Expanded(
                              child: _imageFile == null
                                  ? InkWell(
                                      onTap: () => _pickMedia(false),
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        height: 100.h,
                                        decoration: BoxDecoration(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.surfaceContainerHighest,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.outlineVariant,
                                            style: BorderStyle.solid,
                                          ),
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.add_a_photo_outlined,
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.primary,
                                              size: 28.w,
                                            ),
                                            SizedBox(height: 8.h),
                                            Text(
                                              'Add Photo',
                                              style: TextStyle(
                                                fontSize: 12.sp,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  : Stack(
                                      children: [
                                        Container(
                                          height: 100.h,
                                          width: double.infinity,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            image: DecorationImage(
                                              image: FileImage(_imageFile!),
                                              fit: BoxFit.cover,
                                            ),
                                          ),
                                        ),
                                        Container(
                                          height: 100.h,
                                          width: double.infinity,
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            gradient: LinearGradient(
                                              begin: Alignment.bottomCenter,
                                              end: Alignment.topCenter,
                                              colors: [
                                                Colors.black.withValues(
                                                  alpha: 0.6,
                                                ),
                                                Colors.transparent,
                                              ],
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          bottom: 8.h,
                                          left: 8.w,
                                          child: Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 6.w,
                                              vertical: 2.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withValues(
                                                alpha: 0.6,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: FutureBuilder<int>(
                                              future: _imageFile!.length(),
                                              builder: (context, snapshot) {
                                                final kb =
                                                    (snapshot.data ?? 0) / 1024;
                                                final mb = kb / 1024;
                                                final sizeStr = mb > 1.0
                                                    ? '${mb.toStringAsFixed(1)} MB'
                                                    : '${kb.toStringAsFixed(0)} KB';
                                                return Text(
                                                  sizeStr,
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 10.sp,
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          top: 4.h,
                                          right: 4.w,
                                          child: CircleAvatar(
                                            radius: 14.r,
                                            backgroundColor: Colors.black
                                                .withValues(alpha: 0.6),
                                            child: IconButton(
                                              icon: Icon(
                                                Icons.close,
                                                color: Colors.white,
                                                size: 12.w,
                                              ),
                                              padding: EdgeInsets.zero,
                                              onPressed: () => setState(
                                                () => _imageFile = null,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                            SizedBox(width: 12.w),
                            // VIDEO PICKER / PREVIEW
                            Expanded(
                              child: _videoFile == null
                                  ? InkWell(
                                      onTap: () => _pickMedia(true),
                                      borderRadius: BorderRadius.circular(12),
                                      child: Container(
                                        height: 100.h,
                                        decoration: BoxDecoration(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.surfaceContainerHighest,
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          border: Border.all(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.outlineVariant,
                                            style: BorderStyle.solid,
                                          ),
                                        ),
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(
                                              Icons.video_call_outlined,
                                              color: Theme.of(
                                                context,
                                              ).colorScheme.primary,
                                              size: 28.w,
                                            ),
                                            SizedBox(height: 8.h),
                                            Text(
                                              'Add Video',
                                              style: TextStyle(
                                                fontSize: 12.sp,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    )
                                  : Stack(
                                      children: [
                                        Container(
                                          height: 100.h,
                                          width: double.infinity,
                                          decoration: BoxDecoration(
                                            color: Theme.of(
                                              context,
                                            ).colorScheme.secondaryContainer,
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                          ),
                                          child: Center(
                                            child: Column(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  Icons
                                                      .play_circle_outline_rounded,
                                                  color: Theme.of(context)
                                                      .colorScheme
                                                      .onSecondaryContainer,
                                                  size: 36.w,
                                                ),
                                                SizedBox(height: 4.h),
                                                Text(
                                                  'Short Video Attached',
                                                  textAlign: TextAlign.center,
                                                  style: TextStyle(
                                                    fontSize: 10.sp,
                                                    fontWeight: FontWeight.bold,
                                                    color: Theme.of(context)
                                                        .colorScheme
                                                        .onSecondaryContainer,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          bottom: 8.h,
                                          left: 8.w,
                                          child: Container(
                                            padding: EdgeInsets.symmetric(
                                              horizontal: 6.w,
                                              vertical: 2.h,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black.withValues(
                                                alpha: 0.6,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(4),
                                            ),
                                            child: FutureBuilder<int>(
                                              future: _videoFile!.length(),
                                              builder: (context, snapshot) {
                                                final mb =
                                                    (snapshot.data ?? 0) /
                                                    (1024 * 1024);
                                                return Text(
                                                  '${mb.toStringAsFixed(1)} MB',
                                                  style: TextStyle(
                                                    color: Colors.white,
                                                    fontSize: 10.sp,
                                                  ),
                                                );
                                              },
                                            ),
                                          ),
                                        ),
                                        Positioned(
                                          top: 4.h,
                                          right: 4.w,
                                          child: CircleAvatar(
                                            radius: 14.r,
                                            backgroundColor: Colors.black
                                                .withValues(alpha: 0.6),
                                            child: IconButton(
                                              icon: Icon(
                                                Icons.close,
                                                color: Colors.white,
                                                size: 12.w,
                                              ),
                                              padding: EdgeInsets.zero,
                                              onPressed: () => setState(
                                                () => _videoFile = null,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                            ),
                          ],
                        ),
                        if (_mediaError != null) ...[
                          SizedBox(height: 12.h),
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            padding: EdgeInsets.all(8.w),
                            decoration: BoxDecoration(
                              color: Theme.of(context)
                                  .colorScheme
                                  .errorContainer
                                  .withValues(alpha: 0.4),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: Theme.of(context).colorScheme.error,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.error_outline_rounded,
                                  color: Theme.of(context).colorScheme.error,
                                  size: 18.w,
                                ),
                                SizedBox(width: 8.w),
                                Expanded(
                                  child: Text(
                                    _mediaError!,
                                    style: TextStyle(
                                      color: Theme.of(
                                        context,
                                      ).colorScheme.onErrorContainer,
                                      fontSize: 11.sp,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(height: 16.h),
                  TextFormField(
                    controller: _descriptionController,
                    minLines: 4,
                    maxLines: 5,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      hintText:
                          'Temperament, health notes, diet, shelter rules...',
                    ),
                    validator: (value) =>
                        value == null || value.trim().length < 20
                        ? 'Add at least 20 characters'
                        : null,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
