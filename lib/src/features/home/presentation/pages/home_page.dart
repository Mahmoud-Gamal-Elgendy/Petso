import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:petso/src/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:petso/src/features/auth/presentation/cubit/auth_state.dart';
import 'package:petso/src/features/care/data/smart_care_service.dart';
import 'package:petso/src/features/care/presentation/cubit/care_cubit.dart';
import 'package:petso/src/features/care/presentation/cubit/care_state.dart';

import '../../../../core/theme/app_colors.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _careService = SmartCareService();
  final _searchController = TextEditingController();
  final _species = ['All', 'Dog', 'Cat'];

  String _selectedSpecies = 'All';
  String? _loadedUid;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;
    if (user != null && _loadedUid != user.uid) {
      _loadedUid = user.uid;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) context.read<CareCubit>().loadCare(user.uid);
      });
    }

    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Hello,', style: Theme.of(context).textTheme.bodyMedium),
            Text(
              user?.name ?? 'Guest',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontSize: 18.sp),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Reminders',
            onPressed: () => context.push('/reminders'),
            icon: const Icon(Icons.notifications_active_outlined),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: () async {
              await context.read<AuthCubit>().logout();
              if (context.mounted) context.go('/login');
            },
            icon: const Icon(Icons.logout_rounded, color: AppColors.error),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          if (user != null) await context.read<CareCubit>().loadCare(user.uid);
        },
        child: BlocBuilder<CareCubit, CareState>(
          builder: (context, state) => _buildBody(context, state),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/add-pet'),
        icon: const Icon(Icons.add),
        label: const Text('List pet'),
      ),
    );
  }

  Widget _buildBody(BuildContext context, CareState state) {
    if (state is CareLoading || state is CareInitial) {
      return const Center(child: CircularProgressIndicator());
    }
    if (state is CareError) {
      return ListView(
        padding: EdgeInsets.all(24.w),
        children: [
          _StateCard(
            icon: Icons.cloud_off_outlined,
            title: 'Care data unavailable',
            detail: state.message,
          ),
          SizedBox(height: 16.h),
          ElevatedButton.icon(
            onPressed: () {
              final authState = context.read<AuthCubit>().state;
              if (authState is AuthAuthenticated) {
                context.read<CareCubit>().loadCare(authState.user.uid);
              }
            },
            icon: const Icon(Icons.refresh),
            label: const Text('Retry'),
          ),
        ],
      );
    }

    final sourcePlans = state is CareLoaded ? state.plans : const <CarePlan>[];
    final adoptionPets = state is CareLoaded
        ? _careService.searchProfiles(
            state.adoptionPets,
            query: _searchController.text,
            species: _selectedSpecies,
          )
        : const <PetCareProfile>[];
    final applicationStatuses = state is CareLoaded
        ? state.applicationStatuses
        : const <String, String>{};
    final favoritePetIds = state is CareLoaded
        ? state.favoritePetIds
        : const <String>{};
    final filteredProfiles = _careService.searchProfiles(
      sourcePlans.map((plan) => plan.pet).toList(),
      query: _searchController.text,
      species: _selectedSpecies,
    );
    final plans = sourcePlans
        .where((plan) => filteredProfiles.any((pet) => pet.id == plan.pet.id))
        .toList();

    return ListView(
      padding: EdgeInsets.all(20.w),
      children: [
        TextField(
          controller: _searchController,
          decoration: const InputDecoration(
            hintText: 'Search pets, breeds, traits...',
            prefixIcon: Icon(Icons.search, color: AppColors.textDisabled),
          ),
        ),
        SizedBox(height: 16.h),
        SizedBox(
          height: 42.h,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemBuilder: (context, index) {
              final species = _species[index];
              final selected = species == _selectedSpecies;
              return ChoiceChip(
                label: Text(species),
                selected: selected,
                avatar: Icon(
                  species == 'Cat' ? Icons.cruelty_free : Icons.pets,
                  size: 18.w,
                ),
                onSelected: (_) => setState(() => _selectedSpecies = species),
              );
            },
            separatorBuilder: (context, index) => SizedBox(width: 8.w),
            itemCount: _species.length,
          ),
        ),
        SizedBox(height: 24.h),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Pets for Adoption',
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontSize: 20.sp),
            ),
            TextButton.icon(
              onPressed: () => context.push('/add-pet'),
              icon: const Icon(Icons.add),
              label: const Text('Offer a pet'),
            ),
          ],
        ),
        SizedBox(height: 12.h),
        if (adoptionPets.isEmpty)
          _StateCard(
            icon: Icons.pets_outlined,
            title: 'No adoption listings yet',
            detail:
                'When users offer pets for adoption, they will appear here for everyone to discover.',
            action: ElevatedButton.icon(
              onPressed: () => context.push('/add-pet'),
              icon: const Icon(Icons.add),
              label: const Text('Offer a pet'),
            ),
          )
        else
          ...adoptionPets.map(
            (pet) => Padding(
              padding: EdgeInsets.only(bottom: 14.h),
              child: _AdoptionPetCard(
                pet: pet,
                requestStatus: applicationStatuses[pet.id],
                isFavorite: favoritePetIds.contains(pet.id),
              ),
            ),
          ),
        SizedBox(height: 24.h),
        Text(
          'My Smart Care',
          style: Theme.of(
            context,
          ).textTheme.headlineMedium?.copyWith(fontSize: 20.sp),
        ),
        SizedBox(height: 12.h),
        if (sourcePlans.isEmpty)
          const _StateCard(
            icon: Icons.insights_outlined,
            title: 'No private care profiles yet',
            detail:
                'Offer a pet for adoption to create its private care schedule too.',
          )
        else if (plans.isEmpty)
          const _StateCard(
            icon: Icons.manage_search,
            title: 'No pets match this search',
            detail: 'Try another name, breed, trait, or category.',
          )
        else ...[
          _DashboardSummary(plans: plans),
          SizedBox(height: 14.h),
          ...plans.map(
            (plan) => Padding(
              padding: EdgeInsets.only(bottom: 14.h),
              child: _PetCareCard(plan: plan),
            ),
          ),
          SizedBox(height: 16.h),
          _QuickActionGrid(
            onReminders: () => context.push('/reminders'),
            onApplications: () => context.push('/applications'),
            onLostFound: () => context.push('/lost-found'),
          ),
        ],
      ],
    );
  }
}

class _AdoptionPetCard extends StatelessWidget {
  final PetCareProfile pet;
  final String? requestStatus;
  final bool isFavorite;

  const _AdoptionPetCard({
    required this.pet,
    required this.requestStatus,
    required this.isFavorite,
  });

  @override
  Widget build(BuildContext context) {
    final authState = context.watch<AuthCubit>().state;
    final user = authState is AuthAuthenticated ? authState.user : null;
    final isOwner = user?.uid == pet.ownerId;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 76.w,
              height: 76.w,
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: pet.imageUrl != null && pet.imageUrl!.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CachedNetworkImage(
                        imageUrl: pet.imageUrl!,
                        fit: BoxFit.cover,
                        placeholder: (context, url) => Center(
                          child: SizedBox(
                            width: 20.w,
                            height: 20.w,
                            child: const CircularProgressIndicator(
                              strokeWidth: 2,
                            ),
                          ),
                        ),
                        errorWidget: (context, url, error) => Icon(
                          Icons.pets,
                          color: AppColors.primary,
                          size: 32.w,
                        ),
                      ),
                    )
                  : Icon(Icons.pets, color: AppColors.primary, size: 32.w),
            ),
            SizedBox(width: 14.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          pet.name,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(
                            context,
                          ).textTheme.headlineMedium?.copyWith(fontSize: 18.sp),
                        ),
                      ),
                      IconButton(
                        tooltip: isFavorite
                            ? 'Remove from favorites'
                            : 'Add to favorites',
                        onPressed: user == null
                            ? null
                            : () => context.read<CareCubit>().toggleFavoritePet(
                                uid: user.uid,
                                pet: pet,
                                isFavorite: isFavorite,
                              ),
                        icon: Icon(
                          isFavorite
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          color: AppColors.secondary,
                        ),
                      ),
                      _StatusPill(text: pet.adoptionStatus),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  Text('${pet.breed} - ${pet.species} - ${pet.gender}'),
                  SizedBox(height: 8.h),
                  Text(
                    pet.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 12.h),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => _showPetDetails(context, pet),

                          ///   icon: const Icon(Icons.info_outline),
                          label: const Text('Details'),
                        ),
                      ),
                      SizedBox(width: 8.w),
                      if (requestStatus != null) ...[
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: user == null || pet.ownerId.isEmpty
                                ? null
                                : () => context.push(
                                    '/chat-detail/${pet.ownerId}',
                                  ),
                            icon: const Icon(Icons.chat_bubble_outline),
                            label: const Text('Chat'),
                          ),
                        ),
                        SizedBox(width: 8.w),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: user == null
                                ? null
                                : () async {
                                    final confirmed = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Withdraw Request'),
                                        content: Text(
                                          'Are you sure you want to withdraw your adoption request for ${pet.name}?',
                                        ),
                                        actions: [
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context, false),
                                            child: const Text('Cancel'),
                                          ),
                                          TextButton(
                                            onPressed: () =>
                                                Navigator.pop(context, true),
                                            child: const Text('Withdraw'),
                                          ),
                                        ],
                                      ),
                                    );
                                    if (confirmed == true && context.mounted) {
                                      await context
                                          .read<CareCubit>()
                                          .deleteAdoptionApplication(
                                            uid: user.uid,
                                            petId: pet.id,
                                            applicantId: user.uid,
                                          );
                                      if (context.mounted) {
                                        ScaffoldMessenger.of(
                                          context,
                                        ).showSnackBar(
                                          SnackBar(
                                            content: Text(
                                              'Your request for ${pet.name} has been withdrawn',
                                            ),
                                          ),
                                        );
                                      }
                                    }
                                  },
                            icon: const Icon(Icons.cancel_outlined),
                            label: const Text('Withdraw'),
                            style: OutlinedButton.styleFrom(
                              foregroundColor: AppColors.error,
                            ),
                          ),
                        ),
                      ] else if (isOwner) ...[
                        if (pet.pendingApplicantId != null &&
                            pet.pendingApplicantId!.isNotEmpty) ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: user == null
                                  ? null
                                  : () async {
                                      final confirmed = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text('Reject Request'),
                                          content: Text(
                                            'Are you sure you want to reject the adoption request for ${pet.name}?',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context, false),
                                              child: const Text('Cancel'),
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context, true),
                                              child: const Text('Reject'),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirmed == true &&
                                          context.mounted) {
                                        await context
                                            .read<CareCubit>()
                                            .updateApplicationStatus(
                                              ownerId: user.uid,
                                              petId: pet.id,
                                              applicantId:
                                                  pet.pendingApplicantId!,
                                              status: 'rejected',
                                            );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Request for ${pet.name} has been rejected',
                                              ),
                                            ),
                                          );
                                        }
                                      }
                                    },
                              icon: const Icon(Icons.close),
                              label: const Text('Reject'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                              ),
                            ),
                          ),
                          SizedBox(width: 8.w),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: user == null
                                  ? null
                                  : () async {
                                      final confirmed = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text('Approve Request'),
                                          content: Text(
                                            'Are you sure you want to approve the adoption request for ${pet.name}?',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context, false),
                                              child: const Text('Cancel'),
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context, true),
                                              child: const Text('Approve'),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirmed == true &&
                                          context.mounted) {
                                        await context
                                            .read<CareCubit>()
                                            .updateApplicationStatus(
                                              ownerId: user.uid,
                                              petId: pet.id,
                                              applicantId:
                                                  pet.pendingApplicantId!,
                                              status: 'approved',
                                            );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                'Request for ${pet.name} has been approved',
                                              ),
                                            ),
                                          );
                                        }
                                      }
                                    },
                              icon: const Icon(Icons.check),
                              label: const Text('Approve'),
                            ),
                          ),
                        ] else ...[
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: user == null
                                  ? null
                                  : () async {
                                      final confirmed = await showDialog<bool>(
                                        context: context,
                                        builder: (context) => AlertDialog(
                                          title: const Text('Delete Listing'),
                                          content: Text(
                                            'Are you sure you want to remove ${pet.name} from adoption?',
                                          ),
                                          actions: [
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context, false),
                                              child: const Text('Cancel'),
                                            ),
                                            TextButton(
                                              onPressed: () =>
                                                  Navigator.pop(context, true),
                                              child: const Text('Delete'),
                                            ),
                                          ],
                                        ),
                                      );
                                      if (confirmed == true &&
                                          context.mounted) {
                                        await context
                                            .read<CareCubit>()
                                            .deletePet(
                                              uid: user.uid,
                                              petId: pet.id,
                                            );
                                        if (context.mounted) {
                                          ScaffoldMessenger.of(
                                            context,
                                          ).showSnackBar(
                                            SnackBar(
                                              content: Text(
                                                '${pet.name} has been removed from adoption',
                                              ),
                                            ),
                                          );
                                        }
                                      }
                                    },
                              icon: const Icon(Icons.delete_outline),
                              label: const Text('Delete'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.error,
                              ),
                            ),
                          ),
                        ],
                      ] else
                        Expanded(
                          child: ElevatedButton.icon(
                            onPressed: user == null
                                ? null
                                : () async {
                                    final chatId = await context
                                        .read<CareCubit>()
                                        .submitAdoptionApplication(
                                          uid: user.uid,
                                          pet: pet,
                                          applicantName: user.name,
                                        );
                                    if (!context.mounted) return;
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'Application sent for ${pet.name}',
                                        ),
                                      ),
                                    );
                                    if (chatId != null && context.mounted) {
                                      context.push('/chat-detail/$chatId');
                                    }
                                  },
                            icon: const Icon(Icons.volunteer_activism_outlined),
                            label: const Text('Apply'),
                          ),
                        ),
                    ],
                  ),
                  if (requestStatus != null) ...[
                    SizedBox(height: 8.h),
                    _RequestStatusPill(status: requestStatus!),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showPetDetails(BuildContext context, PetCareProfile pet) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.fromLTRB(20.w, 8.h, 20.w, 24.h),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (pet.imageUrl != null && pet.imageUrl!.isNotEmpty)
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: CachedNetworkImage(
                    imageUrl: pet.imageUrl!,
                    height: 180.h,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              SizedBox(height: 16.h),
              Text(
                pet.name,
                style: Theme.of(
                  context,
                ).textTheme.headlineMedium?.copyWith(fontSize: 22.sp),
              ),
              SizedBox(height: 6.h),
              Text('${pet.breed} - ${pet.species} - ${pet.gender}'),
              SizedBox(height: 12.h),
              Wrap(
                spacing: 8.w,
                runSpacing: 8.h,
                children: [
                  _InfoChip(label: '${pet.ageMonths} months'),
                  _InfoChip(label: '${pet.weightKg.toStringAsFixed(1)} kg'),
                  _InfoChip(label: pet.adoptionStatus),
                  ...pet.traits.map((trait) => _InfoChip(label: trait)),
                ],
              ),
              SizedBox(height: 16.h),
              Text(
                pet.description,
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RequestStatusPill extends StatelessWidget {
  final String status;

  const _RequestStatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    final color = switch (status) {
      'approved' => AppColors.success,
      'under_review' => AppColors.warning,
      'rejected' => AppColors.error,
      _ => AppColors.info,
    };
    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Request status: ${status.replaceAll('_', ' ')}',
        style: TextStyle(color: color, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final String label;

  const _InfoChip({required this.label});

  @override
  Widget build(BuildContext context) {
    return Chip(label: Text(label));
  }
}

class _DashboardSummary extends StatelessWidget {
  final List<CarePlan> plans;

  const _DashboardSummary({required this.plans});

  @override
  Widget build(BuildContext context) {
    final reminders = plans.fold<int>(
      0,
      (sum, plan) => sum + plan.reminders.length,
    );
    final urgent = plans.fold<int>(
      0,
      (sum, plan) => sum + plan.reminders.where((item) => item.urgent).length,
    );
    final averageScore = plans.isEmpty
        ? 0
        : plans.fold<int>(
                0,
                (sum, plan) => sum + plan.analytics.dailyActivityScore,
              ) ~/
              plans.length;

    return Container(
      padding: EdgeInsets.all(18.w),
      decoration: BoxDecoration(
        color: AppColors.secondary,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Today at a glance',
            style: Theme.of(context).textTheme.headlineMedium?.copyWith(
              color: Colors.white,
              fontSize: 20.sp,
            ),
          ),
          SizedBox(height: 16.h),
          Row(
            children: [
              _MetricTile(label: 'Pets', value: '${plans.length}'),
              _MetricTile(label: 'Activity', value: '$averageScore%'),
              _MetricTile(label: 'Open', value: '$reminders'),
              _MetricTile(label: 'Urgent', value: '$urgent'),
            ],
          ),
        ],
      ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String label;
  final String value;

  const _MetricTile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: TextStyle(
              color: Colors.white,
              fontSize: 22.sp,
              fontWeight: FontWeight.w800,
            ),
          ),
          Text(
            label,
            style: TextStyle(color: Colors.white70, fontSize: 12.sp),
          ),
        ],
      ),
    );
  }
}

class _PetCareCard extends StatelessWidget {
  final CarePlan plan;

  const _PetCareCard({required this.plan});

  @override
  Widget build(BuildContext context) {
    final due = plan.reminders.where((reminder) => reminder.urgent).length;
    final nextReminder = plan.reminders.isEmpty ? null : plan.reminders.first;

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 28.r,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.14),
                  child:
                      plan.pet.imageUrl != null && plan.pet.imageUrl!.isNotEmpty
                      ? ClipOval(
                          child: CachedNetworkImage(
                            imageUrl: plan.pet.imageUrl!,
                            width: 56.r,
                            height: 56.r,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => Center(
                              child: SizedBox(
                                width: 14.w,
                                height: 14.w,
                                child: const CircularProgressIndicator(
                                  strokeWidth: 1.5,
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => Icon(
                              Icons.pets,
                              color: AppColors.primary,
                              size: 28.w,
                            ),
                          ),
                        )
                      : Icon(Icons.pets, color: AppColors.primary, size: 28.w),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        plan.pet.name,
                        style: Theme.of(
                          context,
                        ).textTheme.headlineMedium?.copyWith(fontSize: 18.sp),
                      ),
                      Text('${plan.pet.breed} - ${plan.pet.species}'),
                    ],
                  ),
                ),
                _StatusPill(text: due == 0 ? 'Stable' : '$due due'),
              ],
            ),
            SizedBox(height: 16.h),
            Row(
              children: [
                Expanded(
                  child: _InfoBlock(
                    icon: Icons.psychology_alt_outlined,
                    label: 'AI mood',
                    value: plan.mood,
                  ),
                ),
                SizedBox(width: 12.w),
                Expanded(
                  child: _InfoBlock(
                    icon: Icons.schedule_outlined,
                    label: 'Next',
                    value: nextReminder == null
                        ? 'All done'
                        : DateFormat('h:mm a').format(nextReminder.dueAt),
                  ),
                ),
              ],
            ),
            SizedBox(height: 14.h),
            Text(
              plan.insights.first.detail,
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            SizedBox(height: 12.h),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                minHeight: 8.h,
                value: plan.analytics.dailyActivityScore / 100,
                backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                color: AppColors.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoBlock extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _InfoBlock({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(12.w),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.secondary, size: 20.w),
          SizedBox(height: 8.h),
          Text(
            label,
            style: TextStyle(fontSize: 12.sp, color: AppColors.textDisabled),
          ),
          Text(
            value,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String text;

  const _StatusPill({required this.text});

  @override
  Widget build(BuildContext context) {
    final color = _statusColor(text);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        text.replaceAll('_', ' '),
        style: TextStyle(
          color: color,
          fontSize: 12.sp,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    return switch (status) {
      'available' || 'Stable' => AppColors.success,
      'pending' || 'under_review' => AppColors.warning,
      'adopted' || 'approved' => AppColors.secondary,
      'rejected' => AppColors.error,
      _ => AppColors.info,
    };
  }
}

class _QuickActionGrid extends StatelessWidget {
  final VoidCallback onReminders;
  final VoidCallback onApplications;
  final VoidCallback onLostFound;

  const _QuickActionGrid({
    required this.onReminders,
    required this.onApplications,
    required this.onLostFound,
  });

  @override
  Widget build(BuildContext context) {
    final actions = [
      (Icons.notifications_active_outlined, 'Reminders', onReminders),
      (Icons.assignment_turned_in_outlined, 'Applications', onApplications),
      (Icons.emergency_share_outlined, 'Lost & Found', onLostFound),
    ];

    return Row(
      children: actions.map((action) {
        return Expanded(
          child: Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.w),
            child: OutlinedButton.icon(
              onPressed: action.$3,
              icon: Icon(action.$1, size: 18.w),
              label: Text(action.$2, overflow: TextOverflow.ellipsis),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _StateCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String detail;
  final Widget? action;

  const _StateCard({
    required this.icon,
    required this.title,
    required this.detail,
    this.action,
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
            if (action != null) ...[SizedBox(height: 16.h), action!],
          ],
        ),
      ),
    );
  }
}
