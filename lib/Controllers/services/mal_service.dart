import 'dart:convert';
import 'dart:developer';
import 'dart:math' as show;
import 'package:azyx/Controllers/anilist_auth.dart';
import 'package:azyx/Controllers/services/models/base_service.dart';
import 'package:azyx/Controllers/services/models/online_service.dart';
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
import 'package:azyx/utils/utils.dart';
import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' hide MediaType;
import 'package:azyx/utils/oauth_helper.dart';
import 'package:loading_indicator_m3e/loading_indicator_m3e.dart';
final MalService malService = Get.find<MalService>();
class MalService extends GetxController implements BaseService, OnlineService {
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
  Future<void> autoLogin() async {
    try {
      final token = AuthKeys.malAuthToken.get<String>('');
      final refreshToken = AuthKeys.malRefreshToken.get<String>('');
      if (token.isNotEmpty) {
        final isValid = await _validateToken(token);
        if (isValid) {
          log(
            "Auto-login successful with existing token. $token /// $refreshToken",
          );
          await fetchUserInfo(token: token);
          return;
        }
      }
      if (refreshToken.isNotEmpty) {
        await _refreshTokenWithMAL(refreshToken);
      } else {
        log("No valid tokens found. User needs to log in again.");
      }
    } catch (e) {
      log("Auto-login failed: $e");
    }
  }
  Future<bool> _validateToken(String token) async {
    try {
      final response = await get(
        Uri.parse('https://api.myanimelist.net/v2/users/@me'),
        headers: {'Authorization': 'Bearer $token'},
      );
      return response.statusCode == 200;
    } catch (e) {
      log("Token validation failed: $e");
      return false;
    }
  }
  Future<void> _refreshTokenWithMAL(String refreshToken) async {
    final clientId = dotenv.env['MAL_CLIENT_ID'] ?? '';
    final clientSecret = dotenv.env['MAL_CLIENT_SECRET'] ?? '';
    final response = await post(
      Uri.parse('https://myanimelist.net/v1/oauth2/token'),
      headers: {'Content-Type': 'application/x-www-form-urlencoded'},
      body: {
        'grant_type': 'refresh_token',
        'client_id': clientId,
        'client_secret': clientSecret,
        'refresh_token': refreshToken,
      },
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final newToken = data['access_token'];
      final newRefreshToken = data['refresh_token'];
      AuthKeys.malAuthToken.set(newToken);
      if (newRefreshToken != null) {
        AuthKeys.malRefreshToken.set(newRefreshToken);
      }
      log("Token refreshed successfully.");
      await fetchUserInfo(token: newToken);
    } else {
      throw Exception('Failed to refresh token: ${response.body}');
    }
  }
  @override
  Future<void> login() async {
    final context = Get.context;
    if (context == null) return;
    String clientId = dotenv.get("MAL_CLIENT_ID");
    String secret = dotenv.get("MAL_CLIENT_SECRET");
    final secureRandom = show.Random.secure();
    final codeVerifierBytes = List<int>.generate(
      96,
      (_) => secureRandom.nextInt(256),
    );
    final codeChallenge = base64UrlEncode(
      codeVerifierBytes,
    ).replaceAll('=', '').replaceAll('+', '-').replaceAll('/', '_');
    final url =
        'https://myanimelist.net/v1/oauth2/authorize?response_type=code&client_id=$clientId&code_challenge=$codeChallenge';

    try {
      final authCode = await OauthHelper.chooseBrowserAndAuthenticate(
        context: context,
        url: url,
        callbackUrlScheme: 'azyx',
        serviceName: 'MyAnimeList',
      );
      if (authCode != null) {
        final code = Uri.parse(authCode).queryParameters['code'];
        if (code != null) {
          await _exchangeCodeForTokenMAL(code, clientId, codeChallenge, secret);
        }
      }
    } catch (e) {
      log(e.toString());
    }
  }
  Future<void> _exchangeCodeForTokenMAL(
    String code,
    String clientId,
    String codeVerifier,
    String secret,
  ) async {
    final response = await post(
      Uri.parse('https://myanimelist.net/v1/oauth2/token'),
      body: {
        'client_id': clientId,
        'code': code,
        'client_secret': secret,
        'code_verifier': codeVerifier,
        'grant_type': 'authorization_code',
      },
    );
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final token = data['access_token'];
      final refreshToken = data['refresh_token'];
      AuthKeys.malAuthToken.set(token);
      if (refreshToken != null) {
        AuthKeys.malRefreshToken.set(refreshToken);
      }
      log("MAL Access token: $token");
      await fetchUserInfo();
      log("Login Succesfull!");
    } else {
      throw Exception(
        'Failed to exchange code for token: ${response.body}, ${response.statusCode}',
      );
    }
  }
  Future<dynamic> fetchMAL(
    String url, {
    bool auth = false,
    bool useAuthHeader = false,
    String? token,
  }) async {
    try {
      final clientId = dotenv.env['MAL_CLIENT_ID'];
      if (clientId == null || clientId.isEmpty) {
        throw Exception('MAL_CLIENT_ID is not set in .env file.');
      }
      final tokenn = token ?? AuthKeys.malAuthToken.get<String>('');
      final response = await get(
        Uri.parse(url),
        headers: useAuthHeader
            ? {'Authorization': 'Bearer $tokenn'}
            : {'X-MAL-CLIENT-ID': clientId},
      );
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (auth) {
          try {
            final rep = await get(
              Uri.parse('https://api.jikan.moe/v4/users/${data['name']}/full'),
            );
            if (rep.statusCode == 200) {
              final decoded = jsonDecode(rep.body);
              if (decoded is Map<String, dynamic>) {
                return decoded..['picture'] = data['picture'];
              }
            }
          } catch (e) {
            log('Error fetching Jikan profile stats: $e');
          }
          return {
            'data': {
              'mal_id': data['id'],
              'username': data['name'],
            },
            'picture': data['picture'],
          };
        }
        return data;
      } else {
        log('Failed to fetch data from $url: ${response.statusCode}');
        throw Exception(
          'Error: ${response.statusCode} - ${response.reasonPhrase}',
        );
      }
    } catch (e) {
      log('Error fetching data from API: $e', error: e);
      return [];
    }
  }
  static const field = "fields=mean,status,media_type,synopsis";
  Future<List<Media>> fetchDataFromApi(
    String url, {
    String? customFields,
  }) async {
    final newField = customFields ?? field;
    final data = await fetchMAL('$url&$newField') as Map<String, dynamic>;
    return (data['data'] as List<dynamic>)
        .map((e) => Media.fromMAL(e))
        .toList();
  }
  Future<String?> fetchBanner(int malId) async {
    final response = await get(
      Uri.parse('https://api.jikan.moe/v4/anime/$malId'),
    );
    if (response.statusCode == 200) {
      final data = jsonDecode(response.body);
      return data['data']['images']['jpg']['large_image_url'];
    }
    return null;
  }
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
                        title: "Currently Watching",
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: AnimeScrollableList(
                      animeList: popular,
                      isManga: false,
                      title: "Popular Animes",
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: AnimeScrollableList(
                      animeList: topUpcoming,
                      isManga: false,
                      title: "TopUpcoming Animes",
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: AnimeScrollableList(
                      animeList: trending,
                      isManga: false,
                      title: "Completed Animes",
                    ),
                  ),
                ],
              ),
            ),
    ).obs;
  }
  @override
  Future<AnilistMediaData> fetchDetails(FetchDetailsParams params) async {
    try {
      final animeData = await fetchWithToken(
        'https://api.myanimelist.net/v2/${params.isManga ? 'manga' : 'anime'}/${params.id}',
      );
      return animeData;
    } catch (e) {
      return AnilistMediaData();
    }
  }
  @override
  Future<void> fetchhomeData() async {
    try {
      spotlight.value = await fetchDataFromApi(
        'https://api.myanimelist.net/v2/anime/ranking?ranking_type=airing&limit=15',
      );
      popular.value = await fetchDataFromApi(
        'https://api.myanimelist.net/v2/anime/ranking?ranking_type=bypopularity&limit=15',
      );
      trending.value = await fetchDataFromApi(
        'https://api.myanimelist.net/v2/anime/ranking?ranking_type=tv&limit=15',
      );
      topUpcoming.value = await fetchDataFromApi(
        'https://api.myanimelist.net/v2/anime/ranking?ranking_type=upcoming&limit=15',
      );
      spotlightM.value = await fetchDataFromApi(
        'https://api.myanimelist.net/v2/manga/ranking?ranking_type=all&limit=15',
      );
      popularM.value = await fetchDataFromApi(
        'https://api.myanimelist.net/v2/manga/ranking?ranking_type=manga&limit=15',
      );
      trendingM.value = await fetchDataFromApi(
        'https://api.myanimelist.net/v2/manga/ranking?ranking_type=manhwa&limit=15',
      );
      topUpcomingM.value = await fetchDataFromApi(
        'https://api.myanimelist.net/v2/manga/ranking?ranking_type=manhua&limit=15',
      );
    } catch (e) {
      log('Error fetching home page data: $e', error: e);
    }
  }
  Future<AnilistMediaData> fetchWithToken(String url) async {
    const newField =
        "fields=mean,status,media_type,synopsis,genres,type,num_episodes,num_chapters,start_date,end_date,source,rating,rank,popularity,favorites,statistics,recommendations,alternative_titles,studios,start_season,average_episode_duration,authors,pictures";
    final data = await fetchMAL('$url?$newField') as Map<String, dynamic>;
    return AnilistMediaData.fromMAL(data);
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
                      title: "Currently Watching",
                    ),
                  ),
                if (userMangaList.currentlyReading.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: AnimeScrollableList(
                      varient: CarousaleVarient.userList,
                      isManga: true,
                      animeList: userMangaList.currentlyReading,
                      title: "Currently Reading",
                    ),
                  ),
                topUpcoming.isEmpty
                    ? const Center(child: LoadingIndicatorM3E())
                    : AnimeScrollableList(
                        animeList: topUpcoming,
                        isManga: false,
                        title: "Upcoming Animes",
                      ),
                trendingM.isEmpty
                    ? const Center(child: LoadingIndicatorM3E())
                    : AnimeScrollableList(
                        animeList: trendingM,
                        isManga: true,
                        title: "Trending Manga",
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
  Future<void> logout() async {
    AuthKeys.malAuthToken.set('');
    AuthKeys.malRefreshToken.set('');
    userData.value = User();
    isLoggedIn.value = false;
    userAnimeList.clear();
    userMangaList.clear();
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
                    title: "Currently Reading",
                  ),
                  const SizedBox(height: 10),
                ],
                AnimeScrollableList(
                  animeList: popularM,
                  isManga: true,
                  title: "Popular Manga",
                ),
                const SizedBox(height: 10),
                AnimeScrollableList(
                  animeList: topUpcomingM,
                  isManga: true,
                  title: "TopUpcoming Manga",
                ),
                const SizedBox(height: 10),
                AnimeScrollableList(
                  animeList: trendingM,
                  isManga: true,
                  title: "Completed Manga",
                ),
              ],
            ),
          ),
  ).obs;
  @override
  Rx<User> userData = User().obs;
  @override
  Future<List<Media>> fetchsearchData(SearchParams query) {
    throw UnimplementedError();
  }
  @override
  Future<void> updateEntry(
    UserMedia params, {
    required bool isAnime,
    String? syncId,
  }) async {
    final listId = params.id;
    final score = params.score;
    final status = params.status;
    final progress = params.progress;
    final token = AuthKeys.malAuthToken.get<String>('');
    Utils.log(status ?? '');
    final url = Uri.parse(
      'https://api.myanimelist.net/v2/${isAnime ? 'anime' : 'manga'}/$listId/my_list_status',
    );
    final body = {
      if (status != null) 'status': status,
      if (score != null) 'score': score.toString(),
      if (progress != null && isAnime)
        'num_watched_episodes': progress.toString(),
      if (progress != null && !isAnime)
        'num_chapters_read': progress.toString(),
    };
    final req = await put(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
      body: body,
    );
    if (syncId != null) {
      await anilistAuthController.updateEntry(
        UserMedia(id: listId, score: score, status: status, progress: progress),
        isAnime: isAnime,
        syncId: syncId,
      );
    }
    if (req.statusCode == 200) {
      azyxSnackBar(
        "${isAnime ? 'Anime' : 'Manga'} Tracked to ${isAnime ? 'Episode' : 'Chapter'} $progress Successfully!",
      );
      currentMedia.update((val) {
        val?.progress = progress;
        val?.status = status;
        val?.score = score;
      });
      log('$isAnime: $body');
      if (isAnime) {
        fetchUserAnimeList();
      } else {
        fetchUserMangaList();
      }
    } else {
      log('Error: ${req.body}');
      log('$isAnime: $body');
    }
  }
  @override
  Future<void> deleteEntry(String listId, {bool isAnime = true}) async {
    final token = AuthKeys.malAuthToken.get<String>('');
    final url = Uri.parse(
      'https://api.myanimelist.net/v2/${isAnime ? 'anime' : 'manga'}/$listId/my_list_status',
    );
    final req = await delete(
      url,
      headers: {
        'Authorization': 'Bearer $token',
        'Content-Type': 'application/x-www-form-urlencoded',
      },
    );
    if (req.statusCode == 200) {
      azyxSnackBar(
        "${isAnime ? "Anime" : "Manga"} successfully deleted from your list!",
      );
      currentMedia.value = UserMedia();
      if (isAnime) {
        fetchUserAnimeList();
      } else {
        fetchUserMangaList();
      }
    } else {
      log('Error deleting entry: ${req.body}');
      azyxSnackBar(
        "Failed to delete ${isAnime ? "anime" : "manga"} from your list.",
      );
    }
  }
  @override
  RxList<UserMedia> userAnimeList = RxList();
  @override
  RxList<UserMedia> userMangaList = RxList();
  Future<void> fetchUserAnimeList() async {
    final data = await fetchMAL(
      'https://api.myanimelist.net/v2/users/@me/animelist?fields=num_episodes,mean,list_status&limit=1000&sort=list_updated_at&nsfw=1',
      auth: false,
      useAuthHeader: true,
    );
    userAnimeList.value = (data['data'] as List<dynamic>)
        .map((e) => UserMedia.fromMAL(e))
        .toList();
    log("animeList: ${data['data']}");
  }
  Future<void> fetchUserMangaList() async {
    final data = await fetchMAL(
      'https://api.myanimelist.net/v2/users/@me/mangalist?fields=num_chapters,mean,list_status&limit=1000&sort=list_updated_at&nsfw=1',
      auth: false,
      useAuthHeader: true,
    );
    log("mangaList: ${data['data']}");
    userMangaList.value = (data['data'] as List<dynamic>)
        .map((e) => UserMedia.fromMAL(e))
        .toList();
    log("animeList: ${data['data']}");
  }
  Future<void> fetchUserInfo({String? token}) async {
    final tokenn = token ?? AuthKeys.malAuthToken.get<String>('');
    final data = await fetchMAL(
      'https://api.myanimelist.net/v2/users/@me',
      auth: true,
      useAuthHeader: true,
      token: tokenn,
    );
    userData.value = User.fromMAL(data);
    log('user login: $data');
    isLoggedIn.value = true;
    Future.wait([fetchUserAnimeList(), fetchUserMangaList()]);
  }
  @override
  Future<void> refresh() async {
    Future.wait([fetchhomeData(), fetchUserAnimeList(), fetchUserMangaList()]);
  }
}
