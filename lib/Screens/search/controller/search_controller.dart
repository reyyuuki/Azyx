import 'package:azyx/Controllers/anilist_data_controller.dart';
import 'package:azyx/Models/media.dart';
import 'package:azyx/utils/utils.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';

class SearchController extends GetxController {
  final RxList<Media> searchItemList = RxList();
  final TextEditingController textController = TextEditingController();
  final RxBool isLoading = false.obs;
  final RxBool hasSearched = false.obs;
  final RxString errorMessage = ''.obs;
  final RxBool isGrid = true.obs;
  final bool isManga;
  final RxMap<String, dynamic> activeFilters = <String, dynamic>{}.obs;
  final RxInt activeFilterCount = 0.obs;

  SearchController({required this.isManga});

  @override
  void onClose() {
    textController.dispose();
    super.onClose();
  }

  void onListStyleChanged() {
    isGrid.value = !isGrid.value;
  }

  void updateFilters(Map<String, dynamic> filters) {
    activeFilters.value = Map<String, dynamic>.from(filters);
    _updateFilterCount();
    onQuery();
  }

  void _updateFilterCount() {
    int count = 0;
    if (activeFilters['format'] != null) count++;
    if (activeFilters['status'] != null) count++;
    if (activeFilters['season'] != null) count++;
    if (activeFilters['seasonYear'] != null) count++;
    if (activeFilters['country'] != null) count++;
    if (activeFilters['source'] != null) count++;
    if (activeFilters['minScore'] != null) count++;
    if (activeFilters['isAdult'] == true) count++;
    if (activeFilters['sort'] != null &&
        (activeFilters['sort'] as List).isNotEmpty &&
        (activeFilters['sort'] as List).first != 'POPULARITY_DESC') {
      count++;
    }
    if (activeFilters['genres'] != null &&
        (activeFilters['genres'] as List).isNotEmpty) {
      count++;
    }
    if (activeFilters['excludeGenres'] != null &&
        (activeFilters['excludeGenres'] as List).isNotEmpty) {
      count++;
    }
    if (activeFilters['tags'] != null &&
        (activeFilters['tags'] as List).isNotEmpty) {
      count++;
    }
    if (activeFilters['excludeTags'] != null &&
        (activeFilters['excludeTags'] as List).isNotEmpty) {
      count++;
    }
    activeFilterCount.value = count;
  }

  void clearFilters() {
    activeFilters.clear();
    activeFilterCount.value = 0;
    if (textController.text.trim().isNotEmpty) {
      onQuery();
    } else {
      hasSearched.value = false;
      searchItemList.clear();
    }
  }

  void removeFilter(String filterKey) {
    activeFilters.remove(filterKey);
    _updateFilterCount();
    if (textController.text.trim().isNotEmpty || activeFilterCount.value > 0) {
      onQuery();
    } else {
      hasSearched.value = false;
      searchItemList.clear();
    }
  }

  void removeGenre(String genre) {
    if (activeFilters['genres'] != null) {
      final genres = List<String>.from(activeFilters['genres']);
      genres.remove(genre);
      if (genres.isEmpty) {
        activeFilters.remove('genres');
      } else {
        activeFilters['genres'] = genres;
      }
      _updateFilterCount();
      onQuery();
    }
  }

  void removeTag(String tag) {
    if (activeFilters['tags'] != null) {
      final tags = List<String>.from(activeFilters['tags']);
      tags.remove(tag);
      if (tags.isEmpty) {
        activeFilters.remove('tags');
      } else {
        activeFilters['tags'] = tags;
      }
      _updateFilterCount();
      onQuery();
    }
  }

  Future<void> onQuery() async {
    final query = textController.text.trim();
    if (query.isEmpty && activeFilterCount.value == 0 && activeFilters.isEmpty) {
      hasSearched.value = false;
      searchItemList.clear();
      errorMessage.value = '';
      return;
    }
    try {
      isLoading.value = true;
      hasSearched.value = true;
      errorMessage.value = '';
      final isAdultFilter = activeFilters['isAdult'] == true ? true : false;
      final data = isManga
          ? await anilistDataController.searchAnilistManga(
              query: query,
              format: activeFilters['format'],
              status: activeFilters['status'],
              countryOfOrigin: activeFilters['country'],
              source: activeFilters['source'],
              averageScoreGreater: activeFilters['minScore'],
              isAdult: isAdultFilter,
              genres: activeFilters['genres'] != null
                  ? List<String>.from(activeFilters['genres'])
                  : null,
              genresNotIn: activeFilters['excludeGenres'] != null
                  ? List<String>.from(activeFilters['excludeGenres'])
                  : null,
              tags: activeFilters['tags'] != null
                  ? List<String>.from(activeFilters['tags'])
                  : null,
              tagsNotIn: activeFilters['excludeTags'] != null
                  ? List<String>.from(activeFilters['excludeTags'])
                  : null,
              sort: activeFilters['sort'] != null
                  ? List<String>.from(activeFilters['sort'])
                  : ['POPULARITY_DESC'],
            )
          : await anilistDataController.searchAnilistAnime(
              query: query,
              format: activeFilters['format'],
              status: activeFilters['status'],
              season: activeFilters['season'],
              seasonYear: activeFilters['seasonYear'],
              countryOfOrigin: activeFilters['country'],
              source: activeFilters['source'],
              averageScoreGreater: activeFilters['minScore'],
              isAdult: isAdultFilter,
              genres: activeFilters['genres'] != null
                  ? List<String>.from(activeFilters['genres'])
                  : null,
              genresNotIn: activeFilters['excludeGenres'] != null
                  ? List<String>.from(activeFilters['excludeGenres'])
                  : null,
              tags: activeFilters['tags'] != null
                  ? List<String>.from(activeFilters['tags'])
                  : null,
              tagsNotIn: activeFilters['excludeTags'] != null
                  ? List<String>.from(activeFilters['excludeTags'])
                  : null,
              sort: activeFilters['sort'] != null
                  ? List<String>.from(activeFilters['sort'])
                  : ['POPULARITY_DESC'],
            );
      searchItemList.value = data;
      Utils.log('Search completed: ${data.length} results found');
    } catch (e) {
      errorMessage.value =
          'Error searching ${isManga ? 'manga' : 'anime'}: ${e.toString()}';
      Utils.log('Search error: $e');
    } finally {
      isLoading.value = false;
    }
  }

  void clearSearch() {
    textController.clear();
    if (activeFilterCount.value > 0) {
      onQuery();
    } else {
      hasSearched.value = false;
      searchItemList.clear();
      errorMessage.value = '';
    }
  }
}
