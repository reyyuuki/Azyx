import 'dart:developer';
import 'dart:io';
import 'package:azyx/Controllers/discord/discord_rpc.dart';
import 'package:azyx/Controllers/services/service_handler.dart';
import 'package:azyx/Controllers/source/source_controller.dart';
import 'package:azyx/Database/isar_models/episode_class.dart';
import 'package:azyx/Database/keys/data_keys.dart';
import 'package:azyx/Database/kv_helper.dart';
import 'package:azyx/Screens/Manga/Details/tabs/widgets/reader_controls.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:azyx/utils/utils.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:anymex_extension_runtime_bridge/anymex_extension_runtime_bridge.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:azyx/Controllers/local_history_controller.dart';
import 'package:azyx/Database/isar_models/local_history_item.dart';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:azyx/Widgets/subsampling_scale_image_view/subsampling_image_provider.dart';
import 'package:azyx/Screens/Manga/Read/view/manga_page_view_custom.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';

class ReadPage extends StatefulWidget {
  final String mangaTitle;
  final String mangaImage;
  final String link;
  final Source source;
  final List<Chapter> chapterList;
  final String? syncId;
  final String? mediaId;
  final int? initialPage;
  const ReadPage({
    super.key,
    required this.source,
    required this.link,
    required this.mangaImage,
    required this.chapterList,
    required this.mangaTitle,
    this.mediaId,
    this.syncId,
    this.initialPage,
  });
  @override
  State<ReadPage> createState() => _ReadPageState();
}

class _ReadPageState extends State<ReadPage> {
  bool _isFirstLoad = true;
  final RxList<PageUrl> pagesList = RxList();
  final Rx<int> totalImages = 0.obs;
  final Rx<int> _currentPage = 1.obs;
  final Rx<String> chapterTitle = ''.obs;
  final Rx<String> chapterUrl = ''.obs;
  final Rx<bool> isShowed = true.obs;
  final Rx<bool> hasNextChapter = true.obs;
  final Rx<bool> hasPreviousChapter = true.obs;
  final Rx<MangaPageViewMode> readingLayout = MangaPageViewMode.continuous.obs;
  final Rx<double> pageWidth = (Get.width - 200).obs;
  final Rx<MangaPageViewDirection> readingDirection =
      MangaPageViewDirection.down.obs;
  final MangaPageViewController pageViewController = MangaPageViewController();
  final FocusNode _focusNode = FocusNode();
  Worker? _titleBarWorker;
  Worker? _pageWidthWorker;
  Worker? _layoutWorker;
  Worker? _directionWorker;
  bool _isLoadingNext = false;
  bool _pendingInitialJump = false;
  bool _userHasScrolled = false;
  int _loadGeneration = 0;
  final List<Chapter> pagesChapters = [];
  final Rx<int> relativeCurrentPage = 0.obs;
  final Rx<int> relativeTotalPages = 0.obs;
  final Set<String> _loadedChapterLinks = {};
  @override
  void initState() {
    super.initState();
    log('[AzyX Reader] initState: widget.link = ${widget.link}');
    log(
      '[AzyX Reader] initState: chapterList length = ${widget.chapterList.length}, initialPage = ${widget.initialPage}',
    );
    _currentPage.value =
        (widget.initialPage != null && widget.initialPage! >= 0)
            ? widget.initialPage!
            : 0;
    chapterUrl.value = widget.link;
    final savedWidth = ReaderKeys.pageWidth.get<double>(Get.width - 200);
    pageWidth.value = savedWidth.clamp(360.0, Get.width);
    final savedMode = ReaderKeys.readingMode.get<String>(
      MangaPageViewMode.continuous.name,
    );
    readingLayout.value = MangaPageViewMode.values.firstWhere(
      (m) => m.name == savedMode,
      orElse: () => MangaPageViewMode.continuous,
    );
    final savedDir = ReaderKeys.readingDirection.get<String>(
      MangaPageViewDirection.down.name,
    );
    readingDirection.value = MangaPageViewDirection.values.firstWhere(
      (d) => d.name == savedDir,
      orElse: () => MangaPageViewDirection.down,
    );
    _pageWidthWorker = ever(pageWidth, (double v) {
      ReaderKeys.pageWidth.set(v);
    });
    _layoutWorker = ever(readingLayout, (MangaPageViewMode m) {
      ReaderKeys.readingMode.set(m.name);
    });
    _directionWorker = ever(readingDirection, (MangaPageViewDirection d) {
      ReaderKeys.readingDirection.set(d.name);
    });
    if (AzyxTitleBar.isDesktop) {
      AzyxTitleBar.isHiddenInPlayer.value = !isShowed.value;
      _titleBarWorker = ever(isShowed, (bool visible) {
        AzyxTitleBar.isHiddenInPlayer.value = !visible;
      });
    }
    loadPages();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _titleBarWorker?.dispose();
    _titleBarWorker = null;
    _pageWidthWorker?.dispose();
    _pageWidthWorker = null;
    _layoutWorker?.dispose();
    _layoutWorker = null;
    _directionWorker?.dispose();
    _directionWorker = null;
    if (pagesList.isNotEmpty && !_pendingInitialJump) {
      _saveCurrentAlignment();
      localHistoryEntry();
    }
    _focusNode.dispose();
    if (AzyxTitleBar.isDesktop) {
      AzyxTitleBar.isHiddenInPlayer.value = false;
      if (AzyxTitleBar.isFullScreen.value) {
        AzyxTitleBar.setFullScreen(false);
      }
    }
    super.dispose();
  }

  String _alignmentStorageKey(String link) {
    return '${widget.mediaId ?? widget.mangaTitle}::$link';
  }

  void _saveCurrentAlignment() {
    if (pagesList.isEmpty || chapterUrl.value.isEmpty) return;
    final curPage = _getPageIndexInChapter(_currentPage.value);
    final maxIdx = pagesList.length - 1;
    final chapterPageIndex = curPage > 0
        ? (curPage - 1)
        : _currentPage.value.clamp(0, maxIdx);
    try {
      final raw = ReaderKeys.pageAlignments.get<String>('{}');
      final decoded = jsonDecode(raw);
      final Map<String, dynamic> map = decoded is Map<String, dynamic>
          ? Map<String, dynamic>.from(decoded)
          : <String, dynamic>{};
      map[_alignmentStorageKey(chapterUrl.value)] = {
        'page': chapterPageIndex,
        'align': pageViewController.currentAlignment,
      };
      if (map.length > 100) {
        map.remove(map.keys.first);
      }
      ReaderKeys.pageAlignments.set(jsonEncode(map));
    } catch (_) {}
  }

  double? _loadSavedAlignment(String link, int expectedPage) {
    try {
      final raw = ReaderKeys.pageAlignments.get<String>('{}');
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final entry = decoded[_alignmentStorageKey(link)];
      if (entry is Map) {
        final savedPage = entry['page'];
        final savedAlign = entry['align'];
        if (savedPage is int && savedPage == expectedPage && savedAlign is num) {
          return savedAlign.toDouble().clamp(-5.0, 1.0);
        }
      }
    } catch (_) {}
    return null;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent && event is! KeyRepeatEvent) {
      return KeyEventResult.ignored;
    }
    final key = event.logicalKey;
    final isRtl = readingDirection.value == MangaPageViewDirection.left;
    if (key == LogicalKeyboardKey.arrowRight ||
        key == LogicalKeyboardKey.keyD ||
        key == LogicalKeyboardKey.pageDown) {
      final delta = (key == LogicalKeyboardKey.pageDown || !isRtl) ? 1 : -1;
      final next = (_currentPage.value + delta).clamp(0, pagesList.length - 1);
      pageViewController.jumpToPage(next);
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowLeft ||
        key == LogicalKeyboardKey.keyA ||
        key == LogicalKeyboardKey.pageUp) {
      final delta = (key == LogicalKeyboardKey.pageUp || !isRtl) ? -1 : 1;
      final next = (_currentPage.value + delta).clamp(0, pagesList.length - 1);
      pageViewController.jumpToPage(next);
      return KeyEventResult.handled;
    }
    if (event is KeyDownEvent) {
      if (key == LogicalKeyboardKey.keyF || key == LogicalKeyboardKey.f11) {
        if (AzyxTitleBar.isDesktop) {
          AzyxTitleBar.setFullScreen(!AzyxTitleBar.isFullScreen.value);
        }
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyH || key == LogicalKeyboardKey.space) {
        isShowed.value = !isShowed.value;
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.escape) {
        if (AzyxTitleBar.isDesktop && AzyxTitleBar.isFullScreen.value) {
          AzyxTitleBar.setFullScreen(false);
        } else {
          Navigator.of(context).maybePop();
        }
        return KeyEventResult.handled;
      }
    }
    return KeyEventResult.ignored;
  }

  void localHistoryEntry({bool sync = false}) {
    log("media id: ${widget.mediaId}");
    final curPage = _getPageIndexInChapter(_currentPage.value);
    final totPages = _getTotalPagesInChapter(_currentPage.value);
    final finalTotal = totPages > 0 ? totPages : pagesList.length;
    final maxIdx = pagesList.isEmpty ? 0 : pagesList.length - 1;
    final chapterPageIndex = curPage > 0
        ? (curPage - 1)
        : _currentPage.value.clamp(0, maxIdx);
    final entry = LocalHistoryItem()
      ..mediaId = int.tryParse(widget.mediaId ?? '')
      ..title = widget.mangaTitle
      ..image = widget.mangaImage
      ..link = chapterUrl.value
      ..sourceName = widget.source.name
      ..progress = chapterTitle.value
      ..currentPage = chapterPageIndex
      ..currentTimeSeconds = chapterPageIndex + 1
      ..totalDurationSeconds = finalTotal > 0 ? finalTotal : null
      ..mediaType = HistoryMediaType.manga
      ..chapterList = widget.chapterList
      ..mangaSourceJson = jsonEncode(widget.source.toJson());
    if (sync) {
      localHistoryController.addToReadingHistory(entry);
    } else {
      Future.microtask(() => localHistoryController.addToReadingHistory(entry));
    }
  }

  void updateEntry() async {
    localHistoryEntry();
    if (serviceHandler.userData.value.name != null) {
      await serviceHandler.updateListEntry(
        serviceHandler.currentMedia.value,
        isAnime: false,
        syncId: widget.syncId,
      );
    }
  }

  Future<void> loadPages() async {
    final generation = ++_loadGeneration;
    final targetUrl = chapterUrl.value;
    log('[AzyX Reader] loadPages gen=$generation url=$targetUrl');
    PaintingBinding.instance.imageCache.clear();
    PaintingBinding.instance.imageCache.clearLiveImages();
    try {
      pagesList.value = [];
      pagesChapters.clear();
      _loadedChapterLinks.clear();
      _loadedChapterLinks.add(targetUrl);
      final index = widget.chapterList.indexWhere((i) => i.link == targetUrl);
      log(
        '[AzyX Reader] loadPages: found at index=$index in chapterList(${widget.chapterList.length})',
      );
      if (index == -1) {
        log(
          '[AzyX Reader] ERROR: link not found in chapterList! Dumping first 5 links:',
        );
        for (int i = 0; i < widget.chapterList.length && i < 5; i++) {
          log('  chapterList[$i].link = ${widget.chapterList[i].link}');
        }
        return;
      }
      final currentChapter = widget.chapterList[index];
      log(
        '[AzyX Reader] loadPages: chapter title=${currentChapter.title}, link=${currentChapter.link}',
      );
      chapterTitle.value = currentChapter.title ?? '';
      final pages = await sourceController.activeMangaSource.value!.methods
          .getPageList(
            DEpisode(
              episodeNumber: '1',
              url: targetUrl,
              name: currentChapter.title ?? '',
            ),
          );
      log(
        '[AzyX Reader] loadPages gen=$generation returned ${pages.length} pages, currentGen=$_loadGeneration',
      );
      if (pages.isNotEmpty) {
        log('[AzyX Reader] FIRST PAGE URL: ${pages.first.url}');
      }
      if (generation != _loadGeneration) {
        log('[AzyX Reader] loadPages: stale gen=$generation discarded');
        return;
      }
      final newChapters = List<Chapter>.filled(pages.length, currentChapter);
      pagesChapters.addAll(newChapters);
      PaintingBinding.instance.imageCache.clear();
      PaintingBinding.instance.imageCache.clearLiveImages();
      final targetInitialPage =
          (_isFirstLoad && widget.initialPage != null && pages.isNotEmpty)
          ? widget.initialPage!.clamp(0, pages.length - 1)
          : 0;
      final savedAlign = _isFirstLoad
          ? _loadSavedAlignment(chapterUrl.value, targetInitialPage)
          : null;
      _pendingInitialJump =
          _isFirstLoad && (targetInitialPage > 0 || savedAlign != null);
      _userHasScrolled = false;
      _currentPage.value = targetInitialPage;
      pagesList.value = pages;
      totalImages.value = pages.length;
      relativeCurrentPage.value = targetInitialPage;
      relativeTotalPages.value = pages.length;
      hasPreviousChapter.value = index < widget.chapterList.length - 1;
      hasNextChapter.value = index > 0;
      if (!_pendingInitialJump) {
        updateEntry();
      }
      if (Get.isRegistered<DiscordRPCController>()) {
        DiscordRPCController.instance.updateMangaPresence(
          title: widget.mangaTitle,
          poster: widget.mangaImage,
          mediaId: widget.mediaId,
          chapterNumber: currentChapter.number?.toString() ?? '${index + 1}',
          chapterTitle: currentChapter.title,
          currentPage: targetInitialPage + 1,
          totalPages: pages.length,
        );
      }
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && generation == _loadGeneration) {
          if (_isFirstLoad) {
            if (targetInitialPage > 0 || savedAlign != null) {
              final targetAlign = savedAlign ?? 0.15;
              pageViewController.jumpToPage(
                targetInitialPage,
                alignment: targetAlign,
              );
              Future.delayed(const Duration(milliseconds: 150), () {
                if (!mounted ||
                    generation != _loadGeneration ||
                    _userHasScrolled) {
                  return;
                }
                if (_pendingInitialJump) {
                  pageViewController.jumpToPage(
                    targetInitialPage,
                    alignment: targetAlign,
                  );
                }
              });
              Future.delayed(const Duration(milliseconds: 500), () {
                if (!mounted || generation != _loadGeneration) return;
                if (_pendingInitialJump) {
                  if (!_userHasScrolled) {
                    pageViewController.jumpToPage(
                      targetInitialPage,
                      alignment: targetAlign,
                    );
                  }
                  _pendingInitialJump = false;
                  updateEntry();
                }
              });
            }
            _isFirstLoad = false;
          } else {
            _pendingInitialJump = false;
            pageViewController.jumpToPage(0);
          }
        }
      });
    } catch (e) {
      if (generation != _loadGeneration) return;
      log("[AzyX Reader] Error: $e");
      azyxSnackBar(e.toString());
    }
  }

  void _checkPreloadNext(int index) {
    if (_isLoadingNext) return;
    final totalLoaded = pagesList.length;
    if (totalLoaded == 0) return;
    if (index >= totalLoaded - 5) {
      _loadNextChapter();
    }
  }

  Future<void> _loadNextChapter() async {
    final currentLink = pagesChapters.isEmpty
        ? chapterUrl.value
        : pagesChapters.last.link;
    final index = widget.chapterList.indexWhere((c) => c.link == currentLink);
    if (index == -1 || index == 0) return;
    final nextChapter = widget.chapterList[index - 1];
    if (nextChapter.link == null ||
        _loadedChapterLinks.contains(nextChapter.link)) {
      return;
    }
    _loadedChapterLinks.add(nextChapter.link!);
    _isLoadingNext = true;
    try {
      final pages = await sourceController.activeMangaSource.value!.methods
          .getPageList(
            DEpisode(
              episodeNumber: '1',
              url: nextChapter.link ?? '',
              name: nextChapter.title ?? '',
            ),
          );
      if (pages.isNotEmpty) {
        final currentChapter = widget.chapterList[index];
        final transitionUrl = PageUrl(
          'azyx://transition?from=${Uri.encodeComponent(currentChapter.title ?? '')}&to=${Uri.encodeComponent(nextChapter.title ?? '')}',
        );
        final newChapters = [
          nextChapter,
          ...List<Chapter>.filled(pages.length, nextChapter),
        ];
        pagesChapters.addAll(newChapters);
        pagesList.add(transitionUrl);
        pagesList.addAll(pages);
        totalImages.value = pagesList.length;
      }
    } catch (e) {
      log("Error loading next chapter: $e");
      _loadedChapterLinks.remove(nextChapter.link);
    } finally {
      _isLoadingNext = false;
    }
  }

  int _getPageIndexInChapter(int absoluteIndex) {
    if (absoluteIndex < 0 || absoluteIndex >= pagesChapters.length) return 0;
    final currentCh = pagesChapters[absoluteIndex];
    int count = 0;
    for (int i = 0; i <= absoluteIndex; i++) {
      if (pagesChapters[i].link == currentCh.link) {
        if (pagesList[i].url.startsWith('azyx://transition')) continue;
        count++;
      }
    }
    return count;
  }

  int _getTotalPagesInChapter(int absoluteIndex) {
    if (absoluteIndex < 0 || absoluteIndex >= pagesChapters.length) return 0;
    final currentCh = pagesChapters[absoluteIndex];
    int count = 0;
    for (int i = 0; i < pagesChapters.length; i++) {
      if (pagesChapters[i].link == currentCh.link) {
        if (pagesList[i].url.startsWith('azyx://transition')) continue;
        count++;
      }
    }
    return count;
  }

  void navigateChapter(bool isNext) {
    final index = widget.chapterList.indexWhere(
      (i) => i.link == chapterUrl.value,
    );
    Utils.log(
      "next: ${hasNextChapter.value} / previous: ${hasPreviousChapter.value} ",
    );
    if (index == -1) return;
    if (isNext && index > 0) {
      chapterUrl.value = widget.chapterList[index - 1].link!;
      loadPages();
      azyxSnackBar('${widget.chapterList[index - 1].number} chapter');
    } else if (!isNext && index < widget.chapterList.length - 1) {
      chapterUrl.value = widget.chapterList[index + 1].link!;
      loadPages();
      azyxSnackBar('${widget.chapterList[index + 1].number} chapter');
    } else {
      azyxSnackBar('No Chapter Avail');
    }
  }

  int getAbsoluteIndex(int relativeIndex) {
    final absIndex = _currentPage.value;
    if (absIndex < 0 || absIndex >= pagesChapters.length) return 0;
    final currentCh = pagesChapters[absIndex];
    int firstPageAbsIndex = -1;
    for (int i = 0; i < pagesChapters.length; i++) {
      if (pagesChapters[i].link == currentCh.link) {
        if (pagesList[i].url.startsWith('azyx://transition')) continue;
        firstPageAbsIndex = i;
        break;
      }
    }
    if (firstPageAbsIndex == -1) return 0;
    return firstPageAbsIndex + relativeIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Focus(
        focusNode: _focusNode,
        autofocus: true,
        onKeyEvent: _handleKeyEvent,
        child: Stack(
        fit: StackFit.expand,
        children: [
          Obx(() {
            if (pagesList.isEmpty) {
              return const Center(child: LoadingIndicatorM3E());
            }
            return NotificationListener<UserScrollNotification>(
              onNotification: (notification) {
                if (notification.direction != ScrollDirection.idle) {
                  _userHasScrolled = true;
                  _pendingInitialJump = false;
                }
                return false;
              },
              child: GestureDetector(
                onTap: () => isShowed.value = !isShowed.value,
                behavior: HitTestBehavior.translucent,
                child: MangaPageView(
                onTap: () => isShowed.value = !isShowed.value,
                onScrollEnd: () {
                  if (_pendingInitialJump || pagesList.isEmpty) return;
                  _saveCurrentAlignment();
                  localHistoryEntry();
                },
                pageCount: pagesList.length,
                initialPage:
                    (_isFirstLoad &&
                        widget.initialPage != null &&
                        pagesList.isNotEmpty)
                    ? widget.initialPage!.clamp(0, pagesList.length - 1)
                    : 0,
                controller: pageViewController,
                mode: readingLayout.value,
                options: MangaPageViewOptions(
                  mainAxisOverscroll: false,
                  crossAxisOverscroll: false,
                  minZoomLevel: switch (readingLayout.value) {
                    MangaPageViewMode.continuous => 0.75,
                    MangaPageViewMode.paged => 1.0,
                  },
                  maxZoomLevel: 8.0,
                  pageWidthLimit: Platform.isAndroid || Platform.isIOS
                      ? double.infinity
                      : pageWidth.value,
                  edgeIndicatorContainerSize: 240,
                  zoomOvershoot: true,
                  initialPageSize: const Size(300, 300),
                  precacheAhead: readingLayout.value == MangaPageViewMode.paged
                      ? 2
                      : 0,
                  precacheBehind: readingLayout.value == MangaPageViewMode.paged
                      ? 2
                      : 0,
                ),
                onPageChange: (index) {
                  if (_pendingInitialJump) {
                    return;
                  }
                  _currentPage.value = index;
                  if (index < 0 || index >= pagesChapters.length) return;
                  final url = (index < pagesList.length)
                      ? pagesList[index].url
                      : '';
                  if (url.startsWith('azyx://transition')) {
                    _checkPreloadNext(index);
                    return;
                  }
                  final chapter = pagesChapters[index];
                  if (chapter.link != chapterUrl.value) {
                    chapterUrl.value = chapter.link ?? '';
                    chapterTitle.value = chapter.title ?? '';
                    final chIndex = widget.chapterList.indexWhere(
                      (c) => c.link == chapter.link,
                    );
                    if (chIndex != -1) {
                      hasPreviousChapter.value =
                          chIndex < widget.chapterList.length - 1;
                      hasNextChapter.value = chIndex > 0;
                      relativeTotalPages.value = _getTotalPagesInChapter(index);
                    }
                    updateEntry();
                  }
                  relativeCurrentPage.value = _getPageIndexInChapter(index) - 1;
                  localHistoryEntry();
                  _checkPreloadNext(index);
                },
                direction: readingDirection.value,
                pageBuilder: (context, index) {
                  final page = pagesList[index];
                  final url = page.url;
                  final chapterLink =
                      (index >= 0 && index < pagesChapters.length)
                      ? (pagesChapters[index].link ?? '')
                      : '';
                  if (url.startsWith('azyx://transition')) {
                    final uri = Uri.parse(url);
                    final from = uri.queryParameters['from'] ?? '';
                    final to = uri.queryParameters['to'] ?? '';
                    return ReaderTransitionWidget(fromTitle: from, toTitle: to);
                  }
                  if (url.startsWith('http')) {
                    return CachedNetworkImage(
                      imageUrl: url,
                      cacheKey: '$chapterLink::$url',
                      fit: BoxFit.contain,
                      httpHeaders: (page.headers?.isEmpty ?? true)
                          ? {
                              'Referer':
                                  sourceController
                                      .activeMangaSource
                                      .value
                                      ?.baseUrl ??
                                  'AzyX',
                              'User-Agent':
                                  'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36',
                            }
                          : page.headers,
                      placeholder: (context, _) => AspectRatio(
                        aspectRatio: 0.65,
                        child: Container(
                          alignment: Alignment.center,
                          child: const LoadingIndicatorM3E(),
                        ),
                      ),
                      errorWidget: (context, url, error) => Container(
                        alignment: Alignment.center,
                        height: 300,
                        child: const Icon(
                          Icons.broken_image,
                          color: Colors.grey,
                        ),
                      ),
                    );
                  } else {
                    return SubsamplingImageProvider(
                      key: ValueKey('${chapterLink}_${url}_$index'),
                      page: page,
                      fit: BoxFit.contain,
                      cropBorders: false,
                      isContinuousMode:
                          readingLayout.value == MangaPageViewMode.continuous,
                      placeholder: Container(
                        alignment: Alignment.center,
                        height: 300,
                        child: const LoadingIndicatorM3E(),
                      ),
                    );
                  }
                },
                startEdgeDragIndicatorBuilder: (context, info) {
                  return Column(
                    spacing: 16,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedScale(
                        scale: info.isTriggered ? 1.6 : 1,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.elasticOut,
                        child: Icon(
                          hasPreviousChapter.value
                              ? Icons.skip_previous_rounded
                              : Icons.block_rounded,
                          color: info.isTriggered
                              ? Colors.white
                              : Colors.white54,
                          size: 36,
                        ),
                      ),
                      Text(
                        hasPreviousChapter.value
                            ? 'Previous chapter'
                            : "No previous chapter",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: info.isTriggered
                              ? Colors.white
                              : Colors.white54,
                        ),
                      ),
                    ],
                  );
                },
                endEdgeDragIndicatorBuilder: (context, info) {
                  return Column(
                    spacing: 16,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      AnimatedScale(
                        scale: info.isTriggered ? 1.6 : 1,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.elasticOut,
                        child: Icon(
                          hasNextChapter.value
                              ? Icons.skip_next_rounded
                              : Icons.block_rounded,
                          color: info.isTriggered
                              ? Colors.white
                              : Colors.white54,
                          size: 36,
                        ),
                      ),
                      Text(
                        hasNextChapter.value
                            ? 'Next chapter'
                            : "No next chapter",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: info.isTriggered
                              ? Colors.white
                              : Colors.white54,
                        ),
                      ),
                    ],
                  );
                },
                onStartEdgeDrag: hasPreviousChapter.value
                    ? () => navigateChapter(false)
                    : null,
                onEndEdgeDrag: hasNextChapter.value
                    ? () => navigateChapter(true)
                    : null,
              ),
              ),
            );
          }),
          ReaderControls(
            controller: pageViewController,
            pageWidth: pageWidth,
            selectedMode: readingLayout,
            selectedDirection: readingDirection,
            totalImages: relativeTotalPages,
            mangaTitle: widget.mangaTitle,
            chapterTitle: chapterTitle,
            isShowed: isShowed,
            chapterList: widget.chapterList,
            currentPage: relativeCurrentPage,
            onNavigate: navigateChapter,
            onChapterChaged: (link) {
              chapterUrl.value = link;
              loadPages();
            },
            onPageSelected: (relIndex) {
              final absIndex = getAbsoluteIndex(relIndex);
              pageViewController.jumpToPage(absIndex);
            },
          ),
          Positioned(
            bottom: 14,
            left: 0,
            right: 0,
            child: IgnorePointer(
              child: Obx(() {
                final cur = relativeCurrentPage.value;
                final tot = relativeTotalPages.value;
                if (tot == 0 || isShowed.value) return const SizedBox.shrink();
                return Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                        width: 0.8,
                      ),
                    ),
                    child: Text(
                      '${cur + 1} / $tot',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class ReaderTransitionWidget extends StatelessWidget {
  final String fromTitle;
  final String toTitle;
  const ReaderTransitionWidget({
    super.key,
    required this.fromTitle,
    required this.toTitle,
  });
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
      color: Colors.black,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 1,
            width: 100,
            color: colors.primary.withOpacity(0.5),
          ),
          const SizedBox(height: 20),
          Text(
            fromTitle,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          const Icon(
            Icons.keyboard_arrow_down_rounded,
            color: Colors.white54,
            size: 24,
          ),
          const SizedBox(height: 8),
          Text(
            toTitle,
            style: TextStyle(
              color: colors.primary,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            height: 1,
            width: 100,
            color: colors.primary.withOpacity(0.5),
          ),
        ],
      ),
    );
  }
}
