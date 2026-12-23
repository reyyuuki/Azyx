import 'package:azyx/Controllers/anilist_auth.dart';
import 'package:azyx/Controllers/services/kitsu_service.dart';
import 'package:azyx/Controllers/services/mal_service.dart';
import 'package:azyx/Controllers/services/models/base_service.dart';
import 'package:azyx/Controllers/services/models/online_service.dart';
import 'package:azyx/Controllers/services/simkl_service.dart';
import 'package:azyx/Controllers/services/community_service.dart';
import 'package:azyx/Database/keys/data_keys.dart';
import 'package:azyx/Database/kv_helper.dart';
import 'package:azyx/Models/anilist_user_data.dart';
import 'package:azyx/Models/media.dart';
import 'package:azyx/Database/isar_models/anime_details_data.dart';
import 'package:azyx/Models/params.dart';
import 'package:azyx/Models/user_media.dart';
import 'package:flutter/widgets.dart';
import 'package:get/get.dart';
enum ServicesType { anilist, mal, simkl, kitsu }
final serviceHandler = Get.find<ServiceHandler>();
class ServiceHandler extends GetxController {
  final serviceType = ServicesType.mal.obs;
  final anilistService = Get.find<AnilistService>();
  final malService = Get.find<MalService>();
  final simklService = Get.find<SimklService>();
  final kitsuService = Get.find<KitsuService>();
  BaseService get service {
    switch (serviceType.value) {
      case ServicesType.anilist:
        return anilistService;
      case ServicesType.mal:
        return malService;
      case ServicesType.simkl:
        return simklService;
      case ServicesType.kitsu:
        return kitsuService;
    }
  }
  OnlineService get onlineService {
    switch (serviceType.value) {
      case ServicesType.anilist:
        return anilistService;
      case ServicesType.mal:
        return malService;
      case ServicesType.simkl:
        return simklService;
      case ServicesType.kitsu:
        return kitsuService;
    }
  }
  Rx<User> get userData => onlineService.userData;
  RxList<UserMedia> get userAnimeList => onlineService.userAnimeList;
  RxList<UserMedia> get userMangaList => onlineService.userMangaList;
  Rx<UserMedia> get currentMedia => onlineService.currentMedia;
  RxBool get isLoggedIn => onlineService.isLoggedIn;
  Future<void> login() => onlineService.login();
  Future<void> logout() => onlineService.logout();
  Future<void> autoLogin() => Future.wait([
    malService.autoLogin(),
    anilistService.autoLogin(),
    simklService.autoLogin(),
    kitsuService.autoLogin(),
  ]);
  @override
  Future<void> refresh() => onlineService.refresh();
  Future<void> updateListEntry(
    UserMedia params, {
    required bool isAnime,
    String? syncId,
  }) async => await onlineService.updateEntry(params, isAnime: isAnime);
  Future<bool> toggleFavourite(int mediaId, {bool isManga = false}) =>
      anilistService.toggleFavourite(mediaId, isManga: isManga);
  Future<bool> deleteMediaListEntry(int entryId) =>
      anilistService.deleteMediaListEntry(entryId);
  Rx<Widget> animeWidgets(BuildContext context) =>
      service.animeWidgets(context);
  Rx<Widget> mangaWidgets(BuildContext context) =>
      service.mangaWidgets(context);
  Rx<Widget> homeWidgets(BuildContext context) => service.homeWidgets(context);
  @override
  void onInit() {
    super.onInit();
    Future.microtask(_initServices);
  }
  Future<void> _initServices() async {
    try {
      final rawIdx = AuthKeys.serviceType.get<int>(0);
      final safeIdx = rawIdx.clamp(0, ServicesType.values.length - 1);
      serviceType.value = ServicesType.values[safeIdx];
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (Get.isRegistered<CommunityService>()) {
          Get.find<CommunityService>().fetchAll();
        }
      });
      await fetchHomePage();
      await autoLogin();
    } catch (e, st) {
      debugPrint('ServiceHandler _initServices error: $e\n$st');
    }
  }
  Future<void> fetchHomePage() => service.fetchhomeData();
  Future<AnilistMediaData> fetchAnimeDetails(FetchDetailsParams params) async {
    return service.fetchDetails(params);
  }
  Future<List<Media>?> search(SearchParams params) async =>
      service.fetchsearchData(params);
  void changeService(ServicesType type) {
    AuthKeys.serviceType.set(type.index);
    serviceType.value = type;
    fetchHomePage();
    if (onlineService.isLoggedIn.value) {
      onlineService.refresh();
    }
  }
}
