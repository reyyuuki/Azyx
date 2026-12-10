import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class FilterBottomSheet extends StatefulWidget {
  final bool isManga;
  final Function(Map<String, dynamic>) onApplyFilters;
  final Map<String, dynamic>? initialFilters;

  const FilterBottomSheet({
    super.key,
    required this.isManga,
    required this.onApplyFilters,
    this.initialFilters,
  });

  @override
  State<FilterBottomSheet> createState() => _FilterBottomSheetState();
}

class _FilterBottomSheetState extends State<FilterBottomSheet> {
  String? selectedFormat;
  String? selectedStatus;
  String? selectedSeason;
  int? selectedSeasonYear;
  String? selectedCountry;
  String? selectedSource;
  int? selectedMinScore;
  bool isAdult = false;
  bool excludeMode = false;
  List<String> selectedGenres = [];
  List<String> excludedGenres = [];
  List<String> selectedTags = [];
  List<String> excludedTags = [];
  String selectedSort = 'POPULARITY_DESC';

  static const List<String> animeFormats = [
    'TV',
    'TV_SHORT',
    'MOVIE',
    'SPECIAL',
    'OVA',
    'ONA',
    'MUSIC',
  ];

  static const List<String> mangaFormats = ['MANGA', 'NOVEL', 'ONE_SHOT'];

  static const List<String> statusOptions = [
    'FINISHED',
    'RELEASING',
    'NOT_YET_RELEASED',
    'HIATUS',
    'CANCELLED',
  ];

  static const List<String> seasonOptions = [
    'WINTER',
    'SPRING',
    'SUMMER',
    'FALL',
  ];

  static const Map<String, String> sortOptions = {
    'POPULARITY_DESC': 'Most Popular',
    'POPULARITY': 'Least Popular',
    'SCORE_DESC': 'Highest Rated',
    'SCORE': 'Lowest Rated',
    'TRENDING_DESC': 'Trending',
    'START_DATE_DESC': 'Newest',
    'START_DATE': 'Oldest',
    'TITLE_ROMAJI': 'Title A-Z',
    'TITLE_ROMAJI_DESC': 'Title Z-A',
    'FAVOURITES_DESC': 'Most Favorited',
    'UPDATED_AT_DESC': 'Recently Updated',
  };

  static const Map<String, String> countryOptions = {
    'JP': 'Japan',
    'KR': 'South Korea',
    'CN': 'China',
    'TW': 'Taiwan',
  };

  static const Map<String, String> sourceOptions = {
    'ORIGINAL': 'Original',
    'MANGA': 'Manga',
    'LIGHT_NOVEL': 'Light Novel',
    'WEB_NOVEL': 'Web Novel',
    'VISUAL_NOVEL': 'Visual Novel',
    'VIDEO_GAME': 'Video Game',
    'OTHER': 'Other',
  };

  static const List<int> scoreOptions = [60, 70, 80, 90];

  static const List<String> commonGenres = [
    'Action',
    'Adventure',
    'Comedy',
    'Drama',
    'Ecchi',
    'Fantasy',
    'Horror',
    'Mahou Shoujo',
    'Mecha',
    'Music',
    'Mystery',
    'Psychological',
    'Romance',
    'Sci-Fi',
    'Slice of Life',
    'Sports',
    'Supernatural',
    'Thriller',
  ];

  static const List<String> commonTags = [
    'School',
    'Demons',
    'Magic',
    'Military',
    'Police',
    'Vampires',
    'Aliens',
    'Isekai',
    'Reincarnation',
    'Delinquents',
    'Dragons',
    'Friendship',
    'Ghosts',
    'Gods',
    'Guns',
    'Harem',
    'Historical',
    'Idols',
    'Kaiju',
    'Martial Arts',
    'Ninja',
    'Pirates',
    'Robots',
    'Samurai',
    'Space',
    'Time Travel',
    'Tragedy',
    'War',
    'Zombies',
  ];

  @override
  void initState() {
    super.initState();
    _initializeFilters();
  }

  void _initializeFilters() {
    final filters = widget.initialFilters;
    if (filters == null) return;
    selectedFormat = filters['format'];
    selectedStatus = filters['status'];
    selectedSeason = filters['season'];
    selectedSeasonYear = filters['seasonYear'];
    selectedCountry = filters['country'];
    selectedSource = filters['source'];
    selectedMinScore = filters['minScore'];
    isAdult = filters['isAdult'] == true;
    selectedGenres = List<String>.from(filters['genres'] ?? []);
    excludedGenres = List<String>.from(filters['excludeGenres'] ?? []);
    selectedTags = List<String>.from(filters['tags'] ?? []);
    excludedTags = List<String>.from(filters['excludeTags'] ?? []);
    selectedSort =
        (filters['sort'] as List?)?.first?.toString() ?? 'POPULARITY_DESC';
  }

  int get _activeCount {
    int count = 0;
    if (selectedFormat != null) count++;
    if (selectedStatus != null) count++;
    if (selectedSeason != null) count++;
    if (selectedSeasonYear != null) count++;
    if (selectedCountry != null) count++;
    if (selectedSource != null) count++;
    if (selectedMinScore != null) count++;
    if (isAdult) count++;
    if (selectedSort != 'POPULARITY_DESC') count++;
    if (selectedGenres.isNotEmpty) count++;
    if (excludedGenres.isNotEmpty) count++;
    if (selectedTags.isNotEmpty) count++;
    if (excludedTags.isNotEmpty) count++;
    return count;
  }

  String _formatLabel(String raw) {
    if (widget.isManga) {
      return switch (raw) {
        'MANGA' => 'Manga',
        'NOVEL' => 'Light Novel',
        'ONE_SHOT' => 'One Shot',
        _ => raw.replaceAll('_', ' '),
      };
    }
    return switch (raw) {
      'TV' => 'TV Show',
      'TV_SHORT' => 'TV Short',
      'MOVIE' => 'Movie',
      'SPECIAL' => 'Special',
      'OVA' => 'OVA',
      'ONA' => 'ONA',
      'MUSIC' => 'Music',
      _ => raw.replaceAll('_', ' '),
    };
  }

  String _statusLabel(String raw) {
    return switch (raw) {
      'FINISHED' => 'Finished',
      'RELEASING' => widget.isManga ? 'Releasing' : 'Airing',
      'NOT_YET_RELEASED' =>
        widget.isManga ? 'Not Yet Released' : 'Not Yet Aired',
      'HIATUS' => 'Hiatus',
      'CANCELLED' => 'Cancelled',
      _ => raw.replaceAll('_', ' '),
    };
  }

  void _resetAll() {
    HapticFeedback.lightImpact();
    setState(() {
      selectedFormat = null;
      selectedStatus = null;
      selectedSeason = null;
      selectedSeasonYear = null;
      selectedCountry = null;
      selectedSource = null;
      selectedMinScore = null;
      isAdult = false;
      excludeMode = false;
      selectedGenres.clear();
      excludedGenres.clear();
      selectedTags.clear();
      excludedTags.clear();
      selectedSort = 'POPULARITY_DESC';
    });
  }

  void _apply() {
    HapticFeedback.mediumImpact();
    final filters = <String, dynamic>{};
    if (selectedFormat != null) filters['format'] = selectedFormat;
    if (selectedStatus != null) filters['status'] = selectedStatus;
    if (selectedSeason != null) filters['season'] = selectedSeason;
    if (selectedSeasonYear != null) filters['seasonYear'] = selectedSeasonYear;
    if (selectedCountry != null) filters['country'] = selectedCountry;
    if (selectedSource != null) filters['source'] = selectedSource;
    if (selectedMinScore != null) filters['minScore'] = selectedMinScore;
    if (isAdult) filters['isAdult'] = true;
    if (selectedGenres.isNotEmpty) filters['genres'] = selectedGenres;
    if (excludedGenres.isNotEmpty) filters['excludeGenres'] = excludedGenres;
    if (selectedTags.isNotEmpty) filters['tags'] = selectedTags;
    if (excludedTags.isNotEmpty) filters['excludeTags'] = excludedTags;
    filters['sort'] = [selectedSort];
    widget.onApplyFilters(filters);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final formats = widget.isManga ? mangaFormats : animeFormats;
    final currentYear = DateTime.now().year + 1;
    final years = List<int>.generate(currentYear - 1989, (i) => currentYear - i);

    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.78,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionHeader(cs, 'Sort By'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: sortOptions.entries.map((entry) {
                      final isSelected = selectedSort == entry.key;
                      return _FilterPill(
                        label: entry.value,
                        isSelected: isSelected,
                        onTap: () => setState(() => selectedSort = entry.key),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  _sectionHeader(cs, 'Format'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: formats.map((f) {
                      final isSelected = selectedFormat == f;
                      return _FilterPill(
                        label: _formatLabel(f),
                        isSelected: isSelected,
                        onTap: () => setState(
                          () => selectedFormat = isSelected ? null : f,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  _sectionHeader(cs, 'Status'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: statusOptions.map((s) {
                      final isSelected = selectedStatus == s;
                      return _FilterPill(
                        label: _statusLabel(s),
                        isSelected: isSelected,
                        onTap: () => setState(
                          () => selectedStatus = isSelected ? null : s,
                        ),
                      );
                    }).toList(),
                  ),
                  if (!widget.isManga) ...[
                    const SizedBox(height: 20),
                    _sectionHeader(cs, 'Season'),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: seasonOptions.map((s) {
                        final isSelected = selectedSeason == s;
                        final label = s[0] + s.substring(1).toLowerCase();
                        return _FilterPill(
                          label: label,
                          isSelected: isSelected,
                          onTap: () => setState(
                            () => selectedSeason = isSelected ? null : s,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    _sectionHeader(cs, 'Year'),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: years.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, index) {
                          final y = years[index];
                          final isSelected = selectedSeasonYear == y;
                          return _FilterPill(
                            label: '$y',
                            isSelected: isSelected,
                            onTap: () => setState(
                              () => selectedSeasonYear = isSelected ? null : y,
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                  const SizedBox(height: 20),
                  _sectionHeader(cs, 'Country of Origin'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: countryOptions.entries.map((entry) {
                      final isSelected = selectedCountry == entry.key;
                      return _FilterPill(
                        label: entry.value,
                        isSelected: isSelected,
                        onTap: () => setState(
                          () => selectedCountry = isSelected ? null : entry.key,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  _sectionHeader(cs, 'Source Material'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: sourceOptions.entries.map((entry) {
                      final isSelected = selectedSource == entry.key;
                      return _FilterPill(
                        label: entry.value,
                        isSelected: isSelected,
                        onTap: () => setState(
                          () => selectedSource = isSelected ? null : entry.key,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  _sectionHeader(cs, 'Minimum Score'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _FilterPill(
                        label: 'Any',
                        isSelected: selectedMinScore == null,
                        onTap: () => setState(() => selectedMinScore = null),
                      ),
                      ...scoreOptions.map((score) {
                        final isSelected = selectedMinScore == score;
                        return _FilterPill(
                          label: '$score%+',
                          isSelected: isSelected,
                          onTap: () => setState(
                            () => selectedMinScore = isSelected ? null : score,
                          ),
                        );
                      }),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _sectionHeader(cs, 'Genres'),
                      InkWell(
                        onTap: () => setState(() => excludeMode = !excludeMode),
                        borderRadius: BorderRadius.circular(10),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: excludeMode
                                ? cs.error.withValues(alpha: 0.14)
                                : cs.surfaceContainerHighest.withValues(
                                    alpha: 0.35,
                                  ),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: excludeMode
                                  ? cs.error.withValues(alpha: 0.45)
                                  : cs.outlineVariant.withValues(alpha: 0.18),
                              width: 0.8,
                            ),
                          ),
                          child: Text(
                            excludeMode ? 'Mode: Exclude' : 'Mode: Include',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color:
                                  excludeMode ? cs.error : cs.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: commonGenres.map((g) {
                      final isIncluded = selectedGenres.contains(g);
                      final isExcluded = excludedGenres.contains(g);
                      return _FilterPill(
                        label: isExcluded ? '- $g' : g,
                        isSelected: isIncluded || isExcluded,
                        isDestructive: isExcluded,
                        onTap: () {
                          setState(() {
                            if (excludeMode) {
                              selectedGenres.remove(g);
                              if (isExcluded) {
                                excludedGenres.remove(g);
                              } else {
                                excludedGenres.add(g);
                              }
                            } else {
                              excludedGenres.remove(g);
                              if (isIncluded) {
                                selectedGenres.remove(g);
                              } else {
                                selectedGenres.add(g);
                              }
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),
                  _sectionHeader(cs, 'Tags'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: commonTags.map((t) {
                      final isIncluded = selectedTags.contains(t);
                      final isExcluded = excludedTags.contains(t);
                      return _FilterPill(
                        label: isExcluded ? '- $t' : t,
                        isSelected: isIncluded || isExcluded,
                        isDestructive: isExcluded,
                        onTap: () {
                          setState(() {
                            if (excludeMode) {
                              selectedTags.remove(t);
                              if (isExcluded) {
                                excludedTags.remove(t);
                              } else {
                                excludedTags.add(t);
                              }
                            } else {
                              excludedTags.remove(t);
                              if (isIncluded) {
                                selectedTags.remove(t);
                              } else {
                                selectedTags.add(t);
                              }
                            }
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      color: cs.surfaceContainerHighest.withValues(alpha: 0.3),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: cs.outlineVariant.withValues(alpha: 0.16),
                        width: 0.8,
                      ),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Include 18+ Content',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w600,
                                  color: cs.onSurface,
                                ),
                              ),
                              Text(
                                'Show adult-rated titles in results',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch.adaptive(
                          value: isAdult,
                          activeTrackColor: cs.primary,
                          onChanged: (v) => setState(() => isAdult = v),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _apply,
                  icon: const Icon(Icons.check_rounded, size: 18),
                  label: Text(
                    _activeCount > 0
                        ? 'Apply Filters ($_activeCount)'
                        : 'Apply Filters',
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                    elevation: 0,
                    minimumSize: const Size.fromHeight(46),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              InkWell(
                onTap: _resetAll,
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 46,
                  height: 46,
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerHighest.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: cs.outlineVariant.withValues(alpha: 0.2),
                      width: 0.8,
                    ),
                  ),
                  alignment: Alignment.center,
                  child: Icon(
                    Icons.refresh_rounded,
                    color: cs.onSurfaceVariant,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(ColorScheme cs, String title) {
    return Text(
      title.toUpperCase(),
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.0,
        color: cs.primary,
      ),
    );
  }
}

class _FilterPill extends StatelessWidget {
  final String label;
  final bool isSelected;
  final bool isDestructive;
  final VoidCallback onTap;

  const _FilterPill({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.isDestructive = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final activeColor = isDestructive ? cs.error : cs.primary;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: isSelected
              ? activeColor.withValues(alpha: 0.16)
              : cs.surfaceContainerHighest.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: isSelected
                ? activeColor.withValues(alpha: 0.6)
                : cs.outlineVariant.withValues(alpha: 0.16),
            width: isSelected ? 1.0 : 0.7,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? activeColor : cs.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
