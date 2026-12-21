import 'dart:math' as math;
import 'package:azyx/Controllers/ui_setting_controller.dart';
import 'package:azyx/Models/carousale_data.dart';
import 'package:azyx/Models/media.dart';
import 'package:azyx/Screens/Anime/Details/anime_details_screen.dart';
import 'package:azyx/Screens/Manga/Details/manga_details_screen.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';

class MainCarousale extends StatefulWidget {
  final List<Media> data;
  final bool isManga;
  const MainCarousale({super.key, required this.data, required this.isManga});

  @override
  State<MainCarousale> createState() => _MainCarousaleState();
}

class _MainCarousaleState extends State<MainCarousale>
    with SingleTickerProviderStateMixin {
  late PageController _mobileController;
  late PageController _classicMobileController;
  late PageController _desktopController;
  late AnimationController _progressController;
  int _currentIndex = 0;
  int _classicIndex = 0;
  double _pageDelta = 0;
  bool _isPaused = false;

  static const Set<String> _blockedSpotlightGenres = {
    'hentai',
    'ecchi',
    'erotica',
  };

  List<Media> get _safeData {
    final filtered = widget.data.where((m) {
      final genres = m.genres;
      if (genres == null || genres.isEmpty) return true;
      return !genres.any(
        (g) => _blockedSpotlightGenres.contains(g.trim().toLowerCase()),
      );
    }).toList();
    return filtered.isEmpty ? widget.data : filtered;
  }

  @override
  void initState() {
    super.initState();
    _currentIndex = 0;
    final items = _safeData;
    _classicIndex = items.length >= 3 ? 1 : 0;
    _pageDelta = _classicIndex.toDouble();
    _mobileController = PageController(viewportFraction: 0.9, initialPage: 0);
    _classicMobileController = PageController(
      viewportFraction: 0.44,
      initialPage: _classicIndex,
    );
    _classicMobileController.addListener(_onClassicMobileScroll);
    _desktopController = PageController(viewportFraction: 1.0, initialPage: 0);
    _progressController =
        AnimationController(vsync: this, duration: const Duration(seconds: 6))
          ..addStatusListener((status) {
            if (status == AnimationStatus.completed && !_isPaused && mounted) {
              _goToSlide((_currentIndex + 1) % widget.data.length);
            }
          });
    if (widget.data.length > 1) {
      _progressController.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant MainCarousale oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.data.length != oldWidget.data.length) {
      if (_currentIndex >= widget.data.length) {
        _currentIndex = 0;
      }
      if (oldWidget.data.isEmpty && widget.data.length >= 3) {
        _classicIndex = 1;
        _pageDelta = 1.0;
        if (_classicMobileController.hasClients) {
          _classicMobileController.jumpToPage(1);
        }
      } else if (_classicIndex >= widget.data.length) {
        _classicIndex = 0;
        _pageDelta = 0;
      }
      if (widget.data.length > 1 && !_isPaused) {
        _progressController.forward(from: 0);
      } else {
        _progressController.stop();
      }
    }
  }

  void _onClassicMobileScroll() {
    if (!_classicMobileController.hasClients || !mounted) return;
    final page = _classicMobileController.page ?? 0;
    if ((page - _pageDelta).abs() <= 0.001) return;
    final phase = SchedulerBinding.instance.schedulerPhase;
    if (phase == SchedulerPhase.persistentCallbacks ||
        phase == SchedulerPhase.midFrameMicrotasks) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _classicMobileController.hasClients) {
          setState(() => _pageDelta = _classicMobileController.page ?? page);
        }
      });
    } else {
      setState(() => _pageDelta = page);
    }
  }

  void _goToSlide(int index) {
    if (widget.data.isEmpty) return;
    final target =
        ((index % widget.data.length) + widget.data.length) %
        widget.data.length;
    setState(() {
      _currentIndex = target;
      _classicIndex = target;
    });
    if (_desktopController.hasClients) {
      _desktopController.animateToPage(
        target,
        duration: const Duration(milliseconds: 550),
        curve: Curves.easeOutCubic,
      );
    }
    if (_mobileController.hasClients) {
      _mobileController.animateToPage(
        target,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
    if (_classicMobileController.hasClients) {
      _classicMobileController.animateToPage(
        target,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
      );
    }
    if (!_isPaused && widget.data.length > 1) {
      _progressController.forward(from: 0);
    } else {
      _progressController.value = 0;
    }
  }

  void _togglePause() {
    setState(() => _isPaused = !_isPaused);
    if (_isPaused) {
      _progressController.stop();
    } else if (widget.data.length > 1) {
      _progressController.forward();
    }
  }

  @override
  void dispose() {
    _progressController.dispose();
    _mobileController.dispose();
    _classicMobileController.removeListener(_onClassicMobileScroll);
    _classicMobileController.dispose();
    _desktopController.dispose();
    super.dispose();
  }

  double _parseRating(String? r) {
    if (r == null || r.isEmpty) return 0;
    return double.tryParse(r.trim()) ?? 0;
  }

  String _cleanSummary(String? raw) {
    if (raw == null || raw.isEmpty) return '';
    return raw
        .replaceAll(RegExp(r'<[^>]*>'), ' ')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll('&amp;', '&')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _formatStatus(String? raw) {
    if (raw == null || raw.isEmpty) return 'Airing';
    final lower = raw.trim().toLowerCase().replaceAll('_', ' ');
    return lower[0].toUpperCase() + lower.substring(1);
  }

  void _navigateToDetails(Media anime) {
    HapticFeedback.lightImpact();
    _progressController.stop();
    final resume = () {
      if (mounted && !_isPaused && widget.data.length > 1) {
        _progressController.forward();
      }
    };
    if (widget.isManga) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => MangaDetailsScreen(
            smallMedia: CarousaleData(
              id: anime.id ?? '',
              image: anime.image ?? '',
              title: anime.title ?? '',
            ),
            tagg: '${anime.id}MainCarousale',
          ),
        ),
      ).then((_) => resume());
    } else {
      Navigator.push(
        context,
        AnimeDetailsScreen.route(
          smallMedia: CarousaleData(
            id: anime.id ?? '',
            image: anime.image ?? '',
            title: anime.title ?? '',
          ),
          tagg: '${anime.id}MainCarousale',
        ),
      ).then((_) => resume());
    }
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 950;

    if (widget.data.isEmpty) {
      return SizedBox(
        height: isDesktop ? 452 : 420,
        child: Center(
          child: SizedBox(
            width: 24,
            height: 24,
            child: LoadingIndicatorM3E(color: cs.primary),
          ),
        ),
      );
    }

    return isDesktop ? _buildDesktop(context, cs) : _buildMobile(context, cs);
  }

  Widget _buildDesktop(BuildContext context, ColorScheme cs) {
    final count = widget.data.length;
    final queueCount = math.min(5, count);
    final counterLabel =
        '${(_currentIndex + 1).toString().padLeft(2, '0')} / ${count.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: SizedBox(
        height: 452,
        child: Row(
          children: [
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.16),
                    width: 0.9,
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(32),
                  child: PageView.builder(
                    controller: _desktopController,
                    itemCount: count,
                    onPageChanged: (i) {
                      setState(() => _currentIndex = i);
                      if (!_isPaused && count > 1) {
                        _progressController.forward(from: 0);
                      }
                    },
                    itemBuilder: (_, index) =>
                        _buildDesktopSlide(context, index, cs),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 20),
            Container(
              width: 340,
              height: 452,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cs.surfaceContainer.withValues(alpha: 0.72),
                borderRadius: BorderRadius.circular(32),
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.14),
                  width: 0.9,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.3),
                    blurRadius: 28,
                    offset: const Offset(0, 12),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 4, 4, 8),
                    child: Row(
                      children: [
                        Text(
                          'Up next',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          counterLabel,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w500,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const Spacer(),
                        _CircleNavBtn(
                          icon: Icons.chevron_left_rounded,
                          onTap: () => _goToSlide(_currentIndex - 1),
                        ),
                        const SizedBox(width: 6),
                        _CircleNavBtn(
                          icon: Icons.chevron_right_rounded,
                          onTap: () => _goToSlide(_currentIndex + 1),
                        ),
                        const SizedBox(width: 6),
                        _CircleNavBtn(
                          icon: _isPaused
                              ? Icons.play_arrow_rounded
                              : Icons.pause_rounded,
                          onTap: _togglePause,
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: ListView.separated(
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: queueCount,
                      separatorBuilder: (_, __) => const SizedBox(height: 4),
                      itemBuilder: (_, offset) {
                        final idx = (_currentIndex + offset) % count;
                        final item = widget.data[idx];
                        final isCurrent = offset == 0;
                        final statusLabel = _formatStatus(item.status);
                        return InkWell(
                          borderRadius: BorderRadius.circular(18),
                          onTap: () => _goToSlide(idx),
                          child: Container(
                            height: 74,
                            padding: const EdgeInsets.fromLTRB(8, 6, 10, 6),
                            decoration: BoxDecoration(
                              color: isCurrent
                                  ? cs.primary.withValues(alpha: 0.16)
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(18),
                              border: isCurrent
                                  ? Border.all(
                                      color: cs.primary.withValues(alpha: 0.32),
                                      width: 0.9,
                                    )
                                  : null,
                            ),
                            child: Stack(
                              children: [
                                Row(
                                  children: [
                                    ClipRRect(
                                      borderRadius: BorderRadius.circular(11),
                                      child: SizedBox(
                                        width: 44,
                                        height: 60,
                                        child: _posterImage(item.image, cs),
                                      ),
                                    ),
                                    const SizedBox(width: 11),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            item.title ?? 'Unknown',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                              color: cs.onSurface,
                                              height: 1.25,
                                            ),
                                          ),
                                          const SizedBox(height: 3),
                                          Row(
                                            children: [
                                              Container(
                                                width: 6.5,
                                                height: 6.5,
                                                decoration: BoxDecoration(
                                                  color: isCurrent
                                                      ? cs.onSurfaceVariant
                                                      : cs.primary,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 6),
                                              Expanded(
                                                child: Text(
                                                  isCurrent
                                                      ? 'Now showing · $statusLabel'
                                                      : statusLabel,
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    color: cs.onSurfaceVariant,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (isCurrent)
                                  Positioned(
                                    left: 4,
                                    right: 4,
                                    bottom: 0,
                                    child: AnimatedBuilder(
                                      animation: _progressController,
                                      builder: (_, __) => ClipRRect(
                                        borderRadius: BorderRadius.circular(2),
                                        child: LinearProgressIndicator(
                                          value: _progressController.value,
                                          minHeight: 2.5,
                                          backgroundColor: cs.onSurface
                                              .withValues(alpha: 0.14),
                                          color: cs.primary,
                                        ),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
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

  Widget _buildDesktopSlide(BuildContext context, int index, ColorScheme cs) {
    final anime = widget.data[index];
    final rating = _parseRating(anime.rating);
    final summary = _cleanSummary(anime.description);
    final statusLabel = _formatStatus(anime.status);
    final bannerUrl =
        (anime.bannerImage != null && anime.bannerImage!.isNotEmpty)
        ? anime.bannerImage!
        : (anime.image ?? '');

    return Stack(
      fit: StackFit.expand,
      children: [
        _posterImage(bannerUrl, cs),
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                const Color(0xF0100C16),
                const Color(0xC7100C16),
                Colors.transparent,
              ],
              stops: const [0.0, 0.42, 0.8],
            ),
          ),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.bottomCenter,
              end: Alignment.topCenter,
              colors: [Color(0xC2100C16), Colors.transparent],
              stops: [0.0, 0.5],
            ),
          ),
        ),
        Positioned(
          left: 40,
          right: 48,
          bottom: 38,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _SpotlightChip(label: 'Spotlight #${index + 1}'),
                    if (rating > 0)
                      _SpotlightChip(
                        label: rating.toStringAsFixed(1),
                        icon: Icons.star_rounded,
                        accent: cs.primary,
                      ),
                    _SpotlightChip(label: statusLabel),
                  ],
                ),
                const SizedBox(height: 14),
                Text(
                  anime.title ?? 'Unknown',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontFamily: 'Poppins-Bold',
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    height: 1.08,
                    letterSpacing: -0.9,
                  ),
                ),
                if (summary.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Text(
                    summary,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.55,
                      color: Colors.white.withValues(alpha: 0.82),
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: () => _navigateToDetails(anime),
                      icon: const Icon(Icons.play_arrow_rounded, size: 20),
                      label: Text(
                        widget.isManga ? 'Read now' : 'Watch now',
                        style: const TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cs.primary,
                        foregroundColor: cs.onPrimary,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 26,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    OutlinedButton(
                      onPressed: () => _navigateToDetails(anime),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: Colors.white.withValues(alpha: 0.1),
                        foregroundColor: Colors.white,
                        side: BorderSide(
                          color: Colors.white.withValues(alpha: 0.18),
                          width: 1,
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 15,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      child: const Text(
                        'Details',
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildMobile(BuildContext context, ColorScheme cs) {
    if (!Get.isRegistered<UiSettingController>()) {
      return _buildClassicMobile(context, cs);
    }
    return Obx(() {
      final style = uiSettingController.mobileCarouselStyle;
      return style == 'card'
          ? _buildModernMobile(context, cs)
          : _buildClassicMobile(context, cs);
    });
  }

  Widget _buildClassicMobile(BuildContext context, ColorScheme cs) {
    final count = _safeData.length;
    final activeIdx = _classicIndex.clamp(0, count - 1);
    final active = _safeData[activeIdx];
    final dotCount = math.min(count, 5);
    final activeDot = activeIdx % dotCount;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final cardWidth = (screenWidth * 0.44).clamp(152.0, 210.0);
    final cardHeight = cardWidth * 1.44;
    final metaParts = <String>[];
    if (active.type != null && active.type!.trim().isNotEmpty) {
      metaParts.add(active.type!.trim());
    }
    if (active.episodes != null && active.episodes! > 0) {
      metaParts.add('${active.episodes} ${widget.isManga ? 'ch' : 'eps'}');
    }
    if (active.genres != null && active.genres!.isNotEmpty) {
      metaParts.add(active.genres!.take(2).join(' · '));
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: cardHeight + 22,
          child: PageView.builder(
            controller: _classicMobileController,
            clipBehavior: Clip.none,
            itemCount: count,
            onPageChanged: (i) {
              setState(() {
                _classicIndex = i;
                _currentIndex = i;
              });
              if (!_isPaused && count > 1) {
                _progressController.forward(from: 0);
              }
            },
            itemBuilder: (_, index) {
              final anime = _safeData[index];
              final delta = index - _pageDelta;
              final absDelta = delta.abs().clamp(0.0, 1.0);
              final scale = 1.0 - (0.14 * absDelta);
              final tilt = (delta * 0.085).clamp(-0.095, 0.095);
              final arcDrop = 10.0 * absDelta;
              final opacity = 1.0 - (0.34 * absDelta);
              final rating = _parseRating(anime.rating);

              return OverflowBox(
                maxWidth: cardWidth + 24,
                maxHeight: cardHeight + 24,
                child: Transform.translate(
                  offset: Offset(0, arcDrop),
                  child: Transform.rotate(
                    angle: tilt,
                    child: Transform.scale(
                      scale: scale,
                      child: Opacity(
                        opacity: opacity,
                        child: Center(
                          child: GestureDetector(
                            onTap: () => _navigateToDetails(anime),
                            child: Container(
                              width: cardWidth,
                              height: cardHeight,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: Colors.white.withValues(alpha: 0.16),
                              width: 1,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.48),
                                blurRadius: 24,
                                offset: const Offset(0, 12),
                              ),
                              if (absDelta < 0.3)
                                BoxShadow(
                                  color: cs.primary.withValues(alpha: 0.2),
                                  blurRadius: 32,
                                  spreadRadius: -8,
                                ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(22),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                _posterImage(anime.image, cs),
                                Positioned(
                                  left: 0,
                                  top: 0,
                                  child: _CornerRankBadge(
                                    rank: index + 1,
                                    cs: cs,
                                    topLeftRadius: 21,
                                  ),
                                ),
                                if (rating > 0)
                                  Positioned(
                                    right: 0,
                                    top: 0,
                                    child: _CornerRatingBadge(
                                      rating: rating,
                                      cs: cs,
                                      topRightRadius: 21,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                ),
              ),
              );
            },
          ),
        ),
        const SizedBox(height: 6),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Column(
            children: [
              Text(
                _formatStatus(active.status).toUpperCase(),
                style: TextStyle(
                  fontSize: 11,
                  color: cs.primary,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.1,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                active.title ?? 'Unknown',
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: 'Poppins-Bold',
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                  height: 1.2,
                  letterSpacing: -0.25,
                ),
              ),
              if (metaParts.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  metaParts.join('  ·  '),
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () => _navigateToDetails(active),
                      icon: Icon(
                        widget.isManga
                            ? Icons.menu_book_rounded
                            : Icons.play_arrow_rounded,
                        size: 19,
                      ),
                      label: Text(
                        widget.isManga ? 'Read now' : 'Watch now',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: cs.primary,
                        foregroundColor: cs.onPrimary,
                        elevation: 0,
                        minimumSize: const Size.fromHeight(44),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  _CircleActionBtn(
                    icon: Icons.bookmark_border_rounded,
                    cs: cs,
                    onTap: () => _navigateToDetails(active),
                  ),
                  const SizedBox(width: 8),
                  _CircleActionBtn(
                    icon: Icons.info_outline_rounded,
                    cs: cs,
                    onTap: () => _navigateToDetails(active),
                  ),
                ],
              ),
              if (count > 1) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(dotCount, (i) {
                    final isSelected = i == activeDot;
                    return GestureDetector(
                      onTap: () => _goToSlide(i),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        width: isSelected ? 20 : 6,
                        height: 5,
                        margin: const EdgeInsets.symmetric(horizontal: 3),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? cs.primary
                              : cs.onSurface.withValues(alpha: 0.22),
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildModernMobile(BuildContext context, ColorScheme cs) {
    final count = _safeData.length;
    final dotCount = math.min(count, 5);
    final activeDot = _currentIndex % dotCount;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SizedBox(
          height: 452,
          child: PageView.builder(
            controller: _mobileController,
            padEnds: false,
            itemCount: count,
            onPageChanged: (i) {
              setState(() => _currentIndex = i);
              if (!_isPaused && count > 1) {
                _progressController.forward(from: 0);
              }
            },
            itemBuilder: (_, index) => Padding(
              padding: EdgeInsets.only(
                left: index == 0 ? 16 : 6,
                right: index == count - 1 ? 16 : 6,
              ),
              child: _buildMobileSlide(context, index, cs),
            ),
          ),
        ),
        if (count > 1) ...[
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(dotCount, (i) {
              final isSelected = i == activeDot;
              return GestureDetector(
                onTap: () => _goToSlide(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  curve: Curves.easeOutCubic,
                  width: isSelected ? 20 : 6,
                  height: 5,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? cs.primary
                        : cs.onSurface.withValues(alpha: 0.22),
                    borderRadius: BorderRadius.circular(3),
                  ),
                ),
              );
            }),
          ),
        ],
      ],
    );
  }

  Widget _buildMobileSlide(BuildContext context, int index, ColorScheme cs) {
    final anime = _safeData[index];
    final rating = _parseRating(anime.rating);
    final statusLabel = _formatStatus(anime.status);
    final posterUrl =
        (anime.image != null && anime.image!.isNotEmpty)
        ? anime.image!
        : (anime.bannerImage ?? '');

    final metaParts = <String>[];
    if (anime.type != null && anime.type!.trim().isNotEmpty) {
      metaParts.add(anime.type!.trim());
    }
    if (anime.episodes != null && anime.episodes! > 0) {
      metaParts.add('${anime.episodes} ${widget.isManga ? 'ch' : 'eps'}');
    }
    if (anime.genres != null && anime.genres!.isNotEmpty) {
      metaParts.add(anime.genres!.take(2).join(' · '));
    }

    return GestureDetector(
      onTap: () => _navigateToDetails(anime),
      child: Container(
        decoration: BoxDecoration(
          color: cs.surfaceContainer,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.2),
            width: 1,
          ),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(23),
          child: Stack(
            fit: StackFit.expand,
            children: [
              _posterImage(posterUrl, cs, alignment: Alignment.topCenter),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.22),
                      Colors.transparent,
                      Colors.black.withValues(alpha: 0.45),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                child: _CornerRankBadge(
                  rank: index + 1,
                  cs: cs,
                  topLeftRadius: 22,
                ),
              ),
              Positioned(
                left: 10,
                right: 10,
                bottom: 10,
                child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainer.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: cs.outlineVariant.withValues(alpha: 0.18),
                      width: 0.9,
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
                              horizontal: 7,
                              vertical: 3,
                            ),
                            decoration: BoxDecoration(
                              color: cs.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              statusLabel.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.7,
                                color: cs.primary,
                              ),
                            ),
                          ),
                          const Spacer(),
                          if (rating > 0)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.star_rounded,
                                  size: 14,
                                  color: cs.primary,
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  rating.toStringAsFixed(1),
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                    color: cs.onSurface,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        anime.title ?? 'Unknown',
                        maxLines: 3,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Poppins-Bold',
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: cs.onSurface,
                          height: 1.2,
                          letterSpacing: -0.2,
                        ),
                      ),
                      if (metaParts.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          metaParts.join('  ·  '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: () => _navigateToDetails(anime),
                              icon: Icon(
                                widget.isManga
                                    ? Icons.menu_book_rounded
                                    : Icons.play_arrow_rounded,
                                size: 19,
                              ),
                              label: Text(
                                widget.isManga ? 'Read now' : 'Watch now',
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: cs.primary,
                                foregroundColor: cs.onPrimary,
                                elevation: 0,
                                minimumSize: const Size.fromHeight(42),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(21),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _CircleActionBtn(
                            icon: Icons.bookmark_border_rounded,
                            cs: cs,
                            onTap: () => _navigateToDetails(anime),
                          ),
                          const SizedBox(width: 8),
                          _CircleActionBtn(
                            icon: Icons.info_outline_rounded,
                            cs: cs,
                            onTap: () => _navigateToDetails(anime),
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
    );
  }

  Widget _posterImage(
    String? url,
    ColorScheme cs, {
    Alignment alignment = Alignment.center,
  }) {
    if (url == null || url.isEmpty) {
      return Container(
        color: cs.surfaceContainerHighest,
        alignment: Alignment.center,
        child: Icon(Icons.movie_rounded, color: cs.onSurfaceVariant, size: 32),
      );
    }
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      alignment: alignment,
      errorWidget: (_, __, ___) => Container(
        color: cs.surfaceContainerHighest,
        alignment: Alignment.center,
        child: Icon(Icons.movie_rounded, color: cs.onSurfaceVariant, size: 32),
      ),
    );
  }
}

class _CornerRankBadge extends StatelessWidget {
  final int rank;
  final ColorScheme cs;
  final double topLeftRadius;

  const _CornerRankBadge({
    required this.rank,
    required this.cs,
    required this.topLeftRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 6, 13, 7),
      decoration: BoxDecoration(
        color: cs.primary,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(topLeftRadius),
          bottomRight: const Radius.circular(16),
        ),
        boxShadow: [
          BoxShadow(
            color: cs.primary.withValues(alpha: 0.35),
            blurRadius: 12,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Text(
        '#$rank',
        style: TextStyle(
          fontFamily: 'Poppins-Bold',
          fontSize: 12.5,
          fontWeight: FontWeight.w800,
          color: cs.onPrimary,
          height: 1.0,
        ),
      ),
    );
  }
}

class _CornerRatingBadge extends StatelessWidget {
  final double rating;
  final ColorScheme cs;
  final double topRightRadius;

  const _CornerRatingBadge({
    required this.rating,
    required this.cs,
    required this.topRightRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(11, 6, 12, 7),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.64),
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(topRightRadius),
          bottomLeft: const Radius.circular(16),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.star_rounded, size: 13.5, color: cs.primary),
          const SizedBox(width: 4),
          Text(
            rating.toStringAsFixed(1),
            style: const TextStyle(
              fontSize: 12,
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

class _SpotlightChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color? accent;
  final BorderRadius? borderRadius;

  const _SpotlightChip({
    required this.label,
    this.icon,
    this.accent,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.56),
        borderRadius: borderRadius ?? BorderRadius.circular(14),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.16),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13.5, color: accent ?? Colors.white),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: accent ?? Colors.white,
              height: 1.0,
            ),
          ),
        ],
      ),
    );
  }
}

class _CircleNavBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;

  const _CircleNavBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
          shape: BoxShape.circle,
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.18),
            width: 0.8,
          ),
        ),
        alignment: Alignment.center,
        child: Icon(icon, size: 18, color: cs.onSurface),
      ),
    );
  }
}

class _CircleActionBtn extends StatelessWidget {
  final IconData icon;
  final ColorScheme cs;
  final VoidCallback onTap;

  const _CircleActionBtn({
    required this.icon,
    required this.cs,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(23),
      child: Container(
        width: 42,
        height: 42,
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest.withValues(alpha: 0.6),
          shape: BoxShape.circle,
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.25),
            width: 0.9,
          ),
        ),
        alignment: Alignment.center,
        child: Icon(icon, color: cs.onSurface, size: 19),
      ),
    );
  }
}
