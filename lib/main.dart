import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'in_app_notifications.dart';
import 'daily_local_notification_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'push_notification_service.dart';

import 'settings_page.dart';
import 'community_page.dart';

import 'admin_dashboard.dart';
import 'bible_page.dart';
import 'content_pages.dart';
import 'content_repository.dart';
import 'bible_trivia_page.dart';
import 'bible_adventure_page.dart';
import 'bible_grid_search_page.dart';
import 'guess_bible_character_page.dart';
import 'game_lobby_page.dart';

const supabaseUrl = 'https://nlhjxoevyatvxstxgnhs.supabase.co';
final appNavigatorKey = GlobalKey<NavigatorState>();

const supabasePublishableKey =
    'sb_publishable_QiReFPxygdWtOlRy5Eol6Q_uuubGD7j';

Future<void> _initializePushNotificationsSafely() async {
  try {
    await PushNotificationService.instance.initialize();
  } catch (error, stackTrace) {
    // Push is optional: log the issue but never prevent the app from opening.
    debugPrint('NGN push notification setup failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
}

void _handlePushNotificationRoute(String route) {
  WidgetsBinding.instance.addPostFrameCallback((_) {
    final navigator = appNavigatorKey.currentState;
    if (navigator == null) return;
    switch (route) {
      case 'community':
        navigator.push(MaterialPageRoute(builder: (_) => const CommunityPage()));
        break;
      case 'devotionals':
        navigator.push(MaterialPageRoute(builder: (_) => const DevotionalsPage()));
        break;
      case 'announcements':
        navigator.push(MaterialPageRoute(builder: (_) => const AnnouncementsPage()));
        break;
      case 'teachings':
        navigator.push(MaterialPageRoute(builder: (_) => const TeachingsPage()));
        break;
      case 'events':
        navigator.push(MaterialPageRoute(builder: (_) => const EventsPage()));
        break;
      case 'home':
      default:
        navigator.popUntil((route) => route.isFirst);
    }
  });
}

Future<void> _initializeAppNotificationsSafely() async {
  try {
    await InAppNotificationService.instance.initialize();
  } catch (error, stackTrace) {
    debugPrint('NGN in-app notification setup failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }
  await _initializePushNotificationsSafely();
}

Future<void> _supabaseInitialization = Future<void>.value();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Start Supabase initialization without blocking Flutter's first frame.
  // If initialization stalls or fails, show a branded diagnostic screen rather
  // than leaving Android on its native white launch window.
  _supabaseInitialization = Supabase.initialize(
    url: supabaseUrl,
    publishableKey: supabasePublishableKey,
  ).timeout(const Duration(seconds: 30));

  PushNotificationService.instance.onNotificationTap =
      _handlePushNotificationRoute;
  runApp(const NewGenerationNetworkApp());

  // Notification services start only after Supabase is ready. Their failures
  // are isolated and cannot prevent the app UI from appearing.
  unawaited(_supabaseInitialization.then<void>((_) async {
    await _initializeAppNotificationsSafely();
  }).catchError((Object error, StackTrace stackTrace) {
    debugPrint('NGN Supabase startup failed: $error');
    debugPrintStack(stackTrace: stackTrace);
  }));
}

class NewGenerationNetworkApp extends StatefulWidget {
  const NewGenerationNetworkApp({super.key});
  
  static const primaryBlue = Color(0xFF1746A2);
  static const accentGold = Color(0xFFD4AF37);


  @override
  State<NewGenerationNetworkApp> createState() => _NewGenerationNetworkAppState();
}

class _NewGenerationNetworkAppState extends State<NewGenerationNetworkApp> {
  ThemeMode themeMode = ThemeMode.system;
  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((prefs) {
      final saved = prefs.getString('ngn_theme_mode') ?? 'system';
      if (mounted) setState(() => themeMode = saved == 'light' ? ThemeMode.light : saved == 'dark' ? ThemeMode.dark : ThemeMode.system);
    });
  }

  Future<void> changeTheme(ThemeMode mode) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ngn_theme_mode', mode.name);
    if (mounted) setState(() => themeMode = mode);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'NEW GENERATION NETWORK',
      debugShowCheckedModeBanner: false,
      themeMode: themeMode,
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Roboto',
        visualDensity: VisualDensity.standard,
        colorScheme: ColorScheme.fromSeed(seedColor: NewGenerationNetworkApp.primaryBlue).copyWith(
          primary: NewGenerationNetworkApp.primaryBlue,
          secondary: NewGenerationNetworkApp.accentGold,
          tertiary: const Color(0xFF12A887),
          surface: Colors.white,
          onSurface: const Color(0xFF171A1F),
        ),
        scaffoldBackgroundColor: const Color(0xFFF2F5FA),
        dividerColor: const Color(0xFFE3E8F0),
        appBarTheme: const AppBarTheme(
          backgroundColor: NewGenerationNetworkApp.primaryBlue,
          foregroundColor: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800, letterSpacing: -0.2),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.transparent,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            side: const BorderSide(color: Color(0xFFE3E8F0)),
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFD8DDE6))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFFD8DDE6))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: NewGenerationNetworkApp.primaryBlue, width: 1.5)),
        ),
        filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), textStyle: const TextStyle(fontWeight: FontWeight.w700))),
        outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)), textStyle: const TextStyle(fontWeight: FontWeight.w700))),
        navigationBarTheme: const NavigationBarThemeData(
          height: 68,
          elevation: 0,
          backgroundColor: Colors.white,
          indicatorColor: Color(0xFFF3E7B5),
          labelTextStyle: WidgetStatePropertyAll(TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme: ColorScheme.fromSeed(seedColor: NewGenerationNetworkApp.primaryBlue, brightness: Brightness.dark).copyWith(
          primary: const Color(0xFF9ABEFF),
          secondary: NewGenerationNetworkApp.accentGold,
          tertiary: const Color(0xFF45C7A4),
          surface: const Color(0xFF102A50),
        ),
        scaffoldBackgroundColor: const Color(0xFF081525),
        appBarTheme: const AppBarTheme(backgroundColor: Color(0xFF0D1B2E), surfaceTintColor: Colors.transparent, elevation: 0),
        cardTheme: CardThemeData(color: const Color(0xFF142238), surfaceTintColor: Colors.transparent, elevation: 0, shape: RoundedRectangleBorder(side: const BorderSide(color: Color(0xFF26364A)), borderRadius: BorderRadius.circular(16))),
        navigationBarTheme: const NavigationBarThemeData(height: 68, elevation: 0, backgroundColor: Color(0xFF101C2C), indicatorColor: Color(0xFF34445B)),
        inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: const Color(0xFF142238), border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: const BorderSide(color: Color(0xFF2B3A50)))),
      ),
      home: FutureBuilder<void>(
        future: _supabaseInitialization,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const _StartupLoadingScreen();
          }
          if (snapshot.hasError) {
            return _StartupErrorScreen(error: snapshot.error);
          }
          return SplashScreen(onDone: () {
            final navigator = appNavigatorKey.currentState;
            if (navigator == null || !navigator.mounted) return;
            navigator.pushReplacement(
              MaterialPageRoute<void>(builder: (_) => const MainShell()),
            );
          });
        },
      ),
      navigatorKey: appNavigatorKey,
    );
  }
}

class _NotificationBadgeIcon extends StatelessWidget {
  const _NotificationBadgeIcon({
    required this.icon,
    required this.unread,
    this.color,
  });

  final IconData icon;
  final ValueListenable<int> unread;
  final Color? color;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
        valueListenable: unread,
        builder: (context, count, child) => Stack(
          clipBehavior: Clip.none,
          children: [
            Icon(icon, color: color),
            if (count > 0)
              Positioned(
                top: -9,
                right: -12,
                child: Container(
                  constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  decoration: BoxDecoration(
                    color: const Color(0xFFD32F2F),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Theme.of(context).colorScheme.surface, width: 1.5),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    count > 500 ? '500+' : count.toString(),
                    style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
                  ),
                ),
              ),
          ],
        ),
      );
}

class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> with WidgetsBindingObserver {
  int index = 0;
  bool _tabSelectionChanged = false;
  Timer? _dayRefreshTimer;

  Future<void> _restoreSelectedTab() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final savedIndex = prefs.getInt('ngn_selected_main_tab');
      if (!mounted || _tabSelectionChanged || savedIndex == null ||
          savedIndex < 0 || savedIndex >= 6) {
        return;
      }
      setState(() => index = savedIndex);
    } catch (error) {
      debugPrint('NGN could not restore selected tab: $error');
    }
  }

  Future<void> _saveSelectedTab(int value) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('ngn_selected_main_tab', value);
    } catch (error) {
      debugPrint('NGN could not save selected tab: $error');
    }
  }

  void _setTab(int value) {
    if (value < 0 || value >= 6) return;
    _tabSelectionChanged = true;
    setState(() => index = value);
    unawaited(_saveSelectedTab(value));
  }

  @override
  void initState() {
    super.initState();
    unawaited(_restoreSelectedTab());
    WidgetsBinding.instance.addObserver(this);
    DailyLocalNotificationService.instance.openedPayload.addListener(_handleDailyNotificationTap);
    _scheduleLocalMidnightRefresh();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      // Notification scheduling is optional and can take time on some devices.
      // Keep navigation and the first screen responsive even if it fails.
      unawaited(_initializeDailyNotificationsSafely());
    });
  }

  Future<void> _initializeDailyNotificationsSafely() async {
    try {
      await DailyLocalNotificationService.instance.initialize();
      if (!mounted) return;
      _handleDailyNotificationTap();
      await DailyLocalNotificationService.instance.requestPermissionAndSchedule();
    } catch (error, stackTrace) {
      // Notifications are an optional convenience, never a reason to block NGN.
      debugPrint('NGN local notification setup failed: $error');
      debugPrintStack(stackTrace: stackTrace);
    }
  }

  void _handleDailyNotificationTap() {
    final service = DailyLocalNotificationService.instance;
    final payload = service.openedPayload.value;
    if (payload == null || !mounted) return;
    service.openedPayload.value = null;
    if (payload.startsWith('devotional:')) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => const DevotionalsPage()),
      );
    } else if (payload.startsWith('word:')) {
      _setTab(0);
    } else if (payload.startsWith('reflection:')) {
      _setTab(2);
    }
  }

  void _scheduleLocalMidnightRefresh() {
    _dayRefreshTimer?.cancel();
    final now = DateTime.now();
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    _dayRefreshTimer = Timer(nextMidnight.difference(now), () {
      if (!mounted) return;
      setState(() {});
      _scheduleLocalMidnightRefresh();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      InAppNotificationService.instance.refreshCounts();
      DailyLocalNotificationService.instance.scheduleUpcoming();
      if (mounted) {
        setState(() {});
        _scheduleLocalMidnightRefresh();
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    DailyLocalNotificationService.instance.openedPayload.removeListener(_handleDailyNotificationTap);
    _dayRefreshTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      HomeContent(key: ValueKey(DateTime.now().toLocal().toIso8601String().substring(0, 10))),
      const BiblePage(),
      const DevotionalsPage(),
      const TeachingsPage(),
      const CommunityPage(),
      const BibleGamesHubPage(),
    ];
    return Scaffold(
      body: IndexedStack(index: index, children: pages),
      // Keep the menu floating clear of the bottom navigation and chat composer.
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
      floatingActionButton: index == 4
          ? null
          : FloatingActionButton.small(
              tooltip: 'More, Settings & Admin',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MorePage()),
              ),
              backgroundColor: NewGenerationNetworkApp.accentGold,
              foregroundColor: const Color(0xFF081629),
              child: const Icon(Icons.menu_rounded),
            ),
      bottomNavigationBar: NavigationBarTheme(
        data: const NavigationBarThemeData(
          labelTextStyle: WidgetStatePropertyAll(
            TextStyle(fontSize: 9.5, fontWeight: FontWeight.w600),
          ),
        ),
        child: NavigationBar(
        height: 76,
        labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
        selectedIndex: index,
        onDestinationSelected: _setTab,
        destinations: [
          const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded), label: 'Home'),
          const NavigationDestination(icon: Icon(Icons.auto_stories_outlined), selectedIcon: Icon(Icons.auto_stories_rounded), label: 'Bible'),
          const NavigationDestination(icon: Icon(Icons.wb_sunny_outlined), selectedIcon: Icon(Icons.wb_sunny_rounded), label: 'Devotion'),
          const NavigationDestination(icon: Icon(Icons.play_circle_outline_rounded), selectedIcon: Icon(Icons.play_circle_fill_rounded), label: 'Teachings'),
          NavigationDestination(
            icon: _NotificationBadgeIcon(
              icon: Icons.groups_outlined,
              unread: InAppNotificationService.instance.communityUnread,
            ),
            selectedIcon: _NotificationBadgeIcon(
              icon: Icons.groups_rounded,
              unread: InAppNotificationService.instance.communityUnread,
            ),
            label: 'Community',
          ),
          const NavigationDestination(icon: Icon(Icons.extension_outlined), selectedIcon: Icon(Icons.extension_rounded), label: 'Games'),
        ],
        ),
      ),
    );
  }
}

class HomeContent extends StatelessWidget {
  const HomeContent({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = ContentRepository(Supabase.instance.client);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async => repo.wordForDate(DateTime.now()),
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
          children: [
            Row(children: [
              Container(
                width: 54, height: 54,
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: NewGenerationNetworkApp.accentGold.withValues(alpha: .75)),
                  boxShadow: const [
                    BoxShadow(color: Color(0x160B2450), blurRadius: 16, offset: Offset(0, 6)),
                  ],
                ),
                child: Image.asset(
                  'assets/branding/ngn_team_logo.png',
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Text('NGN', style: TextStyle(color: NewGenerationNetworkApp.primaryBlue, fontSize: 14, fontWeight: FontWeight.w900)),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('NEW GENERATION NETWORK', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, letterSpacing: .25)),
                SizedBox(height: 2),
                Text('Raising a Righteous Generation for Christ', style: TextStyle(fontSize: 11.5, color: Color(0xFF667085))),
              ])),
            ]),
            const SizedBox(height: 22),
            FutureBuilder<Map<String, dynamic>?>(
              future: repo.wordForDate(DateTime.now()),
              builder: (context, snapshot) {
                final verse = snapshot.data;
                return Container(
                  padding: const EdgeInsets.all(22),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF1A3658), Color(0xFF23466E), Color(0xFF1A3658)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFF45617F).withValues(alpha: .55)),
                    boxShadow: const [BoxShadow(color: Color(0x18000000), blurRadius: 18, offset: Offset(0, 7))],
                  ),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Container(
                        width: 38, height: 38,
                        decoration: BoxDecoration(color: Colors.white.withValues(alpha: .12), borderRadius: BorderRadius.circular(11)),
                        child: const Icon(Icons.auto_stories_rounded, color: NewGenerationNetworkApp.accentGold, size: 21),
                      ),
                      const SizedBox(width: 11),
                      const Expanded(child: Text('WORD FOR TODAY', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800, letterSpacing: 1.1))),
                    ]),
                    const SizedBox(height: 18),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const LinearProgressIndicator()
                    else if (verse == null)
                      const Text('Your offline Word for Today is not available for this date.', style: TextStyle(color: Colors.white, height: 1.55))
                    else ...[
                      Text(verse['word']?.toString() ?? '', style: const TextStyle(color: NewGenerationNetworkApp.accentGold, fontSize: 25, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 7),
                      Text(verse['meaning']?.toString() ?? '', style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.45)),
                      const SizedBox(height: 16),
                      Text('“${verse['verse_text']?.toString() ?? ''}”', style: const TextStyle(color: Colors.white, fontSize: 17, height: 1.5, fontWeight: FontWeight.w500)),
                      const SizedBox(height: 10),
                      Text(verse['reference']?.toString() ?? '', style: const TextStyle(color: NewGenerationNetworkApp.accentGold, fontSize: 14, fontWeight: FontWeight.w900)),
                      const SizedBox(height: 5),
                      Text(verse['translation']?.toString() ?? 'World English Bible (WEB)', style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600)),
                    ],
                    const SizedBox(height: 16),
                    Container(width: 42, height: 3, decoration: BoxDecoration(color: NewGenerationNetworkApp.accentGold, borderRadius: BorderRadius.circular(99))),
                  ]),
                );
              },
            ),
            const SizedBox(height: 22),
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const DevotionalsPage())),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: dark
                        ? const [Color(0xFF17283D), Color(0xFF142238)]
                        : const [Color(0xFFFFF8E5), Color(0xFFFFFDF7)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: dark ? const Color(0xFF2B3C52) : NewGenerationNetworkApp.accentGold.withValues(alpha: .55), width: 1),
                ),
                child: Row(children: [
                  Container(
                    width: 54, height: 54,
                    decoration: BoxDecoration(color: NewGenerationNetworkApp.accentGold.withValues(alpha: .18), borderRadius: BorderRadius.circular(16)),
                    child: const Icon(Icons.favorite_rounded, color: NewGenerationNetworkApp.accentGold, size: 29),
                  ),
                  const SizedBox(width: 15),
                  const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('YOUR DAILY DEVOTIONAL', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 1.05, color: NewGenerationNetworkApp.accentGold)),
                    SizedBox(height: 5),
                    Text('Spend time in God’s Word', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
                    SizedBox(height: 4),
                    Text('Read today’s message and grow in faith.', style: TextStyle(fontSize: 12.5, height: 1.35)),
                  ])),
                  const SizedBox(width: 8),
                  Icon(Icons.arrow_forward_rounded, color: dark ? Colors.white : NewGenerationNetworkApp.primaryBlue),
                ]),
              ),
            ),
            const SizedBox(height: 24),
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              const Text('Explore N.G.N.', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
              Text('Ministry Hub', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: dark ? const Color(0xFFD4AF37) : NewGenerationNetworkApp.primaryBlue)),
            ]),
            const SizedBox(height: 12),
            Wrap(
              spacing: 9,
              runSpacing: 9,
              children: [
                _HomeQuickLink(icon: Icons.event_rounded, label: 'Upcoming Events', onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const EventsPage()))),
                _HomeQuickLink(icon: Icons.campaign_rounded, label: 'Announcements', onTap: () {
                  InAppNotificationService.instance.markAnnouncementsRead();
                  Navigator.push(context, MaterialPageRoute(builder: (_) => const AnnouncementsPage()));
                }),
              ],
            ),
            const SizedBox(height: 18),
            const SizedBox(
              height: 126,
              child: _HomeFeatureCard(
                icon: Icons.extension_rounded,
                title: 'Bible Games',
                subtitle: 'Learn and enjoy four Bible games',
                page: BibleGamesHubPage(),
              ),
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              decoration: BoxDecoration(
                color: dark ? const Color(0xFF142238) : const Color(0xFFFFFBEE),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: dark ? const Color(0xFF2B3C52) : NewGenerationNetworkApp.accentGold.withValues(alpha: .38)),
              ),
              child: const Row(children: [
                Icon(Icons.church_outlined, color: NewGenerationNetworkApp.accentGold),
                SizedBox(width: 12),
                Expanded(child: Text('Faith • Hope • Righteous Living', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: .2))),
              ]),
            ),
          ],
        ),
      ),
    );
  }
}

class BibleGamesHubPage extends StatelessWidget {
  const BibleGamesHubPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bible Games')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 16, 18, 28),
        children: [
          const Text(
            'Learn the Word through play',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 6),
          const Text(
            'Choose a game and enjoy a fun way to grow your Bible knowledge.',
            style: TextStyle(height: 1.45),
          ),
          const SizedBox(height: 18),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 1.28,
            children: const [
              _HomeFeatureCard(
                icon: Icons.quiz_rounded,
                title: 'Bible Trivia',
                subtitle: 'Test your Bible knowledge',
                page: GameLobbyPage(
                  title: 'Bible Trivia',
                  subtitle: 'Choose a level, grow in the Word and challenge your best score.',
                  gameId: 'bible_trivia',
                  icon: Icons.quiz_rounded,
                  bestKey: 'ngn_bible_trivia_high_score',
                  levelKey: 'ngn_bible_trivia_level',
                  totalLevels: 1000,
                  gamePage: BibleTriviaPage(),
                ),
              ),
              _HomeFeatureCard(
                icon: Icons.explore_rounded,
                title: 'Bible Adventure',
                subtitle: 'Explore Bible stories through fun offline challenges',
                page: GameLobbyPage(
                  title: 'Bible Adventure',
                  subtitle: 'Explore Bible stories through fun offline challenges.',
                  gameId: 'bible_adventure',
                  icon: Icons.explore_rounded,
                  bestKey: 'ngn_bible_adventure_best',
                  gamePage: BibleAdventurePage(),
                ),
              ),
              _HomeFeatureCard(
                icon: Icons.person_search_rounded,
                title: 'Guess the Bible Character',
                subtitle: 'Who am I? Bible clues',
                page: GameLobbyPage(
                  title: 'Guess the Bible Character',
                  subtitle: 'Read the clues, identify Bible people and start a fresh shuffled round.',
                  gameId: 'guess_bible_character',
                  icon: Icons.person_search_rounded,
                  bestKey: 'ngn_guess_character_best',
                  gamePage: GuessBibleCharacterPage(),
                ),
              ),
              _HomeFeatureCard(
                icon: Icons.grid_on_rounded,
                title: 'Bible Word Search',
                subtitle: 'Choose a Bible category and find hidden words',
                page: BibleGridSearchPage(),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HomeQuickLink extends StatelessWidget {
  const _HomeQuickLink({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      avatar: Icon(icon, size: 17, color: Theme.of(context).brightness == Brightness.dark ? NewGenerationNetworkApp.accentGold : NewGenerationNetworkApp.primaryBlue),
      label: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12)),
      onPressed: onTap,
      backgroundColor: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF142238) : Colors.white,
      side: BorderSide(color: Theme.of(context).brightness == Brightness.dark ? const Color(0xFF34445B) : NewGenerationNetworkApp.primaryBlue.withValues(alpha: .18)),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    );
  }
}

class _HomeFeatureCard extends StatelessWidget {
  const _HomeFeatureCard({required this.icon, required this.title, required this.subtitle, required this.page});
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget page;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        if (page is AnnouncementsPage) {
          InAppNotificationService.instance.markAnnouncementsRead();
        }
        Navigator.push(context, MaterialPageRoute(builder: (_) => page));
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: dark ? const Color(0xFF142238) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: dark ? const Color(0xFF26364A) : const Color(0xFFE7EAF0)),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: dark ? const Color(0xFF263A52) : const Color(0xFF0B5ED7).withValues(alpha: .07), borderRadius: BorderRadius.circular(11)),
            child: title == 'Community'
                ? _NotificationBadgeIcon(
                    icon: icon,
                    unread: InAppNotificationService.instance.communityUnread,
                    color: NewGenerationNetworkApp.primaryBlue,
                  )
                : title == 'Announcements'
                    ? _NotificationBadgeIcon(
                        icon: icon,
                        unread: InAppNotificationService.instance.announcementsUnread,
                        color: NewGenerationNetworkApp.primaryBlue,
                      )
                    : Icon(icon, color: dark ? NewGenerationNetworkApp.accentGold : NewGenerationNetworkApp.primaryBlue, size: 22),
          ),
          const Spacer(),
          Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          const SizedBox(height: 3),
          Text(subtitle, style: TextStyle(fontSize: 11.5, color: dark ? const Color(0xFFADB8CA) : const Color(0xFF667085))),
        ]),
      ),
    );
  }
}

class MorePage extends StatelessWidget {
  const MorePage({super.key});

  void open(BuildContext context, Widget page) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(18),
          children: [
          _MoreTile(icon: Icons.campaign_rounded, title: 'Announcements', badge: InAppNotificationService.instance.announcementsUnread, onTap: () { InAppNotificationService.instance.markAnnouncementsRead(); open(context, const AnnouncementsPage()); }),
          _MoreTile(icon: Icons.event_rounded, title: 'Upcoming Events', onTap: () => open(context, const EventsPage())),
          _MoreTile(icon: Icons.groups_rounded, title: 'Community', badge: InAppNotificationService.instance.communityUnread, onTap: () => open(context, const CommunityPage())),
          _MoreTile(icon: Icons.settings_rounded, title: 'Settings', onTap: () => open(context, SettingsPage(currentMode: context.findAncestorStateOfType<_NewGenerationNetworkAppState>()?.themeMode ?? ThemeMode.system, onThemeChanged: (mode) => context.findAncestorStateOfType<_NewGenerationNetworkAppState>()?.changeTheme(mode)))),
            _MoreTile(icon: Icons.admin_panel_settings_rounded, title: 'Administrator', onTap: () => open(context, const AdminLoginPage())),
          ],
        ),
      ),
    );
  }
}

class _MoreTile extends StatelessWidget {
  const _MoreTile({required this.icon, required this.title, required this.onTap, this.badge});
  final IconData icon;
  final String title;
  final VoidCallback onTap;
  final ValueListenable<int>? badge;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final iconColor = dark ? NewGenerationNetworkApp.accentGold : NewGenerationNetworkApp.primaryBlue;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
        leading: badge == null
            ? Icon(icon, color: iconColor)
            : _NotificationBadgeIcon(
                icon: icon,
                unread: badge!,
                color: iconColor,
              ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

class _StartupLoadingScreen extends StatelessWidget {
  const _StartupLoadingScreen();

  @override
  Widget build(BuildContext context) => const Scaffold(
    body: Center(
      child: Padding(
        padding: EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text('Starting Holy Word [NGN]...', textAlign: TextAlign.center),
          ],
        ),
      ),
    ),
  );
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen({required this.error});
  final Object? error;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Image.asset('assets/branding/ngn_team_logo.png', width: 112, height: 112),
            const SizedBox(height: 20),
            const Text('Holy Word [NGN] could not connect to its startup service.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 10),
            const Text('Please check your internet connection and reopen the app.',
              textAlign: TextAlign.center),
            const SizedBox(height: 12),
            Text('Startup detail: $error',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: Colors.grey)),
          ],
        ),
      ),
    ),
  );
}

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key, required this.onDone});
  final VoidCallback onDone;
  @override
  State<SplashScreen> createState() => _SplashScreenState();
}
class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() { super.initState(); Future.delayed(const Duration(milliseconds: 1800), widget.onDone); }
  @override
  Widget build(BuildContext context) => Scaffold(body: Center(child: Padding(padding: const EdgeInsets.all(32), child: Column(mainAxisSize: MainAxisSize.min, children: [Image.asset('assets/branding/ngn_team_logo.png', width: 168, height: 168, fit: BoxFit.contain), const SizedBox(height: 24), const Text('NEW GENERATION NETWORK', textAlign: TextAlign.center, style: TextStyle(fontSize: 23, fontWeight: FontWeight.w900)), const SizedBox(height: 8), const Text('Raising a Righteous Generation for Christ', textAlign: TextAlign.center)]))));
}
