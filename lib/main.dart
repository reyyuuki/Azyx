import 'package:azyx/Screens/Home/Desktop/desktop_sidebar.dart';
import 'dart:async';
import 'dart:io';
import 'package:app_links/app_links.dart';
import 'package:azyx/Controllers/anilist_add_to_list_controller.dart';
import 'package:azyx/Controllers/anilist_auth.dart';
import 'package:azyx/Controllers/anilist_data_controller.dart';
import 'package:azyx/Controllers/backup_controller.dart';
import 'package:azyx/Controllers/discord/discord_rpc.dart';
import 'package:azyx/Controllers/sync/gist_sync_controller.dart';
import 'package:azyx/Controllers/local_history_controller.dart';
import 'package:azyx/Controllers/offline_controller.dart';
import 'package:azyx/Controllers/services/kitsu_service.dart';
import 'package:azyx/Controllers/services/mal_service.dart';
import 'package:azyx/Controllers/services/community_service.dart';
import 'package:azyx/Controllers/services/service_handler.dart';
import 'package:azyx/Controllers/services/simkl_service.dart';
import 'package:azyx/Controllers/services/comments_backend_service.dart';
import 'package:azyx/Controllers/settings_controller.dart';
import 'package:azyx/Controllers/source/source_controller.dart';
import 'package:azyx/Controllers/ui_setting_controller.dart';
import 'package:azyx/Database/database.dart';
import 'package:azyx/Database/keys/data_keys.dart';
import 'package:azyx/Database/kv_helper.dart';
import 'package:azyx/Providers/theme_provider.dart';
import 'package:azyx/Screens/Anime/anime_screen.dart';
import 'package:azyx/Screens/Home/home_screen.dart';
import 'package:azyx/Screens/Library/library_screen.dart';
import 'package:azyx/Screens/Manga/manga_screen.dart';
import 'package:azyx/Widgets/AzyXWidgets/azyx_snack_bar.dart';
import 'package:azyx/Widgets/common/azyx_titlebar.dart';
import 'package:azyx/Widgets/common/custom_nav_bar.dart';
import 'package:azyx/firebase_options.dart';
import 'package:azyx/services/analytics_service.dart';
import 'package:azyx/services/fcm_service.dart';
import 'package:azyx/utils/deeplink.dart';
import 'package:azyx/utils/logger.dart';
import 'package:azyx/utils/register_protocol/register_protocol.dart';
import 'package:azyx/utils/update_notifier.dart';
import 'package:azyx/utils/utils.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:isar_community/isar.dart';
import 'package:media_kit/media_kit.dart';
import 'package:provider/provider.dart';

late Isar isar;

class MyCustomScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
    PointerDeviceKind.touch,
    PointerDeviceKind.mouse,
    PointerDeviceKind.trackpad,
    PointerDeviceKind.stylus,
  };

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    return child;
  }
}

List<String> _launchArgs = const [];

void main(List<String> args) async {
  _launchArgs = args;
  runZonedGuarded(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      await AzyxTitleBar.initialize();
      PaintingBinding.instance.imageCache.maximumSize = 250;
      PaintingBinding.instance.imageCache.maximumSizeBytes = 150 << 20;
      if (Platform.isAndroid) {
        await FlutterDisplayMode.setHighRefreshRate();
        try {
          final modes = await FlutterDisplayMode.supported;
          final valid = modes
              .where((m) =>
                  m != DisplayMode.auto &&
                  m.id != 0 &&
                  m.width != 0 &&
                  m.height != 0)
              .toList();
          if (valid.isNotEmpty) {
            valid.sort((a, b) => b.refreshRate.compareTo(a.refreshRate));
            await FlutterDisplayMode.setPreferredMode(valid.first);
          }
        } catch (_) {}
      }
      if (Platform.isAndroid || Platform.isIOS) {
        SystemChrome.setEnabledSystemUIMode(
          SystemUiMode.manual,
          overlays: [SystemUiOverlay.top],
        );
        SystemChrome.setSystemUIOverlayStyle(
          const SystemUiOverlayStyle(
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarIconBrightness: Brightness.light,
            statusBarColor: Colors.transparent,
            statusBarBrightness: Brightness.dark,
            statusBarIconBrightness: Brightness.light,
          ),
        );
      }
      MediaKit.ensureInitialized();
      final firebaseOptions = DefaultFirebaseOptions.currentPlatformOrNull;
      if (firebaseOptions != null) {
        try {
          await Firebase.initializeApp(options: firebaseOptions);
          await FcmService.init();
          await AnalyticsService.logAppOpen();
        } catch (_) {}
      }
      await Database().init();
      try {
        await Hive.initFlutter();
        await Hive.openBox("offline-data");
      } catch (_) {}
      try {
        await AzyxLogger.init();
      } catch (_) {}
      try {
        await dotenv.load(fileName: ".env");
      } catch (_) {}
      initializeDateFormatting();
      Get.put(UpdateNotifier());
      Get.put(AnilistService());
      Get.put(MalService());
      Get.put(SimklService());
      Get.put(KitsuService());
      Get.put(ServiceHandler());
      Get.put(CommunityService());
      Get.put(CommentsBackendService());
      Get.put(AnilistDataController());
      Get.put(OfflineController());
      Get.put(UiSettingController());
      Get.put(AnilistAddToListController());
      Get.put(SettingsController());
      Get.put(SourceController());
      Get.put(LocalHistoryController());
      Get.put(BackupController());
      Get.put(GistSyncController());
      Get.put(DiscordRPCController());
      runApp(
        MultiProvider(
          providers: [ChangeNotifierProvider(create: (_) => ThemeProvider())],
          child: const MainApp(),
        ),
      );
    },
    (error, stack) {
      AzyxLogger.e(
        'Unhandled error',
        tag: 'CRASH',
        error: error,
        stackTrace: stack,
      );
      debugPrint("Unhandled error: $error\n$stack");
      Utils.log("Unhandled error: $error $stack");
    },
  );
}

bool _isDeepLinkInitialized = false;
void deepLink() async {
  if (_isDeepLinkInitialized) return;
  _isDeepLinkInitialized = true;
  if (Platform.isWindows || Platform.isLinux) {
    try {
      [
        'azyx',
        'watchium',
        'anymex',
        'anymex-extension',
        'cloudstreamrepo',
        'mangayomi',
        'aniyomi',
        'tachiyomi',
        'kotatsu',
        'sora',
        'sugoireads',
        'dar',
      ].forEach(registerProtocolHandler);
    } catch (_) {}
  }
  if (_launchArgs.isNotEmpty) {
    const supportedArgSchemes = {
      'azyx',
      'watchium',
      'anymex',
      'anymex-extension',
      'cloudstreamrepo',
      'mangayomi',
      'aniyomi',
      'tachiyomi',
      'kotatsu',
      'sora',
      'sugoireads',
      'dar',
      'http',
      'https',
    };
    for (final arg in _launchArgs) {
      try {
        final uri = Uri.parse(arg);
        if (uri.hasScheme &&
            supportedArgSchemes.contains(uri.scheme.toLowerCase())) {
          Deeplink.handleDeepLink(uri, isInitial: true);
          break;
        }
      } catch (_) {}
    }
  }
  final appLink = AppLinks();
  try {
    final initLink = await appLink.getInitialLink();
    if (initLink != null) Deeplink.handleDeepLink(initLink, isInitial: true);
  } catch (e) {
    azyxSnackBar('Error while getting link: $e');
  }
  appLink.uriLinkStream.listen(
    (uri) => Deeplink.handleDeepLink(uri),
    onError: (err) => azyxSnackBar('Error Opening link: $err'),
  );
}

Rx<int> index = 2.obs;

class MainApp extends StatelessWidget {
  const MainApp({super.key});
  bool get isDesktop =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;
  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<ThemeProvider>(context);
    return GetMaterialApp(
      scrollBehavior: MyCustomScrollBehavior(),
      debugShowCheckedModeBanner: false,
      theme: provider.themeData,
      builder: AzyxTitleBar.buildWrapper,
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});
  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  @override
  void initState() {
    super.initState();
    final savedTab = AppKeys.lastTab.get<int>(index.value);
    if (savedTab >= 0 && savedTab < _screens.length) {
      index.value = savedTab;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      deepLink();
      UpdateNotifier.autoCheckUpdate(context);
    });
  }

  final List<Widget> _screens = [
    const HomeScreen(),
    const LibraryScreen(),
    const AnimeScreen(),
    const MangaScreen(),
  ];
  bool get isDesktop =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;
  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.of(context).size.width;
    final isDesktopLayout = isDesktop && width >= 950;

    if (isDesktopLayout) {
      return Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        body: ValueListenableBuilder<bool>(
          valueListenable: AzyxTitleBar.isFullScreen,
          builder: (_, fullscreen, child) {
            return Padding(
              padding: EdgeInsets.only(top: fullscreen ? 0.0 : 36.0),
              child: child,
            );
          },
          child: Row(
            children: [
              Obx(
                () => DesktopSidebar(
                  selectedIndex: index.value,
                  onDestinationSelected: (newIndex) {
                    index.value = newIndex;
                    AppKeys.lastTab.set(newIndex);
                  },
                ),
              ),
              Expanded(
                child: Obx(() => _screens[index.value]),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      extendBody: true,
      body: isDesktop
          ? ValueListenableBuilder<bool>(
              valueListenable: AzyxTitleBar.isFullScreen,
              builder: (_, fullscreen, child) {
                return Padding(
                  padding: EdgeInsets.only(top: fullscreen ? 0.0 : 36.0),
                  child: child,
                );
              },
              child: Obx(() => _screens[index.value]),
            )
          : Obx(() => _screens[index.value]),
      bottomNavigationBar: Obx(
        () => CustomNavBar(
          screens: _screens,
          index: index.value,
          onChanged: (newIndex) {
            index.value = newIndex;
            AppKeys.lastTab.set(newIndex);
          },
        ),
      ),
    );
  }
}
