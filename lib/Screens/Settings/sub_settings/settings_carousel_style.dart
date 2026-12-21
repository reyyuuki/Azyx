import 'package:azyx/Controllers/anilist_auth.dart';
import 'package:azyx/Controllers/ui_setting_controller.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/Widgets/common/custom_app_bar.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class CarouselStyleSettings extends StatelessWidget {
  const CarouselStyleSettings({super.key});

  static const _fallbackPrimary =
      'https://s4.anilist.co/file/anilistcdn/media/anime/cover/large/bx171018-2ldjt5gjq4E3.jpg';
  static const _fallbackLeft =
      'https://s4.anilist.co/file/anilistcdn/media/anime/cover/large/bx154587-n1fmjUn4arFG.jpg';
  static const _fallbackRight =
      'https://s4.anilist.co/file/anilistcdn/media/anime/cover/large/bx151807-it355ZgzquUd.png';

  List<({String title, String image, String rating, String status, String meta})>
      _resolveSamples() {
    final list = anilistAuthController.spotlight;
    if (list.isNotEmpty) {
      final first = list.first;
      final second = list.length > 1 ? list[1] : first;
      final third = list.length > 2 ? list[2] : first;
      return [
        (
          title: first.title ?? 'Dandadan',
          image: (first.image != null && first.image!.isNotEmpty)
              ? first.image!
              : _fallbackPrimary,
          rating: (first.rating != null && first.rating!.isNotEmpty)
              ? first.rating!
              : '8.5',
          status: (first.status ?? 'Releasing').replaceAll('_', ' '),
          meta: [
            if (first.type != null && first.type!.isNotEmpty) first.type!,
            if (first.episodes != null && first.episodes! > 0)
              '${first.episodes} eps',
          ].join(' · '),
        ),
        (
          title: second.title ?? 'Frieren',
          image: (second.image != null && second.image!.isNotEmpty)
              ? second.image!
              : _fallbackLeft,
          rating: second.rating ?? '9.1',
          status: 'Finished',
          meta: 'TV',
        ),
        (
          title: third.title ?? 'Solo Leveling',
          image: (third.image != null && third.image!.isNotEmpty)
              ? third.image!
              : _fallbackRight,
          rating: third.rating ?? '8.6',
          status: 'Finished',
          meta: 'TV',
        ),
      ];
    }
    return [
      (
        title: 'Dandadan',
        image: _fallbackPrimary,
        rating: '8.5',
        status: 'Releasing',
        meta: 'TV · 12 eps · Action · Supernatural',
      ),
      (
        title: 'Frieren',
        image: _fallbackLeft,
        rating: '9.1',
        status: 'Finished',
        meta: 'TV',
      ),
      (
        title: 'Solo Leveling',
        image: _fallbackRight,
        rating: '8.6',
        status: 'Finished',
        meta: 'TV',
      ),
    ];
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final samples = _resolveSamples();
    final mainSample = samples[0];
    final leftSample = samples[1];
    final rightSample = samples[2];

    return Scaffold(
      body: AzyXGradientContainer(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          physics: const BouncingScrollPhysics(),
          children: [
            const CustomAppBar(
              title: "Carousel Design",
              icon: Icons.view_carousel_rounded,
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
              child: AzyXText(
                text:
                    "Choose how the spotlight carousel appears on mobile screens. Changes apply immediately.",
                fontSize: 12.5,
                color: cs.onSurfaceVariant,
              ),
            ),
            Obx(() {
              final selected = uiSettingController.mobileCarouselStyle;
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    _StylePreviewCard(
                      title: "Floating Card",
                      badge: "Modern",
                      description:
                          "Rounded peek card with full poster artwork and a floating info panel.",
                      isSelected: selected == 'card',
                      onTap: () =>
                          uiSettingController.mobileCarouselStyle = 'card',
                      preview: _FloatingCardRealPreview(
                        cs: cs,
                        sample: mainSample,
                        peekImage: rightSample.image,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _StylePreviewCard(
                      title: "Classic Poster",
                      badge: "Default",
                      description:
                          "Tilted center poster flanked by adjacent cards with title and button below.",
                      isSelected: selected == 'classic',
                      onTap: () =>
                          uiSettingController.mobileCarouselStyle = 'classic',
                      preview: _ClassicPosterRealPreview(
                        cs: cs,
                        mainSample: mainSample,
                        leftImage: leftSample.image,
                        rightImage: rightSample.image,
                      ),
                    ),
                  ],
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}

class _StylePreviewCard extends StatelessWidget {
  final String title;
  final String badge;
  final String description;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget preview;

  const _StylePreviewCard({
    required this.title,
    required this.badge,
    required this.description,
    required this.isSelected,
    required this.onTap,
    required this.preview,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? cs.primary.withValues(alpha: 0.08)
              : cs.surfaceContainer.withValues(alpha: 0.72),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelected
                ? cs.primary
                : cs.outlineVariant.withValues(alpha: 0.22),
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: SizedBox(height: 240, child: preview),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? cs.primary.withValues(alpha: 0.16)
                        : cs.surfaceContainerHighest.withValues(alpha: 0.55),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: isSelected ? cs.primary : cs.onSurfaceVariant,
                    ),
                  ),
                ),
                const Spacer(),
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : Icons.radio_button_unchecked_rounded,
                  size: 22,
                  color: isSelected
                      ? cs.primary
                      : cs.onSurfaceVariant.withValues(alpha: 0.5),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              description,
              style: TextStyle(
                fontSize: 12.5,
                color: cs.onSurfaceVariant,
                height: 1.35,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FloatingCardRealPreview extends StatelessWidget {
  final ColorScheme cs;
  final ({String title, String image, String rating, String status, String meta})
      sample;
  final String peekImage;

  const _FloatingCardRealPreview({
    required this.cs,
    required this.sample,
    required this.peekImage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: cs.surface,
      padding: const EdgeInsets.fromLTRB(12, 12, 0, 12),
      child: Row(
        children: [
          Expanded(
            flex: 9,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: sample.image,
                    fit: BoxFit.cover,
                    alignment: Alignment.topCenter,
                    errorWidget: (_, __, ___) =>
                        Container(color: cs.surfaceContainerHighest),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.black.withValues(alpha: 0.18),
                          Colors.transparent,
                          Colors.black.withValues(alpha: 0.45),
                        ],
                      ),
                    ),
                  ),
                  const Positioned(
                    left: 0,
                    top: 0,
                    child: _PreviewCornerRank(rank: 1, radius: 16),
                  ),
                  Positioned(
                    left: 8,
                    right: 8,
                    bottom: 8,
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainer.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: cs.outlineVariant.withValues(alpha: 0.2),
                          width: 0.8,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: cs.primary.withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  sample.status.toUpperCase(),
                                  style: TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.5,
                                    color: cs.primary,
                                  ),
                                ),
                              ),
                              const Spacer(),
                              Icon(
                                Icons.star_rounded,
                                size: 11,
                                color: cs.primary,
                              ),
                              const SizedBox(width: 2),
                              Text(
                                sample.rating,
                                style: TextStyle(
                                  fontSize: 9.5,
                                  fontWeight: FontWeight.w700,
                                  color: cs.onSurface,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            sample.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                              color: cs.onSurface,
                            ),
                          ),
                          if (sample.meta.isNotEmpty)
                            Text(
                              sample.meta,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 9.5,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          const SizedBox(height: 7),
                          Row(
                            children: [
                              Expanded(
                                child: Container(
                                  height: 24,
                                  decoration: BoxDecoration(
                                    color: cs.primary,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    'Watch now',
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: cs.onPrimary,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 5),
                              _PreviewCircle(
                                cs: cs,
                                icon: Icons.bookmark_border_rounded,
                              ),
                              const SizedBox(width: 4),
                              _PreviewCircle(
                                cs: cs,
                                icon: Icons.info_outline_rounded,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            flex: 1,
            child: ClipRRect(
              borderRadius: const BorderRadius.horizontal(
                left: Radius.circular(16),
              ),
              child: Opacity(
                opacity: 0.55,
                child: CachedNetworkImage(
                  imageUrl: peekImage,
                  fit: BoxFit.cover,
                  height: double.infinity,
                  errorWidget: (_, __, ___) =>
                      Container(color: cs.surfaceContainerHighest),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ClassicPosterRealPreview extends StatelessWidget {
  final ColorScheme cs;
  final ({String title, String image, String rating, String status, String meta})
      mainSample;
  final String leftImage;
  final String rightImage;

  const _ClassicPosterRealPreview({
    required this.cs,
    required this.mainSample,
    required this.leftImage,
    required this.rightImage,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: cs.surface,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      child: Column(
        children: [
          Expanded(
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Transform.rotate(
                  angle: -0.08,
                  child: Opacity(
                    opacity: 0.55,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 58,
                        height: 112,
                        child: CachedNetworkImage(
                          imageUrl: leftImage,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) =>
                              Container(color: cs.surfaceContainerHighest),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: SizedBox(
                    width: 96,
                    height: 136,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CachedNetworkImage(
                          imageUrl: mainSample.image,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) =>
                              Container(color: cs.surfaceContainerHighest),
                        ),
                        const Positioned(
                          left: 0,
                          top: 0,
                          child: _PreviewCornerRank(rank: 2, radius: 14),
                        ),
                        Positioned(
                          right: 0,
                          top: 0,
                          child: _PreviewCornerRating(
                            rating: mainSample.rating,
                            cs: cs,
                            radius: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Transform.rotate(
                  angle: 0.08,
                  child: Opacity(
                    opacity: 0.55,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: SizedBox(
                        width: 58,
                        height: 112,
                        child: CachedNetworkImage(
                          imageUrl: rightImage,
                          fit: BoxFit.cover,
                          errorWidget: (_, __, ___) =>
                              Container(color: cs.surfaceContainerHighest),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            mainSample.status.toUpperCase(),
            style: TextStyle(
              fontSize: 8.5,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.8,
              color: cs.primary,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            mainSample.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: Container(
                  height: 24,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    'Watch now',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w700,
                      color: cs.onPrimary,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 5),
              _PreviewCircle(cs: cs, icon: Icons.bookmark_border_rounded),
              const SizedBox(width: 4),
              _PreviewCircle(cs: cs, icon: Icons.info_outline_rounded),
            ],
          ),
        ],
      ),
    );
  }
}

class _PreviewCornerRank extends StatelessWidget {
  final int rank;
  final double radius;

  const _PreviewCornerRank({required this.rank, required this.radius});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 4, 9, 5),
      decoration: BoxDecoration(
        color: cs.primary,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(radius),
          bottomRight: const Radius.circular(11),
        ),
      ),
      child: Text(
        '#$rank',
        style: TextStyle(
          fontSize: 9.5,
          fontWeight: FontWeight.w800,
          color: cs.onPrimary,
          height: 1.0,
        ),
      ),
    );
  }
}

class _PreviewCornerRating extends StatelessWidget {
  final String rating;
  final ColorScheme cs;
  final double radius;

  const _PreviewCornerRating({
    required this.rating,
    required this.cs,
    required this.radius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(7, 4, 8, 5),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.64),
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(radius),
          bottomLeft: const Radius.circular(11),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: 10, color: cs.primary),
          const SizedBox(width: 2),
          Text(
            rating,
            style: const TextStyle(
              fontSize: 9,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _PreviewCircle extends StatelessWidget {
  final ColorScheme cs;
  final IconData icon;

  const _PreviewCircle({required this.cs, required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Icon(icon, size: 12, color: cs.onSurface),
    );
  }
}
