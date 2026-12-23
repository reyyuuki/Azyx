import 'dart:convert';
import 'dart:developer';
import 'package:azyx/Controllers/services/models/base_service.dart';
import 'package:azyx/Controllers/services/models/online_service.dart';
import 'package:azyx/Controllers/services/service_handler.dart';
import 'package:azyx/Database/isar_models/anime_details_data.dart';
import 'package:azyx/Database/keys/data_keys.dart';
import 'package:azyx/Database/kv_helper.dart';
import 'package:azyx/Models/anilist_user_data.dart';
import 'package:azyx/Models/media.dart';
import 'package:azyx/Models/params.dart';
import 'package:azyx/Models/user_media.dart';
import 'package:azyx/Screens/Anime/anime_screen.dart';
import 'package:azyx/Screens/search/search_screen.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/anime/anime_scrollable_list.dart';
import 'package:azyx/Widgets/anime/main_carousale.dart';
import 'package:azyx/Widgets/common_cards.dart';
import 'package:azyx/Widgets/header.dart';
import 'package:azyx/utils/Functions/multiplier_extension.dart';
import 'package:azyx/utils/functions.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';

final KitsuService kitsuService = Get.find<KitsuService>();

class KitsuService extends GetxController
    implements BaseService, OnlineService {
  static const String _apiBase = 'https://kitsu.io/api/edge';
  static const String _oauthUrl = 'https://kitsu.io/api/oauth/token';

  RxList<Media> spotlight = RxList();
  RxList<Media> popular = RxList();
  RxList<Media> trending = RxList();
  RxList<Media> topUpcoming = RxList();
  RxList<Media> spotlightM = RxList();
  RxList<Media> popularM = RxList();
  RxList<Media> trendingM = RxList();
  RxList<Media> topUpcomingM = RxList();

  @override
  Rx<UserMedia> currentMedia = UserMedia().obs;
  @override
  RxBool isLoggedIn = false.obs;
  @override
  Rx<User> userData = User().obs;
  @override
  RxList<UserMedia> userAnimeList = RxList();
  @override
  RxList<UserMedia> userMangaList = RxList();

  final Map<String, String> _animeEntryIds = {};
  final Map<String, String> _mangaEntryIds = {};

  Map<String, String> _headers({String? token}) {
    final activeToken = token ?? AuthKeys.kitsuAuthToken.get<String>('');
    return {
      'Accept': 'application/vnd.api+json',
      'Content-Type': 'application/vnd.api+json',
      if (activeToken.isNotEmpty) 'Authorization': 'Bearer $activeToken',
    };
  }

  @override
  Future<void> autoLogin() async {
    try {
      final token = AuthKeys.kitsuAuthToken.get<String>('');
      final refreshToken = AuthKeys.kitsuRefreshToken.get<String>('');
      if (token.isNotEmpty) {
        final ok = await fetchUserInfo(token: token);
        if (ok) return;
      }
      if (refreshToken.isNotEmpty) {
        await _refreshAccessToken(refreshToken);
      }
    } catch (e) {
      log('Kitsu autoLogin failed: $e');
    }
  }

  Future<bool> _refreshAccessToken(String refreshToken) async {
    try {
      final response = await http.post(
        Uri.parse(_oauthUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'grant_type': 'refresh_token',
          'refresh_token': refreshToken,
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final newToken = data['access_token']?.toString() ?? '';
        final newRefresh = data['refresh_token']?.toString() ?? refreshToken;
        if (newToken.isNotEmpty) {
          AuthKeys.kitsuAuthToken.set(newToken);
          AuthKeys.kitsuRefreshToken.set(newRefresh);
          return await fetchUserInfo(token: newToken);
        }
      }
    } catch (e) {
      log('Kitsu token refresh failed: $e');
    }
    return false;
  }

  Future<bool> loginWithCredentials(String username, String password) async {
    try {
      final response = await http.post(
        Uri.parse(_oauthUrl),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'grant_type': 'password',
          'username': username.trim(),
          'password': password,
        },
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final accessToken = data['access_token']?.toString() ?? '';
        final refreshToken = data['refresh_token']?.toString() ?? '';
        if (accessToken.isNotEmpty) {
          AuthKeys.kitsuAuthToken.set(accessToken);
          AuthKeys.kitsuRefreshToken.set(refreshToken);
          final ok = await fetchUserInfo(token: accessToken);
          if (ok) {
            azyxSnackBar('Logged in to Kitsu as ${userData.value.name}');
            return true;
          }
        }
      }
      azyxSnackBar('Invalid Kitsu email/username or password');
    } catch (e) {
      log('Kitsu login error: $e');
      azyxSnackBar('Failed to connect to Kitsu');
    }
    return false;
  }

  @override
  Future<void> login() async {
    final ctx = Get.context;
    if (ctx == null) return;
    final userCtrl = TextEditingController();
    final passCtrl = TextEditingController();
    final isSubmitting = false.obs;
    final obscure = true.obs;

    await Get.dialog<void>(
      AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22)),
        title: const Text(
          'Sign in to Kitsu',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: SizedBox(
          width: 360,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: userCtrl,
                decoration: InputDecoration(
                  labelText: 'Email or Username',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Obx(
                () => TextField(
                  controller: passCtrl,
                  obscureText: obscure.value,
                  decoration: InputDecoration(
                    labelText: 'Password',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    suffixIcon: IconButton(
                      onPressed: () => obscure.value = !obscure.value,
                      icon: Icon(
                        obscure.value
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Get.back<void>(),
            child: const Text('Cancel'),
          ),
          Obx(
            () => FilledButton(
              onPressed: isSubmitting.value
                  ? null
                  : () async {
                      if (userCtrl.text.trim().isEmpty ||
                          passCtrl.text.isEmpty) {
                        azyxSnackBar('Enter your Kitsu credentials');
                        return;
                      }
                      isSubmitting.value = true;
                      final ok = await loginWithCredentials(
                        userCtrl.text,
                        passCtrl.text,
                      );
                      isSubmitting.value = false;
                      if (ok && (Get.isDialogOpen ?? false)) {
                        Get.back<void>();
                      }
                    },
              child: isSubmitting.value
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Sign in'),
            ),
          ),
        ],
      ),
    );
    userCtrl.dispose();
    passCtrl.dispose();
  }

  @override
  Future<void> logout() async {
    AuthKeys.kitsuAuthToken.set('');
    AuthKeys.kitsuRefreshToken.set('');
    userData.value = User();
    isLoggedIn.value = false;
    userAnimeList.clear();
    userMangaList.clear();
    _animeEntryIds.clear();
    _mangaEntryIds.clear();
  }

  Future<bool> fetchUserInfo({String? token}) async {
    try {
      final activeToken = token ?? AuthKeys.kitsuAuthToken.get<String>('');
      if (activeToken.isEmpty) return false;
      final response = await http.get(
        Uri.parse('$_apiBase/users?filter[self]=true'),
        headers: _headers(token: activeToken),
      );
      if (response.statusCode == 200) {
        final json = jsonDecode(response.body) as Map<String, dynamic>;
        final data = json['data'] as List<dynamic>? ?? [];
        if (data.isNotEmpty) {
          final userObj = data.first as Map<String, dynamic>;
          final attrs = userObj['attributes'] as Map<String, dynamic>? ?? {};
          final avatarMap = attrs['avatar'] as Map<String, dynamic>?;
          userData.value = User(
            id: int.tryParse(userObj['id']?.toString() ?? ''),
            name: attrs['name']?.toString() ?? attrs['slug']?.toString(),
            avatar:
                avatarMap?['large']?.toString() ??
                avatarMap?['medium']?.toString() ??
                avatarMap?['original']?.toString(),
          );
          isLoggedIn.value = true;
          await Future.wait([fetchUserAnimeList(), fetchUserMangaList()]);
          return true;
        }
      }
    } catch (e) {
      log('Kitsu fetchUserInfo error: $e');
    }
    return false;
  }

  Media _parseKitsuMedia(Map<String, dynamic> item, {required bool isManga}) {
    final attrs = item['attributes'] as Map<String, dynamic>? ?? {};
    final titles = attrs['titles'] as Map<String, dynamic>? ?? {};
    final poster = attrs['posterImage'] as Map<String, dynamic>?;
    final cover = attrs['coverImage'] as Map<String, dynamic>?;
    final rawScore = double.tryParse(attrs['averageRating']?.toString() ?? '');
    final formattedRating = rawScore != null
        ? (rawScore / 10).toStringAsFixed(1)
        : '0.0';
    final title =
        titles['en']?.toString() ??
        titles['en_jp']?.toString() ??
        attrs['canonicalTitle']?.toString() ??
        'Unknown';
    final posterUrl =
        poster?['large']?.toString() ??
        poster?['medium']?.toString() ??
        poster?['original']?.toString() ??
        '';
    final bannerUrl =
        cover?['large']?.toString() ??
        cover?['original']?.toString() ??
        posterUrl;

    return Media(
      id: item['id']?.toString(),
      title: title,
      image: posterUrl,
      bannerImage: bannerUrl,
      description: attrs['synopsis']?.toString() ?? '',
      rating: formattedRating,
      status: _mapKitsuStatusToDisplay(attrs['status']?.toString()),
      type: attrs['subtype']?.toString().toUpperCase(),
      episodes: isManga
          ? (attrs['chapterCount'] as num?)?.toInt()
          : (attrs['episodeCount'] as num?)?.toInt(),
      servicesType: ServicesType.kitsu,
    );
  }

  String _mapKitsuStatusToDisplay(String? raw) {
    switch (raw?.toLowerCase()) {
      case 'current':
        return 'RELEASING';
      case 'finished':
        return 'FINISHED';
      case 'upcoming':
      case 'unreleased':
        return 'NOT_YET_RELEASED';
      default:
        return raw?.toUpperCase() ?? 'UNKNOWN';
    }
  }

  Future<List<Media>> _fetchList(
    String path, {
    required bool isManga,
  }) async {
    try {
      final response = await http.get(
        Uri.parse('$_apiBase/$path'),
        headers: _headers(token: ''),
      );
      if (response.statusCode != 200) return [];
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final items = json['data'] as List<dynamic>? ?? [];
      return items
          .whereType<Map<String, dynamic>>()
          .where((item) {
            final attrs = item['attributes'] as Map<String, dynamic>? ?? {};
            return attrs['nsfw'] != true;
          })
          .map((item) => _parseKitsuMedia(item, isManga: isManga))
          .toList();
    } catch (e) {
      log('Kitsu _fetchList($path) error: $e');
      return [];
    }
  }

  @override
  Future<void> fetchhomeData() async {
    try {
      final results = await Future.wait([
        _fetchList('trending/anime?limit=15', isManga: false),
        _fetchList(
          'anime?sort=-userCount&filter[subtype]=TV&page[limit]=15',
          isManga: false,
        ),
        _fetchList(
          'anime?sort=-averageRating&filter[status]=current&page[limit]=15',
          isManga: false,
        ),
        _fetchList(
          'anime?filter[status]=upcoming&sort=-userCount&page[limit]=15',
          isManga: false,
        ),
        _fetchList('trending/manga?limit=15', isManga: true),
        _fetchList('manga?sort=-userCount&page[limit]=15', isManga: true),
        _fetchList(
          'manga?sort=-averageRating&filter[status]=current&page[limit]=15',
          isManga: true,
        ),
        _fetchList(
          'manga?filter[status]=finished&sort=-userCount&page[limit]=15',
          isManga: true,
        ),
      ]);
      spotlight.value = results[0];
      popular.value = results[1];
      trending.value = results[2];
      topUpcoming.value = results[3];
      spotlightM.value = results[4];
      popularM.value = results[5];
      trendingM.value = results[6];
      topUpcomingM.value = results[7];
    } catch (e) {
      log('Kitsu fetchhomeData error: $e');
    }
  }

  @override
  Future<AnilistMediaData> fetchDetails(FetchDetailsParams params) async {
    try {
      final kind = params.isManga ? 'manga' : 'anime';
      final response = await http.get(
        Uri.parse(
          '$_apiBase/$kind/${params.id}?include=categories,mediaRelationships.destination',
        ),
        headers: _headers(token: ''),
      );
      if (response.statusCode != 200) return AnilistMediaData();
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final item = json['data'] as Map<String, dynamic>? ?? {};
      final attrs = item['attributes'] as Map<String, dynamic>? ?? {};
      final titles = attrs['titles'] as Map<String, dynamic>? ?? {};
      final poster = attrs['posterImage'] as Map<String, dynamic>?;
      final cover = attrs['coverImage'] as Map<String, dynamic>?;
      final included = (json['included'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();

      final genres = <String>[];
      final relations = <AnilistMediaData>[];
      final destMap = <String, Map<String, dynamic>>{};

      for (final inc in included) {
        final incType = inc['type']?.toString();
        final incId = inc['id']?.toString() ?? '';
        final incAttrs = inc['attributes'] as Map<String, dynamic>? ?? {};
        if (incType == 'categories') {
          final catTitle = incAttrs['title']?.toString();
          if (catTitle != null && catTitle.isNotEmpty) {
            genres.add(catTitle);
          }
        } else if (incType == 'anime' || incType == 'manga') {
          destMap['${incType}_$incId'] = inc;
        }
      }

      for (final entry in destMap.entries) {
        final inc = entry.value;
        final incAttrs = inc['attributes'] as Map<String, dynamic>? ?? {};
        final incTitles = incAttrs['titles'] as Map<String, dynamic>? ?? {};
        final incPoster = incAttrs['posterImage'] as Map<String, dynamic>?;
        final incType = inc['type']?.toString();
        relations.add(
          AnilistMediaData(
            id: inc['id']?.toString() ?? '',
            title:
                incTitles['en']?.toString() ??
                incTitles['en_jp']?.toString() ??
                incAttrs['canonicalTitle']?.toString() ??
                'Unknown',
            image:
                incPoster?['large']?.toString() ??
                incPoster?['medium']?.toString() ??
                '',
            type: incType?.toUpperCase() ?? '',
            episodes: (incAttrs['episodeCount'] as num?)?.toInt() ?? 0,
          ),
        );
      }

      final rawScore = double.tryParse(
        attrs['averageRating']?.toString() ?? '',
      );
      final rating = rawScore != null
          ? (rawScore / 10).toStringAsFixed(1)
          : '0.0';
      final startDate = attrs['startDate']?.toString() ?? '';
      final endDate = attrs['endDate']?.toString() ?? '';

      return AnilistMediaData(
        id: item['id']?.toString() ?? '',
        title:
            titles['en']?.toString() ??
            titles['en_jp']?.toString() ??
            attrs['canonicalTitle']?.toString() ??
            'Unknown',
        titleRomaji: titles['en_jp']?.toString(),
        titleNative: titles['ja_jp']?.toString(),
        image:
            poster?['large']?.toString() ??
            poster?['medium']?.toString() ??
            '',
        coverImage:
            cover?['large']?.toString() ??
            cover?['original']?.toString() ??
            poster?['large']?.toString() ??
            '',
        bannerImage:
            cover?['large']?.toString() ??
            cover?['original']?.toString() ??
            poster?['large']?.toString() ??
            '',
        description: attrs['synopsis']?.toString() ?? '',
        status: _mapKitsuStatusToDisplay(attrs['status']?.toString()),
        type: attrs['subtype']?.toString().toUpperCase(),
        episodes: params.isManga
            ? (attrs['chapterCount'] as num?)?.toInt() ?? 0
            : (attrs['episodeCount'] as num?)?.toInt() ?? 0,
        rating: rating,
        startDate: startDate.isNotEmpty ? startDate : null,
        endDate: endDate.isNotEmpty ? endDate : null,
        popularity: (attrs['userCount'] as num?)?.toInt() ?? 0,
        favourites: (attrs['favoritesCount'] as num?)?.toInt() ?? 0,
        genres: genres,
        relations: relations,
        servicesType: ServicesType.kitsu,
      );
    } catch (e) {
      log('Kitsu fetchDetails error: $e');
      return AnilistMediaData();
    }
  }

  @override
  Future<List<Media>> fetchsearchData(SearchParams query) async {
    try {
      final kind = query.isManga ? 'manga' : 'anime';
      final statusFilter = query.filters?['status']?.toString();
      final params = <String, String>{
        'page[limit]': '20',
        if (query.query.trim().isNotEmpty) 'filter[text]': query.query.trim(),
        if (statusFilter != null && statusFilter.isNotEmpty)
          'filter[status]': _mapAniListStatusToKitsuMediaStatus(statusFilter),
      };
      final uri = Uri.parse('$_apiBase/$kind').replace(queryParameters: params);
      final response = await http.get(uri, headers: _headers(token: ''));
      if (response.statusCode != 200) return [];
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final items = json['data'] as List<dynamic>? ?? [];
      return items
          .whereType<Map<String, dynamic>>()
          .map((item) => _parseKitsuMedia(item, isManga: query.isManga))
          .toList();
    } catch (e) {
      log('Kitsu fetchsearchData error: $e');
      return [];
    }
  }

  String _mapAniListStatusToKitsuMediaStatus(String status) {
    switch (status.toUpperCase()) {
      case 'RELEASING':
        return 'current';
      case 'FINISHED':
        return 'finished';
      case 'NOT_YET_RELEASED':
        return 'upcoming';
      default:
        return status.toLowerCase();
    }
  }

  String _mapToKitsuEntryStatus(String? status) {
    switch (status?.toUpperCase()) {
      case 'CURRENT':
      case 'WATCHING':
      case 'READING':
        return 'current';
      case 'PLANNING':
      case 'PLAN_TO_WATCH':
      case 'PLAN_TO_READ':
        return 'planned';
      case 'COMPLETED':
        return 'completed';
      case 'PAUSED':
      case 'ON_HOLD':
        return 'on_hold';
      case 'DROPPED':
        return 'dropped';
      default:
        return 'current';
    }
  }

  String _mapKitsuEntryStatusToAzyx(String? status) {
    switch (status?.toLowerCase()) {
      case 'current':
        return 'CURRENT';
      case 'planned':
        return 'PLANNING';
      case 'completed':
        return 'COMPLETED';
      case 'on_hold':
        return 'PAUSED';
      case 'dropped':
        return 'DROPPED';
      default:
        return 'CURRENT';
    }
  }

  Future<void> fetchUserAnimeList() async {
    await _fetchUserLibrary(isAnime: true);
  }

  Future<void> fetchUserMangaList() async {
    await _fetchUserLibrary(isAnime: false);
  }

  Future<void> _fetchUserLibrary({required bool isAnime}) async {
    final uid = userData.value.id;
    if (uid == null) return;
    try {
      final kind = isAnime ? 'anime' : 'manga';
      final response = await http.get(
        Uri.parse(
          '$_apiBase/library-entries?filter[userId]=$uid&filter[kind]=$kind&include=$kind&page[limit]=500&sort=-updatedAt',
        ),
        headers: _headers(),
      );
      if (response.statusCode != 200) return;
      final json = jsonDecode(response.body) as Map<String, dynamic>;
      final entries = (json['data'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();
      final included = (json['included'] as List<dynamic>? ?? [])
          .whereType<Map<String, dynamic>>()
          .toList();
      final mediaMap = <String, Map<String, dynamic>>{};
      for (final inc in included) {
        if (inc['id'] != null) {
          mediaMap[inc['id'].toString()] = inc;
        }
      }

      final parsed = <UserMedia>[];
      final idMap = isAnime ? _animeEntryIds : _mangaEntryIds;
      idMap.clear();

      for (final entry in entries) {
        final entryId = entry['id']?.toString() ?? '';
        final attrs = entry['attributes'] as Map<String, dynamic>? ?? {};
        final relMediaId =
            entry['relationships']?[kind]?['data']?['id']?.toString() ?? '';
        final mediaObj = mediaMap[relMediaId];
        if (relMediaId.isEmpty || mediaObj == null) continue;
        idMap[relMediaId] = entryId;

        final mediaAttrs =
            mediaObj['attributes'] as Map<String, dynamic>? ?? {};
        final titles = mediaAttrs['titles'] as Map<String, dynamic>? ?? {};
        final poster = mediaAttrs['posterImage'] as Map<String, dynamic>?;
        final ratingTwenty = (attrs['ratingTwenty'] as num?)?.toInt();

        parsed.add(
          UserMedia(
            id: relMediaId,
            title:
                titles['en']?.toString() ??
                titles['en_jp']?.toString() ??
                mediaAttrs['canonicalTitle']?.toString() ??
                'Unknown',
            image:
                poster?['large']?.toString() ??
                poster?['medium']?.toString() ??
                '',
            status: _mapKitsuEntryStatusToAzyx(attrs['status']?.toString()),
            progress: (attrs['progress'] as num?)?.toInt() ?? 0,
            episodes: isAnime
                ? (mediaAttrs['episodeCount'] as num?)?.toInt()
                : (mediaAttrs['chapterCount'] as num?)?.toInt(),
            score: ratingTwenty != null ? ratingTwenty / 2.0 : null,
            type: mediaAttrs['subtype']?.toString().toUpperCase(),
          ),
        );
      }

      if (isAnime) {
        userAnimeList.value = parsed;
      } else {
        userMangaList.value = parsed;
      }
    } catch (e) {
      log('Kitsu _fetchUserLibrary($isAnime) error: $e');
    }
  }

  @override
  Future<void> updateEntry(UserMedia params, {required bool isAnime}) async {
    final uid = userData.value.id;
    final mediaId = params.id;
    if (uid == null || mediaId == null || mediaId.isEmpty) {
      azyxSnackBar('Sign in to Kitsu to track this');
      return;
    }
    try {
      final kind = isAnime ? 'anime' : 'manga';
      final idMap = isAnime ? _animeEntryIds : _mangaEntryIds;
      final existingEntryId = idMap[mediaId];
      final kitsuStatus = _mapToKitsuEntryStatus(params.status);
      final ratingTwenty = (params.score != null && params.score! > 0)
          ? (params.score! * 2).clamp(2, 20)
          : null;

      final attrs = <String, dynamic>{
        'status': kitsuStatus,
        if (params.progress != null) 'progress': params.progress,
        if (ratingTwenty != null) 'ratingTwenty': ratingTwenty,
      };

      final http.Response res;
      if (existingEntryId != null && existingEntryId.isNotEmpty) {
        res = await http.patch(
          Uri.parse('$_apiBase/library-entries/$existingEntryId'),
          headers: _headers(),
          body: jsonEncode({
            'data': {
              'id': existingEntryId,
              'type': 'libraryEntries',
              'attributes': attrs,
            },
          }),
        );
      } else {
        res = await http.post(
          Uri.parse('$_apiBase/library-entries'),
          headers: _headers(),
          body: jsonEncode({
            'data': {
              'type': 'libraryEntries',
              'attributes': attrs,
              'relationships': {
                'user': {
                  'data': {'type': 'users', 'id': uid.toString()},
                },
                kind: {
                  'data': {'type': kind, 'id': mediaId},
                },
              },
            },
          }),
        );
      }

      if (res.statusCode == 200 || res.statusCode == 201) {
        azyxSnackBar(
          '${isAnime ? 'Anime' : 'Manga'} tracked successfully on Kitsu!',
        );
        currentMedia.update((val) {
          val?.progress = params.progress;
          val?.status = _mapKitsuEntryStatusToAzyx(kitsuStatus);
          val?.score = params.score;
        });
        if (isAnime) {
          await fetchUserAnimeList();
        } else {
          await fetchUserMangaList();
        }
      } else {
        log('Kitsu updateEntry error: ${res.statusCode} ${res.body}');
        azyxSnackBar('Failed to update Kitsu entry');
      }
    } catch (e) {
      log('Kitsu updateEntry error: $e');
    }
  }

  @override
  Future<void> deleteEntry(String mediaId, {required bool isAnime}) async {
    try {
      final idMap = isAnime ? _animeEntryIds : _mangaEntryIds;
      final entryId = idMap[mediaId] ?? mediaId;
      final res = await http.delete(
        Uri.parse('$_apiBase/library-entries/$entryId'),
        headers: _headers(),
      );
      if (res.statusCode == 204 || res.statusCode == 200) {
        azyxSnackBar(
          '${isAnime ? 'Anime' : 'Manga'} removed from Kitsu list',
        );
        currentMedia.value = UserMedia();
        if (isAnime) {
          await fetchUserAnimeList();
        } else {
          await fetchUserMangaList();
        }
      } else {
        azyxSnackBar('Failed to remove entry from Kitsu');
      }
    } catch (e) {
      log('Kitsu deleteEntry error: $e');
    }
  }

  @override
  Future<void> refresh() async {
    await Future.wait([
      fetchhomeData(),
      fetchUserAnimeList(),
      fetchUserMangaList(),
    ]);
  }

  @override
  Rx<Widget> homeWidgets(BuildContext context) => CustomScrollView(
    physics: const BouncingScrollPhysics(),
    slivers: [
      const SliverToBoxAdapter(child: Header()),
      AiSuggestionsCard(userData: userData),
      UserListsCard(userData: userData),
      CalenderCard(userData: userData),
      const RecentlyWatchedCard(),
      const RecentlyReadCard(),
      SliverToBoxAdapter(
        child: Obx(() {
          return Padding(
            padding: const EdgeInsets.all(10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (userAnimeList.currentlyWatching.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AnimeScrollableList(
                      varient: CarousaleVarient.userList,
                      isManga: false,
                      animeList: userAnimeList.currentlyWatching,
                      title: 'Currently Watching',
                    ),
                  ),
                if (userMangaList.currentlyReading.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AnimeScrollableList(
                      varient: CarousaleVarient.userList,
                      isManga: true,
                      animeList: userMangaList.currentlyReading,
                      title: 'Currently Reading',
                    ),
                  ),
                topUpcoming.isEmpty
                    ? const Center(child: LoadingIndicatorM3E())
                    : AnimeScrollableList(
                        animeList: topUpcoming,
                        isManga: false,
                        title: 'Upcoming Animes',
                      ),
                trendingM.isEmpty
                    ? const Center(child: LoadingIndicatorM3E())
                    : AnimeScrollableList(
                        animeList: trendingM,
                        isManga: true,
                        title: 'Trending Manga',
                      ),
                100.height,
              ],
            ),
          );
        }),
      ),
    ],
  ).obs;

  @override
  Rx<Widget> animeWidgets(BuildContext context) {
    return Obx(
      () =>
          spotlight.isEmpty ||
              popular.isEmpty ||
              trending.isEmpty ||
              topUpcoming.isEmpty
          ? Container(
              alignment: Alignment.center,
              height: Get.height * 0.8,
              child: const LoadingIndicatorM3E(),
            )
          : SingleChildScrollView(
              child: ListView(
                physics: const BouncingScrollPhysics(),
                shrinkWrap: true,
                children: [
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: buildSearchButton(
                      context,
                      () => Get.to(() => const SearchScreen(isManga: false)),
                      'anime',
                    ),
                  ),
                  const SizedBox(height: 10),
                  MainCarousale(isManga: false, data: spotlight),
                  const SizedBox(height: 20),
                  if (userAnimeList.currentlyWatching.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(10),
                      child: AnimeScrollableList(
                        varient: CarousaleVarient.userList,
                        isManga: false,
                        animeList: userAnimeList.currentlyWatching,
                        title: 'Your list',
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: AnimeScrollableList(
                      animeList: popular,
                      isManga: false,
                      title: 'Popular Animes',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: AnimeScrollableList(
                      animeList: topUpcoming,
                      isManga: false,
                      title: 'TopUpcoming Animes',
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: AnimeScrollableList(
                      animeList: trending,
                      isManga: false,
                      title: 'Trending Animes',
                    ),
                  ),
                ],
              ),
            ),
    ).obs;
  }

  @override
  Rx<Widget> mangaWidgets(BuildContext context) => Obx(
    () =>
        spotlightM.isEmpty ||
            popularM.isEmpty ||
            trendingM.isEmpty ||
            topUpcomingM.isEmpty
        ? Container(
            alignment: Alignment.center,
            height: Get.height * 0.8,
            child: const LoadingIndicatorM3E(),
          )
        : SingleChildScrollView(
            child: ListView(
              padding: const EdgeInsets.all(10),
              physics: const BouncingScrollPhysics(),
              shrinkWrap: true,
              children: [
                buildSearchButton(context, () {
                  Get.to(() => const SearchScreen(isManga: true));
                }, 'manga'),
                const SizedBox(height: 10),
                MainCarousale(isManga: true, data: spotlightM),
                const SizedBox(height: 20),
                if (userMangaList.currentlyReading.isNotEmpty) ...[
                  AnimeScrollableList(
                    varient: CarousaleVarient.userList,
                    isManga: true,
                    animeList: userMangaList.currentlyReading,
                    title: 'Your list',
                  ),
                  const SizedBox(height: 10),
                ],
                AnimeScrollableList(
                  animeList: popularM,
                  isManga: true,
                  title: 'Popular Manga',
                ),
                const SizedBox(height: 10),
                AnimeScrollableList(
                  animeList: topUpcomingM,
                  isManga: true,
                  title: 'Completed Manga',
                ),
                const SizedBox(height: 10),
                AnimeScrollableList(
                  animeList: trendingM,
                  isManga: true,
                  title: 'Trending Manga',
                ),
              ],
            ),
          ),
  ).obs;
}
