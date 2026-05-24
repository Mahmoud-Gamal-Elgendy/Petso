import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:petso/src/features/auth/presentation/cubit/auth_cubit.dart';
import 'package:petso/src/features/auth/presentation/cubit/auth_state.dart';
import 'package:petso/src/features/care/data/smart_care_service.dart';
import 'package:petso/src/features/care/presentation/cubit/care_cubit.dart';
import 'package:petso/src/features/care/presentation/cubit/care_state.dart';

import '../../../../core/theme/app_colors.dart';

class FavoritesPage extends StatefulWidget {
  const FavoritesPage({super.key});

  @override
  State<FavoritesPage> createState() => _FavoritesPageState();
}

class _FavoritesPageState extends State<FavoritesPage> {
  String? _loadedUid;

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
      appBar: AppBar(title: const Text('Favorites')),
      body: user == null
          ? const Center(child: Text('Login is required to view favorites.'))
          : BlocBuilder<CareCubit, CareState>(
              builder: (context, state) {
                if (state is CareInitial || state is CareLoading) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state is CareError) {
                  return _EmptyFavorites(
                    title: 'Favorites unavailable',
                    detail: state.message,
                    action: ElevatedButton.icon(
                      onPressed: () =>
                          context.read<CareCubit>().loadCare(user.uid),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                    ),
                  );
                }

                final favorites = state is CareLoaded
                    ? state.favoritePets
                    : const <PetCareProfile>[];
                if (favorites.isEmpty) {
                  return _EmptyFavorites(
                    title: 'No Favorites Yet',
                    detail:
                        'Explore pets and tap the heart icon to save those you love.',
                    action: ElevatedButton(
                      onPressed: () => context.go('/'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: Size(200.w, 45.h),
                      ),
                      child: const Text('Start Exploring'),
                    ),
                  );
                }

                return RefreshIndicator(
                  onRefresh: () => context.read<CareCubit>().loadCare(user.uid),
                  child: ListView.separated(
                    padding: EdgeInsets.all(20.w),
                    itemCount: favorites.length,
                    separatorBuilder: (context, index) =>
                        SizedBox(height: 12.h),
                    itemBuilder: (context, index) {
                      final pet = favorites[index];
                      return _FavoritePetCard(pet: pet, uid: user.uid);
                    },
                  ),
                );
              },
            ),
    );
  }
}

class _FavoritePetCard extends StatelessWidget {
  final PetCareProfile pet;
  final String uid;

  const _FavoritePetCard({required this.pet, required this.uid});

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: EdgeInsets.all(16.w),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 78.w,
              height: 78.w,
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: pet.imageUrl != null && pet.imageUrl!.isNotEmpty
                  ? ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: CachedNetworkImage(
                        imageUrl: pet.imageUrl!,
                        fit: BoxFit.cover,
                        errorWidget: (context, url, error) => Icon(
                          Icons.pets,
                          color: AppColors.secondary,
                          size: 34.w,
                        ),
                      ),
                    )
                  : Icon(Icons.pets, size: 34.w, color: AppColors.secondary),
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
                        tooltip: 'Remove from favorites',
                        onPressed: () =>
                            context.read<CareCubit>().toggleFavoritePet(
                              uid: uid,
                              pet: pet,
                              isFavorite: true,
                            ),
                        icon: const Icon(
                          Icons.favorite_rounded,
                          color: AppColors.secondary,
                        ),
                      ),
                    ],
                  ),
                  Text('${pet.breed} - ${pet.species} - ${pet.gender}'),
                  SizedBox(height: 8.h),
                  Text(
                    pet.description,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  SizedBox(height: 12.h),
                  OutlinedButton.icon(
                    onPressed: () => _showDetails(context, pet),
                    icon: const Icon(Icons.info_outline),
                    label: const Text('View details'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showDetails(BuildContext context, PetCareProfile pet) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              pet.name,
              style: Theme.of(
                context,
              ).textTheme.headlineMedium?.copyWith(fontSize: 22.sp),
            ),
            SizedBox(height: 8.h),
            Text('${pet.breed} - ${pet.species} - ${pet.gender}'),
            SizedBox(height: 12.h),
            Wrap(
              spacing: 8.w,
              children: [
                Chip(label: Text('${pet.ageMonths} months')),
                Chip(label: Text('${pet.weightKg.toStringAsFixed(1)} kg')),
                Chip(label: Text(pet.adoptionStatus)),
              ],
            ),
            SizedBox(height: 12.h),
            Text(pet.description),
          ],
        ),
      ),
    );
  }
}

class _EmptyFavorites extends StatelessWidget {
  final String title;
  final String detail;
  final Widget action;

  const _EmptyFavorites({
    required this.title,
    required this.detail,
    required this.action,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(32.w),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(24.w),
              decoration: BoxDecoration(
                color: AppColors.secondary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.favorite_rounded,
                size: 64.w,
                color: AppColors.secondary,
              ),
            ),
            SizedBox(height: 24.h),
            Text(title, style: Theme.of(context).textTheme.headlineMedium),
            SizedBox(height: 12.h),
            Text(
              detail,
              style: Theme.of(context).textTheme.bodyLarge,
              textAlign: TextAlign.center,
            ),
            SizedBox(height: 32.h),
            action,
          ],
        ),
      ),
    );
  }
}
