import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/cache_helper.dart';

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final PageController _controller = PageController();
  bool isLastPage = false;

  final List<OnboardingItem> items = [
    OnboardingItem(
      title: 'Find your best friend',
      description:
          'Search through thousands of pets waiting for their forever home.',
      image: 'assets/images/onboarding_find.png',
    ),
    OnboardingItem(
      title: 'Quick & Safe Adoption',
      description:
          'A streamlined process to match you with the perfect companion.',
      image: 'assets/images/onboarding_adopt.png',
    ),
    OnboardingItem(
      title: 'Rehome with Love',
      description: 'Find a safe and loving new family for animals in need.',
      image: 'assets/images/onboarding_rehome.png',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        padding: EdgeInsets.only(bottom: 80.h),
        child: PageView.builder(
          controller: _controller,
          onPageChanged: (index) {
            setState(() => isLastPage = index == items.length - 1);
          },
          itemCount: items.length,
          itemBuilder: (context, index) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Hero(
                  tag: 'app_logo',
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Image.asset(
                      items[index].image,
                      height: 320.h,
                      width: 320.w,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
                SizedBox(height: 48.h),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 24.w),
                  child: Text(
                    items[index].title,
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                      fontSize: 28.sp,
                      color: AppColors.primary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                SizedBox(height: 16.h),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: 32.w),
                  child: Text(
                    items[index].description,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontSize: 16.sp,
                      height: 1.5,
                      color: AppColors.textPrimary,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            );
          },
        ),
      ),
      bottomSheet: Container(
        padding: EdgeInsets.symmetric(horizontal: 24.w),
        height: 80.h,
        color: AppColors.background,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            TextButton(
              onPressed: () async {
                await CacheHelper.setOnboardingDone();
                if (mounted) _controller.jumpToPage(items.length - 1);
              },
              child: const Text(
                'SKIP',
                style: TextStyle(color: AppColors.textDisabled),
              ),
            ),
            Center(
              child: SmoothPageIndicator(
                controller: _controller,
                count: items.length,
                effect: const WormEffect(
                  spacing: 16,
                  dotColor: Colors.black12,
                  activeDotColor: AppColors.primary,
                  dotHeight: 8,
                  dotWidth: 8,
                ),
                onDotClicked: (index) => _controller.animateToPage(
                  index,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeIn,
                ),
              ),
            ),
            isLastPage
                ? TextButton(
                    onPressed: () async {
                      await CacheHelper.setOnboardingDone();
                      if (!context.mounted) return;
                      context.go('/login');
                    },
                    child: const Text(
                      'DONE',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  )
                : TextButton(
                    onPressed: () => _controller.nextPage(
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeInOut,
                    ),
                    child: const Text(
                      'NEXT',
                      style: TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
          ],
        ),
      ),
    );
  }
}

class OnboardingItem {
  final String title;
  final String description;
  final String image;
  OnboardingItem({
    required this.title,
    required this.description,
    required this.image,
  });
}
