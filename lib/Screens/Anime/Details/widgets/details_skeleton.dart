import 'package:azyx/Screens/Anime/Details/tokens/az_tokens.dart';
import 'package:flutter/material.dart';

class _SkeletonBox extends StatelessWidget {
  final double? width;
  final double height;
  final double radius;
  final bool subtle;

  const _SkeletonBox({
    this.width,
    required this.height,
    this.radius = 8,
    this.subtle = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: subtle
              ? [
                  cs.surfaceContainerHighest.withValues(alpha: 0.28),
                  cs.surfaceContainerHighest.withValues(alpha: 0.16),
                ]
              : [
                  cs.surfaceContainerHighest.withValues(alpha: 0.44),
                  cs.surfaceContainerHighest.withValues(alpha: 0.26),
                ],
        ),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.10),
          width: 0.6,
        ),
      ),
    );
  }
}

class DetailsOverviewSkeleton extends StatelessWidget {
  final bool isDesktop;

  const DetailsOverviewSkeleton({
    super.key,
    required this.isDesktop,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;

    final synopsisSkeleton = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: const [
        _SkeletonBox(width: 110, height: 22, radius: 6),
        SizedBox(height: 14),
        _SkeletonBox(width: double.infinity, height: 14, radius: 6, subtle: true),
        SizedBox(height: 9),
        _SkeletonBox(width: double.infinity, height: 14, radius: 6, subtle: true),
        SizedBox(height: 9),
        _SkeletonBox(width: double.infinity, height: 14, radius: 6, subtle: true),
        SizedBox(height: 9),
        _SkeletonBox(width: 240, height: 14, radius: 6, subtle: true),
      ],
    );

    final factsSkeleton = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const _SkeletonBox(width: 96, height: 22, radius: 6),
        const SizedBox(height: 14),
        GridView.builder(
          shrinkWrap: true,
          padding: EdgeInsets.zero,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: 6,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            mainAxisExtent: 64,
          ),
          itemBuilder: (_, __) => Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.12),
                width: 0.6,
              ),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _SkeletonBox(width: 48, height: 10, radius: 4, subtle: true),
                SizedBox(height: 7),
                _SkeletonBox(width: 82, height: 13, radius: 5),
              ],
            ),
          ),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (isDesktop)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(flex: 6, child: synopsisSkeleton),
              const SizedBox(width: 28),
              Expanded(flex: 4, child: factsSkeleton),
            ],
          )
        else ...[
          synopsisSkeleton,
          const SizedBox(height: 28),
          factsSkeleton,
        ],
        const SizedBox(height: AzTokens.sectionGap),
        const _SkeletonBox(
          width: double.infinity,
          height: 148,
          radius: 18,
          subtle: true,
        ),
        const SizedBox(height: AzTokens.sectionGap),
        const _SkeletonBox(width: 120, height: 22, radius: 6),
        const SizedBox(height: 14),
        SizedBox(
          height: 148,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 6,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (_, __) => const _SkeletonBox(
              width: 104,
              height: 148,
              radius: 14,
              subtle: true,
            ),
          ),
        ),
      ],
    );
  }
}

class DetailsSkeleton extends StatelessWidget {
  const DetailsSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktop = AzTokens.isExpanded(context);
    final isNarrow = width < 680;
    final coverW = AzTokens.coverWidth(width);
    final hPad = isNarrow ? 18.0 : AzTokens.horizontalPadding;
    final topPad = isNarrow
        ? (MediaQuery.of(context).padding.top + 84.0)
        : (MediaQuery.of(context).padding.top + 112.0);

    final desktopInfo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        const Row(
          children: [
            _SkeletonBox(width: 72, height: 26, radius: AzTokens.radiusChips),
            SizedBox(width: 6),
            _SkeletonBox(width: 52, height: 26, radius: AzTokens.radiusChips),
            SizedBox(width: 6),
            _SkeletonBox(width: 88, height: 26, radius: AzTokens.radiusChips, subtle: true),
          ],
        ),
        const SizedBox(height: 14),
        const _SkeletonBox(width: 280, height: 34, radius: 8),
        const SizedBox(height: 8),
        const _SkeletonBox(width: 140, height: 13, radius: 5, subtle: true),
        const SizedBox(height: 14),
        const Row(
          children: [
            _SkeletonBox(width: 64, height: 26, radius: AzTokens.radiusChips, subtle: true),
            SizedBox(width: 6),
            _SkeletonBox(width: 76, height: 26, radius: AzTokens.radiusChips, subtle: true),
            SizedBox(width: 6),
            _SkeletonBox(width: 68, height: 26, radius: AzTokens.radiusChips, subtle: true),
          ],
        ),
        const SizedBox(height: 16),
        const _SkeletonBox(width: double.infinity, height: 64, radius: 18, subtle: true),
        if (isDesktop) ...[
          const SizedBox(height: 24),
          const Row(
            children: [
              _SkeletonBox(width: 156, height: 44, radius: 22),
              SizedBox(width: 10),
              _SkeletonBox(width: 144, height: 44, radius: 22, subtle: true),
              SizedBox(width: 10),
              _SkeletonBox(width: 44, height: 44, radius: 22, subtle: true),
            ],
          ),
        ],
      ],
    );

    return SingleChildScrollView(
      physics: const NeverScrollableScrollPhysics(),
      padding: EdgeInsets.fromLTRB(hPad, topPad, hPad, 48),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AzTokens.contentMaxWidth),
          child: SizedBox(
            width: double.infinity,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (!isNarrow)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _SkeletonBox(
                        width: coverW,
                        height: coverW * 1.48,
                        radius: AzTokens.radiusCover,
                      ),
                      const SizedBox(width: 32),
                      Expanded(child: desktopInfo),
                    ],
                  )
                else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const _SkeletonBox(
                        width: 115,
                        height: 168,
                        radius: AzTokens.radiusCover,
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: const [
                            _SkeletonBox(width: 180, height: 22, radius: 6),
                            SizedBox(height: 6),
                            _SkeletonBox(width: 110, height: 12, radius: 5, subtle: true),
                            SizedBox(height: 10),
                            Row(
                              children: [
                                _SkeletonBox(width: 68, height: 24, radius: AzTokens.radiusChips, subtle: true),
                                SizedBox(width: 6),
                                _SkeletonBox(width: 48, height: 24, radius: AzTokens.radiusChips, subtle: true),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const Row(
                    children: [
                      _SkeletonBox(width: 60, height: 24, radius: AzTokens.radiusChips, subtle: true),
                      SizedBox(width: 6),
                      _SkeletonBox(width: 72, height: 24, radius: AzTokens.radiusChips, subtle: true),
                      SizedBox(width: 6),
                      _SkeletonBox(width: 64, height: 24, radius: AzTokens.radiusChips, subtle: true),
                    ],
                  ),
                  const SizedBox(height: 14),
                  const _SkeletonBox(width: double.infinity, height: 60, radius: 18, subtle: true),
                ],
                const SizedBox(height: 28),
                const _SkeletonBox(
                  width: double.infinity,
                  height: 46,
                  radius: AzTokens.radiusTabContainer,
                  subtle: true,
                ),
                const SizedBox(height: 28),
                DetailsOverviewSkeleton(isDesktop: isDesktop),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
