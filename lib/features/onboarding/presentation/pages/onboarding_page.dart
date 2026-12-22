import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:namma_chat/core/router/app_router.dart';
import 'package:namma_chat/core/theme/app_colors.dart';
import 'package:namma_chat/core/utils/responsive.dart';
import 'package:namma_chat/core/widgets/soft_blobs.dart';
import 'package:namma_chat/features/onboarding/presentation/cubit/onboarding_cubit.dart';

class _Slide {
  const _Slide(this.variant, this.title, this.description);
  final SoftBlobVariant variant;
  final String title;
  final String description;
}

const _slides = [
  _Slide(
    SoftBlobVariant.slide0,
    'Chat in real time',
    'Talk to friends, family and teams instantly with a clean, simple chat experience.',
  ),
  _Slide(
    SoftBlobVariant.slide1,
    'Share your moments',
    'Send photos, videos, documents and voice messages without any hassle.',
  ),
  _Slide(
    SoftBlobVariant.slide2,
    'Meet your AI assistant',
    'Smart replies, translation and summaries - all inside your conversations.',
  ),
];

class OnboardingPage extends StatefulWidget {
  const OnboardingPage({super.key});

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

class _OnboardingPageState extends State<OnboardingPage> {
  final _controller = PageController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<OnboardingCubit, OnboardingState>(
      listenWhen: (p, c) => !p.finished && c.finished,
      listener: (context, state) => context.go(AppRoutes.login),
      builder: (context, state) {
        final isLast = state.page == _slides.length - 1;
        final cubit = context.read<OnboardingCubit>();

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle.light,
          child: Scaffold(
            backgroundColor: AppColors.ink,
            body: SafeArea(
              child: ResponsiveCenter(
                maxWidth: 560,
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
                child: Column(
                  children: [
                    Align(
                      alignment: Alignment.centerRight,
                      child: Opacity(
                        opacity: isLast ? 0 : 1,
                        child: TextButton(
                          onPressed: isLast ? null : cubit.finish,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.cream,
                          ),
                          child: const Text('Skip'),
                        ),
                      ),
                    ),
                    Expanded(
                      child: PageView.builder(
                        controller: _controller,
                        itemCount: _slides.length,
                        onPageChanged: cubit.pageChanged,
                        itemBuilder: (_, i) => _SlideView(slide: _slides[i]),
                      ),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        for (var i = 0; i < _slides.length; i++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 4),
                            height: 8,
                            width: i == state.page ? 26 : 8,
                            decoration: BoxDecoration(
                              color: i == state.page
                                  ? AppColors.lavender
                                  : AppColors.cream.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: AppColors.cream,
                          foregroundColor: AppColors.ink,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(28),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        onPressed: () {
                          if (isLast) {
                            cubit.finish();
                          } else {
                            _controller.nextPage(
                              duration: const Duration(milliseconds: 350),
                              curve: Curves.easeOut,
                            );
                          }
                        },
                        child: Text(isLast ? 'Get Started' : 'Next'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SlideView extends StatelessWidget {
  const _SlideView({required this.slide});
  final _Slide slide;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;

    return SingleChildScrollView(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          minHeight: MediaQuery.sizeOf(context).height * 0.56,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SoftBlobs(
              variant: slide.variant,
              height: context.isCompact ? 240 : 280,
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    slide.title,
                    style: text.headlineMedium?.copyWith(
                      fontSize: 30,
                      fontWeight: FontWeight.w700,
                      color: AppColors.cream,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    slide.description,
                    style: text.bodyLarge?.copyWith(
                      color: AppColors.cream.withValues(alpha: 0.65),
                      height: 1.5,
                    ),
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
