import 'dart:io';
import 'package:azyx/Database/isar_models/episode_class.dart';
import 'package:azyx/Screens/Manga/Details/tabs/widgets/chapter_item.dart';
import 'package:azyx/Screens/Manga/Read/view/manga_page_view_custom.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_bottom_sheet.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:azyx/Widgets/common/m3_slider.dart';
import 'package:azyx/Widgets/common/search_widget.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

class ReaderControls extends StatefulWidget {
  final String mangaTitle;
  final Rx<String> chapterTitle;
  final Rx<int> totalImages;
  final Rx<int> currentPage;
  final Rx<bool> isShowed;
  final Rx<MangaPageViewMode> selectedMode;
  final Rx<MangaPageViewDirection> selectedDirection;
  final MangaPageViewController controller;
  final List<Chapter> chapterList;
  final void Function(bool isNext) onNavigate;
  final void Function(String link) onChapterChaged;
  final Rx<double> pageWidth;
  final void Function(int)? onPageSelected;

  const ReaderControls({
    super.key,
    required this.chapterTitle,
    required this.mangaTitle,
    required this.isShowed,
    required this.chapterList,
    required this.selectedMode,
    required this.currentPage,
    required this.onNavigate,
    required this.onChapterChaged,
    required this.controller,
    required this.totalImages,
    required this.pageWidth,
    required this.selectedDirection,
    this.onPageSelected,
  });

  @override
  State<ReaderControls> createState() => _ReaderControlsState();
}

class _ReaderControlsState extends State<ReaderControls> {
  final RxList<Chapter> filteredList = RxList();

  @override
  void initState() {
    super.initState();
    filteredList.value = widget.chapterList;
  }

  void _onProgressBarTap(double progress) {
    if (widget.totalImages.value > 0) {
      final targetIndex = (progress.round() - 1).clamp(
        0,
        widget.totalImages.value - 1,
      );
      if (widget.onPageSelected != null) {
        widget.onPageSelected!(targetIndex);
      } else {
        widget.controller.jumpToPage(targetIndex);
      }
    }
  }

  Widget _hudIconButton({
    required BuildContext context,
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: cs.surfaceContainerHigh.withValues(alpha: 0.72),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: cs.outlineVariant.withValues(alpha: 0.18),
              width: 0.8,
            ),
          ),
          alignment: Alignment.center,
          child: Icon(icon, size: 19, color: cs.onSurface),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDesktop =
        Platform.isWindows || Platform.isLinux || Platform.isMacOS;
    final topInset = MediaQuery.of(context).padding.top;

    return Positioned.fill(
      child: Obx(() {
        final visible = widget.isShowed.value;
        return IgnorePointer(
          ignoring: !visible,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                16,
                isDesktop ? 44 : topInset + 10,
                16,
                16,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  AnimatedSlide(
                    offset: visible ? Offset.zero : const Offset(0, -0.35),
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: AnimatedOpacity(
                      opacity: visible ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 180),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: isDesktop ? 920 : double.infinity,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerLow.withValues(
                                alpha: 0.92,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: cs.outlineVariant.withValues(
                                  alpha: 0.18,
                                ),
                                width: 0.9,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.36),
                                  blurRadius: 24,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                _hudIconButton(
                                  context: context,
                                  icon: Icons.arrow_back_rounded,
                                  tooltip: 'Back',
                                  onTap: () => Navigator.of(context).maybePop(),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      AzyXText(
                                        text: widget.mangaTitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        color: cs.onSurface,
                                        fontVariant: FontVariant.bold,
                                        fontSize: 15,
                                      ),
                                      const SizedBox(height: 1),
                                      Obx(
                                        () => Text(
                                          widget.chapterTitle.value.isNotEmpty
                                              ? widget.chapterTitle.value
                                              : 'Loading chapter...',
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: cs.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 10),
                                _hudIconButton(
                                  context: context,
                                  icon: Icons.menu_book_rounded,
                                  tooltip: 'Chapters',
                                  onTap: chapterBottomSheet,
                                ),
                                if (isDesktop) ...[
                                  const SizedBox(width: 8),
                                  ValueListenableBuilder<bool>(
                                    valueListenable: AzyxTitleBar.isFullScreen,
                                    builder: (_, isFull, __) => _hudIconButton(
                                      context: context,
                                      icon: isFull
                                          ? Icons.fullscreen_exit_rounded
                                          : Icons.fullscreen_rounded,
                                      tooltip: isFull
                                          ? 'Exit Fullscreen (F)'
                                          : 'Fullscreen (F)',
                                      onTap: () => AzyxTitleBar.setFullScreen(
                                        !isFull,
                                      ),
                                    ),
                                  ),
                                ],
                                const SizedBox(width: 8),
                                _hudIconButton(
                                  context: context,
                                  icon: Icons.tune_rounded,
                                  tooltip: 'Reading Settings',
                                  onTap: () =>
                                      settingsBottomSheet(widget.pageWidth),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  AnimatedSlide(
                    offset: visible ? Offset.zero : const Offset(0, 0.35),
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    child: AnimatedOpacity(
                      opacity: visible ? 1.0 : 0.0,
                      duration: const Duration(milliseconds: 180),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: isDesktop ? 760 : double.infinity,
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 10,
                            ),
                            decoration: BoxDecoration(
                              color: cs.surfaceContainerLow.withValues(
                                alpha: 0.92,
                              ),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: cs.outlineVariant.withValues(
                                  alpha: 0.18,
                                ),
                                width: 0.9,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: 0.36),
                                  blurRadius: 24,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: Row(
                              children: [
                                _hudIconButton(
                                  context: context,
                                  icon: Icons.skip_previous_rounded,
                                  tooltip: 'Previous Chapter',
                                  onTap: () => widget.onNavigate(false),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Obx(
                                    () => M3Slider(
                                      value: widget.totalImages.value > 0
                                          ? (widget.currentPage.value
                                                        .toDouble() +
                                                    1.0)
                                                .clamp(
                                                  1.0,
                                                  widget.totalImages.value
                                                      .toDouble(),
                                                )
                                          : 1.0,
                                      max: widget.totalImages.value > 1
                                          ? widget.totalImages.value.toDouble()
                                          : 2.0,
                                      divisions: widget.totalImages.value > 1
                                          ? widget.totalImages.value - 1
                                          : 1,
                                      onChanged: (value) {
                                        _onProgressBarTap(value);
                                        widget.currentPage.value =
                                            value.round() - 1;
                                      },
                                      onDragStart: (value) {
                                        _onProgressBarTap(value);
                                        widget.currentPage.value =
                                            value.round() - 1;
                                      },
                                      onDragEnd: (value) {
                                        _onProgressBarTap(value);
                                        widget.currentPage.value =
                                            value.round() - 1;
                                      },
                                      min: 1.0,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Obx(() {
                                  final cur = widget.currentPage.value + 1;
                                  final tot = widget.totalImages.value;
                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: cs.surfaceContainerHigh.withValues(
                                        alpha: 0.72,
                                      ),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Text(
                                      tot > 0 ? '$cur / $tot' : '0 / 0',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w600,
                                        color: cs.onSurface,
                                      ),
                                    ),
                                  );
                                }),
                                const SizedBox(width: 10),
                                _hudIconButton(
                                  context: context,
                                  icon: Icons.skip_next_rounded,
                                  tooltip: 'Next Chapter',
                                  onTap: () => widget.onNavigate(true),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  void settingsBottomSheet(Rx<double> pageWidth) {
    final cs = Theme.of(context).colorScheme;
    final isDesktop =
        Platform.isWindows || Platform.isLinux || Platform.isMacOS;

    AzyxBottomSheet.show(
      context,
      title: 'Reading Settings',
      subtitle: 'Customize layout, direction, and page width',
      icon: Icons.tune_rounded,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () {
                Navigator.of(context).pop();
                chapterBottomSheet();
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 13,
                  horizontal: 14,
                ),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerHigh.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: cs.outlineVariant.withValues(alpha: 0.16),
                    width: 0.8,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.menu_book_rounded,
                      size: 19,
                      color: cs.primary,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Chapters List',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: cs.onSurface,
                        ),
                      ),
                    ),
                    Text(
                      '${widget.chapterList.length}',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 18,
                      color: cs.onSurfaceVariant,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Reading Mode',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 10),
            Obx(
              () => GridView.count(
                crossAxisCount: 2,
                shrinkWrap: true,
                childAspectRatio: 2.7,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  _buildReadingModeCard(
                    icon: Icons.east_rounded,
                    title: 'Left to Right',
                    mode: MangaPageViewMode.paged,
                    direction: MangaPageViewDirection.right,
                    isSelected:
                        widget.selectedMode.value == MangaPageViewMode.paged &&
                        widget.selectedDirection.value ==
                            MangaPageViewDirection.right,
                  ),
                  _buildReadingModeCard(
                    icon: Icons.west_rounded,
                    title: 'Right to Left',
                    mode: MangaPageViewMode.paged,
                    direction: MangaPageViewDirection.left,
                    isSelected:
                        widget.selectedMode.value == MangaPageViewMode.paged &&
                        widget.selectedDirection.value ==
                            MangaPageViewDirection.left,
                  ),
                  _buildReadingModeCard(
                    icon: Icons.view_day_rounded,
                    title: 'Webtoon',
                    mode: MangaPageViewMode.continuous,
                    direction: MangaPageViewDirection.down,
                    isSelected:
                        widget.selectedMode.value ==
                            MangaPageViewMode.continuous &&
                        widget.selectedDirection.value ==
                            MangaPageViewDirection.down,
                  ),
                  _buildReadingModeCard(
                    icon: Icons.chrome_reader_mode_rounded,
                    title: 'Standard',
                    mode: MangaPageViewMode.paged,
                    direction: MangaPageViewDirection.down,
                    isSelected:
                        widget.selectedMode.value == MangaPageViewMode.paged &&
                        widget.selectedDirection.value ==
                            MangaPageViewDirection.down,
                  ),
                ],
              ),
            ),
            if (isDesktop) ...[
              const SizedBox(height: 20),
              Obx(
                () => Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Page Width',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      '${pageWidth.value.round()} px',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: cs.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Obx(
                () => M3Slider(
                  indiactorTime: '${pageWidth.value.round()}px',
                  onChanged: (v) {
                    pageWidth.value = v;
                  },
                  max: Get.width,
                  min: 360,
                  value: pageWidth.value.clamp(360, Get.width),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildReadingModeCard({
    required IconData icon,
    required String title,
    required bool isSelected,
    required MangaPageViewMode mode,
    required MangaPageViewDirection direction,
  }) {
    final cs = Theme.of(context).colorScheme;
    return InkWell(
      onTap: () {
        widget.selectedMode.value = mode;
        widget.selectedDirection.value = direction;
      },
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? cs.primary.withValues(alpha: 0.6)
                : cs.outlineVariant.withValues(alpha: 0.16),
            width: isSelected ? 1.3 : 0.8,
          ),
          color: isSelected
              ? cs.primary.withValues(alpha: 0.14)
              : cs.surfaceContainerHigh.withValues(alpha: 0.35),
        ),
        child: Row(
          children: [
            Icon(
              icon,
              color: isSelected ? cs.primary : cs.onSurfaceVariant,
              size: 19,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? cs.primary : cs.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void chapterBottomSheet() {
    filteredList.value = widget.chapterList;
    AzyxBottomSheet.show(
      context,
      title: 'Chapters',
      subtitle: '${widget.chapterList.length} chapters available',
      icon: Icons.menu_book_rounded,
      maxHeightFactor: 0.78,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SearchBox(
            name: 'Search Chapter',
            ontap: () {},
            onChanged: (value) {
              if (value.isNotEmpty) {
                final q = value.toLowerCase();
                filteredList.value = widget.chapterList
                    .where((ch) => (ch.title ?? '').toLowerCase().contains(q))
                    .toList();
              } else {
                filteredList.value = widget.chapterList;
              }
            },
          ),
          const SizedBox(height: 12),
          Flexible(
            child: Obx(
              () => ListView.builder(
                shrinkWrap: true,
                itemCount: filteredList.length,
                itemBuilder: (_, index) {
                  final ch = filteredList[index];
                  return GestureDetector(
                    onTap: () {
                      if (ch.link != null) {
                        widget.onChapterChaged(ch.link!);
                      }
                      Navigator.of(context).pop();
                    },
                    child: ChapterItem(chapter: ch),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
