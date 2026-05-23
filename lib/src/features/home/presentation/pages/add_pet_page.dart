import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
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
                    height: 128.h,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_outlined),
                        Text(
                          'Photos and videos can be attached after approval',
                        ),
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
