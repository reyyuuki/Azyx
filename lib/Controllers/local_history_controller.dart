import 'dart:developer';
import 'package:azyx/Database/isar_models/local_history_item.dart';
import 'package:azyx/main.dart';
import 'package:get/get.dart';
import 'package:isar_community/isar.dart';
final localHistoryController = Get.find<LocalHistoryController>();
class LocalHistoryController extends GetxController {
  final RxList<LocalHistoryItem> animeWatchingHistory = RxList();
  final RxList<LocalHistoryItem> mangaReadingHistory = RxList();
  final RxList<LocalHistoryItem> continueItems = RxList();
  @override
  void onInit() {
    super.onInit();
    _loadHistory();
  }
  void _loadHistory() {
    final all = isar.localHistoryItems.where().findAllSync();
    animeWatchingHistory.assignAll(
      all.where((e) => e.mediaType == HistoryMediaType.anime).toList()..sort(
        (a, b) => (b.lastWatched ?? DateTime(0)).compareTo(
          a.lastWatched ?? DateTime(0),
        ),
      ),
    );
    mangaReadingHistory.assignAll(
      all.where((e) => e.mediaType == HistoryMediaType.manga).toList()..sort(
        (a, b) => (b.lastWatched ?? DateTime(0)).compareTo(
          a.lastWatched ?? DateTime(0),
        ),
      ),
    );
    log(
      'History loaded — anime: ${animeWatchingHistory.length}, manga: ${mangaReadingHistory.length}',
    );
    _syncContinueItems();
  }

  void _syncContinueItems() {
    final merged = <LocalHistoryItem>[
      ...animeWatchingHistory,
      ...mangaReadingHistory,
    ]..sort(
        (a, b) => (b.lastWatched ?? DateTime(0)).compareTo(
          a.lastWatched ?? DateTime(0),
        ),
      );
    continueItems.assignAll(merged);
  }
  int _generateStableId(String title, HistoryMediaType type) {
    final key = '${type.name}_$title';
    int hash = 0;
    for (int i = 0; i < key.length; i++) {
      hash = (31 * hash + key.codeUnitAt(i)) & 0x7FFFFFFF;
    }
    return hash;
  }
  void addToWatchingHistory(LocalHistoryItem data) {
    data.mediaType = HistoryMediaType.anime;
    data.lastWatched = DateTime.now();
    if (data.mediaId == null && data.title != null) {
      data.mediaId = _generateStableId(data.title!, HistoryMediaType.anime);
    }
    isar.writeTxnSync(() {
      final existing = isar.localHistoryItems
          .filter()
          .mediaIdEqualTo(data.mediaId)
          .mediaTypeEqualTo(HistoryMediaType.anime)
          .findFirstSync();
      if (existing != null) {
        data.id = existing.id;
        if (_isPlaceholderTitle(data.title) &&
            !_isPlaceholderTitle(existing.title)) {
          data.title = existing.title;
        }
        if ((data.image == null || data.image!.isEmpty) &&
            existing.image != null &&
            existing.image!.isNotEmpty) {
          data.image = existing.image;
        }
      }
      isar.localHistoryItems.putSync(data);
    });
    final index = animeWatchingHistory.indexWhere(
      (i) => i.mediaId == data.mediaId,
    );
    if (index != -1) {
      animeWatchingHistory.removeAt(index);
    }
    animeWatchingHistory.insert(0, data);
    _syncContinueItems();
    log('Added to anime history: ${data.title}');
  }
  void removeFromWatchingHistory(int mediaId) {
    isar.writeTxnSync(() {
      final item = isar.localHistoryItems
          .filter()
          .mediaIdEqualTo(mediaId)
          .mediaTypeEqualTo(HistoryMediaType.anime)
          .findFirstSync();
      if (item != null) isar.localHistoryItems.deleteSync(item.id);
    });
    animeWatchingHistory.removeWhere((h) => h.mediaId == mediaId);
    _syncContinueItems();
  }
  void addToReadingHistory(LocalHistoryItem data) {
    data.mediaType = HistoryMediaType.manga;
    data.lastWatched = DateTime.now();
    if (data.mediaId == null && data.title != null) {
      data.mediaId = _generateStableId(data.title!, HistoryMediaType.manga);
    }
    isar.writeTxnSync(() {
      final existing = isar.localHistoryItems
          .filter()
          .mediaIdEqualTo(data.mediaId)
          .mediaTypeEqualTo(HistoryMediaType.manga)
          .findFirstSync();
      if (existing != null) {
        data.id = existing.id;
        if (_isPlaceholderTitle(data.title) &&
            !_isPlaceholderTitle(existing.title)) {
          data.title = existing.title;
        }
        if ((data.image == null || data.image!.isEmpty) &&
            existing.image != null &&
            existing.image!.isNotEmpty) {
          data.image = existing.image;
        }
      }
      isar.localHistoryItems.putSync(data);
    });
    final index = mangaReadingHistory.indexWhere(
      (i) => i.mediaId == data.mediaId,
    );
    if (index != -1) {
      mangaReadingHistory.removeAt(index);
    }
    mangaReadingHistory.insert(0, data);
    _syncContinueItems();
    log('Added to manga history: ${data.title}');
  }
  void removeFromReadingHistory(int mediaId) {
    isar.writeTxnSync(() {
      final item = isar.localHistoryItems
          .filter()
          .mediaIdEqualTo(mediaId)
          .mediaTypeEqualTo(HistoryMediaType.manga)
          .findFirstSync();
      if (item != null) isar.localHistoryItems.deleteSync(item.id);
    });
    mangaReadingHistory.removeWhere((h) => h.mediaId == mediaId);
    _syncContinueItems();
  }
  void clearAnimeHistory() {
    isar.writeTxnSync(() {
      final ids = animeWatchingHistory.map((e) => e.id).toList();
      isar.localHistoryItems.deleteAllSync(ids);
    });
    animeWatchingHistory.clear();
    _syncContinueItems();
  }
  void clearMangaHistory() {
    isar.writeTxnSync(() {
      final ids = mangaReadingHistory.map((e) => e.id).toList();
      isar.localHistoryItems.deleteAllSync(ids);
    });
    mangaReadingHistory.clear();
    _syncContinueItems();
  }

  void restoreItem(LocalHistoryItem item) {
    isar.writeTxnSync(() {
      item.id = Isar.autoIncrement;
      isar.localHistoryItems.putSync(item);
    });
    if (item.mediaType == HistoryMediaType.anime) {
      animeWatchingHistory.removeWhere((h) => h.mediaId == item.mediaId);
      animeWatchingHistory.add(item);
      animeWatchingHistory.sort(
        (a, b) => (b.lastWatched ?? DateTime(0)).compareTo(
          a.lastWatched ?? DateTime(0),
        ),
      );
    } else {
      mangaReadingHistory.removeWhere((h) => h.mediaId == item.mediaId);
      mangaReadingHistory.add(item);
      mangaReadingHistory.sort(
        (a, b) => (b.lastWatched ?? DateTime(0)).compareTo(
          a.lastWatched ?? DateTime(0),
        ),
      );
    }
    _syncContinueItems();
  }
  bool _isPlaceholderTitle(String? value) {
    if (value == null || value.trim().isEmpty) return true;
    final trimmed = value.trim();
    return trimmed == '??' || trimmed.startsWith('Media ');
  }

  void backfillAnimeMetadata({
    required int mediaId,
    String? title,
    String? image,
  }) {
    final validTitle = !_isPlaceholderTitle(title) ? title!.trim() : null;
    final validImage = (image != null && image.trim().isNotEmpty)
        ? image.trim()
        : null;
    if (validTitle == null && validImage == null) return;

    bool changed = false;
    isar.writeTxnSync(() {
      final existing = isar.localHistoryItems
          .filter()
          .mediaIdEqualTo(mediaId)
          .mediaTypeEqualTo(HistoryMediaType.anime)
          .findFirstSync();
      if (existing != null) {
        bool itemChanged = false;
        if (validTitle != null && _isPlaceholderTitle(existing.title)) {
          existing.title = validTitle;
          itemChanged = true;
        }
        if (validImage != null &&
            (existing.image == null || existing.image!.isEmpty)) {
          existing.image = validImage;
          itemChanged = true;
        }
        if (itemChanged) {
          isar.localHistoryItems.putSync(existing);
          changed = true;
        }
      }
    });

    if (changed) {
      for (final item in animeWatchingHistory) {
        if (item.mediaId == mediaId) {
          if (validTitle != null && _isPlaceholderTitle(item.title)) {
            item.title = validTitle;
          }
          if (validImage != null && (item.image == null || item.image!.isEmpty)) {
            item.image = validImage;
          }
        }
      }
      animeWatchingHistory.refresh();
      _syncContinueItems();
    }
  }

  void refreshHistory() {
    _loadHistory();
  }
}
