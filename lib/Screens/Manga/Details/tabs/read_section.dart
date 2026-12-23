import 'dart:developer';
import 'package:azyx/Controllers/source/source_controller.dart';
import 'package:azyx/Database/isar_models/episode_class.dart';
import 'package:azyx/Models/wrong_title_search.dart';
import 'package:azyx/Screens/Manga/Details/tabs/widgets/chapter_item.dart';
import 'package:azyx/Screens/Manga/Read/view/read.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_normal_card.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_gradient_container.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_text.dart';
import 'package:azyx/Widgets/anime/mapped_title.dart';
import 'package:azyx/Widgets/common/search_widget.dart';
import 'package:azyx/Widgets/custom_drop_down.dart';
import 'package:azyx/core/icons/icons_broken.dart';
import 'package:azyx/utils/Functions/multiplier_extension.dart';
import 'package:anymex_extension_runtime_bridge/anymex_extension_runtime_bridge.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';

class ReadSection extends StatefulWidget {
  final String image;
  final String id;
  final Rx<Source> selectedSource;
  final RxList<Source> installedExtensions;
  final Rx<String> animeTitle;
  final Rx<String> totalEpisodes;
  final RxList<Chapter> chaptersList;
  final Rx<bool> hasError;
  final Rx<bool>? isFetching;
  final Rx<String> syncId;
  final Function(List<DEpisode>) onChanged;
  final Function(String) onTitleChanged;
  final Function() onSourceChanged;
  const ReadSection({
    super.key,
    required this.id,
    required this.image,
    required this.installedExtensions,
    required this.totalEpisodes,
    required this.selectedSource,
    required this.chaptersList,
    required this.hasError,
    this.isFetching,
    required this.onChanged,
    required this.onTitleChanged,
    required this.onSourceChanged,
    required this.syncId,
    required this.animeTitle,
  });
  @override
  State<ReadSection> createState() => _WatchSectionState();
}
class _WatchSectionState extends State<ReadSection> {
  final RxList<WrongTitleSearch> wrongTitleSearchData = RxList();
  final RxList<Chapter> filteredList = RxList();
  TextEditingController wrongTitle = TextEditingController();
  final Rx<int> searchNumber = 1.obs;
  final Rx<bool> isSearchLoading = false.obs;
  final Rx<bool> searchError = false.obs;
  @override
  void initState() {
    super.initState();
    filteredList.value = widget.chaptersList;
  }
  Future<void> wrongTitleSearch(String query, BuildContext context) async {
    isSearchLoading.value = true;
    searchError.value = false;
    wrongTitleSearchData.clear();
    try {
      final response = await sourceController.activeMangaSource.value!.methods
          .search(query, 1, []);
      if (response.list.isNotEmpty) {
        final data = response.list;
        for (var item in data) {
          wrongTitleSearchData.add(
            WrongTitleSearch(
              image: item.cover,
              title: item.title,
              link: item.url,
            ),
          );
        }
      } else {
        searchError.value = true;
      }
    } catch (e) {
      log("Error while searching for wrong title: $e");
      searchError.value = true;
    } finally {
      isSearchLoading.value = false;
    }
  }
  void handleEpisodes(String value) {
    if (value.isNotEmpty) {
      filteredList.value = widget.chaptersList
          .where((i) => i.title!.contains(value))
          .toList();
    } else {
      filteredList.value = widget.chaptersList;
    }
  }
  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    final sourceDropdown = CustomSourceDropdown(
      items: sourceController.installedMangaExtensions,
      selectedSource: sourceController.activeMangaSource.value,
      sourceController: sourceController,
      labelText: 'Choose Source',
      onChanged: (value) {
        if (value != null) {
          final matched = sourceController.installedMangaExtensions.firstWhere(
            (i) =>
                i.id.toString() == value ||
                "${i.name}_${i.id}" == value ||
                i.name == value,
            orElse: () => sourceController.installedMangaExtensions.first,
          );
          widget.onSourceChanged();
          sourceController.activeMangaSource.value = matched;
          sourceController.setActiveSource(matched);
          setState(() {
            widget.hasError.value = false;
          });
        }
      },
    );

    final mappedTitle = MappedTitle(
      name: "Total Chapters",
      animeTitle: widget.animeTitle,
      totalEpisodes: widget.totalEpisodes,
    );

    final wrongTitleButton = OutlinedButton.icon(
      onPressed: () {
        widget.hasError.value = false;
        wrongTitle.text = widget.animeTitle.value;
        wrongTitleSearch(wrongTitle.text, context);
        wrongTitleSheet(context);
      },
      icon: const Icon(Icons.edit_rounded, size: 15),
      label: const Text(
        'Wrong Title?',
        style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
      ),
      style: OutlinedButton.styleFrom(
        foregroundColor: cs.onSurface,
        side: BorderSide(color: cs.outlineVariant.withValues(alpha: 0.25)),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    final sortButton = IconButton.filledTonal(
      tooltip: 'Reverse order',
      onPressed: () => filteredList.value = filteredList.reversed.toList(),
      icon: const Icon(Broken.arrow_3, size: 18),
      style: IconButton.styleFrom(
        backgroundColor: cs.primary.withValues(alpha: 0.14),
        foregroundColor: cs.primary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );

    return ListView(
      padding: EdgeInsets.all(isWide ? 20 : 15),
      shrinkWrap: true,
      physics: const BouncingScrollPhysics(),
      children: [
        if (isWide)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: sourceDropdown),
              const SizedBox(width: 14),
              Expanded(child: mappedTitle),
            ],
          )
        else ...[
          sourceDropdown,
          const SizedBox(height: 16),
          mappedTitle,
        ],
        const SizedBox(height: 20),
        if (isWide)
          Row(
            children: [
              const AzyXText(
                text: "Chapters",
                fontVariant: FontVariant.bold,
                fontSize: 22,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: SearchBox(
                  name: "Search Chapter",
                  ontap: () {},
                  onChanged: (value) {
                    handleEpisodes(value);
                  },
                ),
              ),
              const SizedBox(width: 10),
              wrongTitleButton,
              const SizedBox(width: 8),
              sortButton,
            ],
          )
        else ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const AzyXText(
                text: "Chapters",
                fontVariant: FontVariant.bold,
                fontSize: 22,
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  wrongTitleButton,
                  const SizedBox(width: 8),
                  sortButton,
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          SearchBox(
            name: "Search Chapter",
            ontap: () {},
            onChanged: (value) {
              handleEpisodes(value);
            },
          ),
        ],
        const SizedBox(height: 18),
        Obx(
          () => widget.hasError.value
              ? Image.asset('assets/images/sticker.png', fit: BoxFit.contain)
              : (widget.isFetching?.value ?? widget.chaptersList.isEmpty)
              ? const Center(child: LoadingIndicatorM3E())
              : filteredList.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(vertical: 40),
                    child: Text(
                      "No chapters found",
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, constraints) {
                    final w = constraints.maxWidth;
                    void openChapter(Chapter ch) {
                      log('[AzyX ReadSection] Tapped: title="${ch.title}" link="${ch.link}" number=${ch.number}');
                      log('[AzyX ReadSection] chaptersList.length=${widget.chaptersList.length} filteredList.length=${filteredList.length}');
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) {
                            return ReadPage(
                              mediaId: widget.id,
                              syncId: widget.syncId.value,
                              source: widget.selectedSource.value,
                              chapterList: widget.chaptersList,
                              link: ch.link!,
                              mangaTitle: widget.animeTitle.value,
                              mangaImage: widget.image,
                            );
                          },
                        ),
                      );
                    }

                    if (w < 680) {
                      return Column(
                        children: [
                          for (int i = 0; i < filteredList.length; i++) ...[
                            GestureDetector(
                              onTap: () => openChapter(filteredList[i]),
                              child: ChapterItem(chapter: filteredList[i]),
                            ),
                            if (i < filteredList.length - 1)
                              const SizedBox(height: 6),
                          ],
                        ],
                      );
                    }

                    final cols = w >= 1080 ? 3 : 2;
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        mainAxisExtent: 68,
                      ),
                      itemCount: filteredList.length,
                      itemBuilder: (context, index) {
                        final ch = filteredList[index];
                        return GestureDetector(
                          onTap: () => openChapter(ch),
                          child: ChapterItem(chapter: ch),
                        );
                      },
                    );
                  },
                ),
        ),
        100.height,
      ],
    );
  }
  void wrongTitleSheet(context) {
    showModalBottomSheet(
      context: context,
      enableDrag: true,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
      ),
      builder: (context) {
        return AzyXGradientContainer(
          height: Get.height * 0.9,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
          padding: const EdgeInsets.fromLTRB(10, 20, 10, 10),
          child: Column(
            children: [
              AzyXText(
                text: widget.selectedSource.value.name!,
                fontVariant: FontVariant.bold,
                fontSize: 20,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 20),
              TextField(
                onSubmitted: (value) {
                  if (value.trim().isNotEmpty) {
                    wrongTitleSearch(value.trim(), context);
                  }
                },
                controller: wrongTitle,
                decoration: InputDecoration(
                  fillColor: Theme.of(
                    context,
                  ).colorScheme.surfaceContainerLowest,
                  labelText: "Search",
                  labelStyle: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  prefixIcon: const Icon(Broken.search_normal),
                  prefixIconColor: Theme.of(context).colorScheme.primary,
                  isDense: true,
                  filled: true,
                  enabledBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderSide: BorderSide(
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Obx(
                () {
                  if (isSearchLoading.value) {
                    return const Expanded(
                      child: Center(
                        child: LoadingIndicatorM3E(),
                      ),
                    );
                  }
                  if (searchError.value) {
                    return Expanded(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_off_rounded,
                              size: 40,
                              color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.3),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              "No results found",
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.5),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  if (wrongTitleSearchData.isEmpty) {
                    return Expanded(
                      child: Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.search_rounded,
                              size: 40,
                              color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.3),
                            ),
                            const SizedBox(height: 10),
                            Text(
                              "Type a title to search",
                              style: TextStyle(
                                color: Theme.of(context).colorScheme.onSurfaceVariant.withOpacity(0.5),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }
                  return Expanded(
                    child: GridView(
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            childAspectRatio: 0.52,
                            crossAxisSpacing: 1.0,
                          ),
                      children: wrongTitleSearchData.map((item) {
                        return GestureDetector(
                          onTap: () async {
                            widget.chaptersList.value = [];
                            Navigator.pop(context);
                            try {
                              final data = await sourceController
                                  .activeMangaSource
                                  .value!
                                  .methods
                                  .getDetail(DMedia.withUrl(item.link!));
                              widget.onChanged(
                                data.episodes!.reversed.toList(),
                              );
                              widget.onTitleChanged(item.title!);
                              widget.chaptersList.value = mChapterToChapter(
                                data.episodes!,
                                item.title!,
                              );
                            } catch (e) {
                              log("Error getting manga details: $e");
                              widget.hasError.value = true;
                            }
                          },
                          child: AzyXCard(item: item),
                        );
                      }).toList(),
                    ),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }
}
