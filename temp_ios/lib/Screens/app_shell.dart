import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:http/http.dart' as http;

import '../services/notification_service.dart';
import 'app_update_checker.dart';
import '../db/db_helper.dart';

import 'home.dart';
import 'SearchScreen.dart';
import 'AboutUs.dart';
import 'MyPlayListScreen.dart';
import 'widgets/app_bottom_nav.dart';
import 'widgets/More_menu.dart';

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _currentIndex = 0;
  StreamSubscription<String>? _tokenRefreshSub;
  bool _checkedForUpdate = false;
  bool _handlingBack = false;
  final GlobalKey<ScaffoldState> _homeScaffoldKey = GlobalKey<ScaffoldState>();
  final GlobalKey<MyPlayListScreenState> _playlistKey =
      GlobalKey<MyPlayListScreenState>();

  static const Color _bg = Color(0xFF0B0F14);

  late final List<Widget> _tabs = [
    HomeScreen(
      handleBackInShell: true,
      scaffoldKey: _homeScaffoldKey,
    ),
    SearchScreen(isRootTab: true, onBackToHome: _goHome),
    AboutUsScreen(isRootTab: true, onBackToHome: _goHome),
    MyPlayListScreen(
      key: _playlistKey,
      isRootTab: true,
      onBackToHome: _goHome,
    ),
  ];

  @override
  void initState() {
    super.initState();
    if (kDebugMode) debugPrint('[JinnTV Back] AppShell ready');

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_checkedForUpdate) {
        _checkedForUpdate = true;
        AppUpdateChecker.check(context);
      }
    });

    _ensureFirebaseTokenForLoggedInUser();

    NotificationService.instance.init(context);
    NotificationService.instance.handleInitialMessage(context);
  }

  @override
  void dispose() {
    _tokenRefreshSub?.cancel();
    super.dispose();
  }

  void _goHome() {
    if (!mounted) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => _currentIndex = 0);
  }

  Future<void> _handleBackPress() async {
    if (!mounted || _handlingBack) return;
    if (ModalRoute.of(context)?.isCurrent != true) return;

    final homeScaffold = _homeScaffoldKey.currentState;
    if (_currentIndex == 0 &&
        homeScaffold != null &&
        homeScaffold.isDrawerOpen) {
      homeScaffold.closeDrawer();
      return;
    }

    if (_currentIndex == 3 &&
        (_playlistKey.currentState?.handleRootBack() ?? false)) {
      return;
    }

    if (_currentIndex != 0) {
      _goHome();
      return;
    }

    if (kIsWeb || !Platform.isAndroid) return;

    _handlingBack = true;
    try {
      if (kDebugMode) debugPrint('[JinnTV Back] exiting Android activity');
      await SystemNavigator.pop();
    } finally {
      _handlingBack = false;
    }
  }

  Future<void> _ensureFirebaseTokenForLoggedInUser() async {
    if (kIsWeb || !(Platform.isAndroid || Platform.isIOS)) return;

    final userId = await DBHelper.getUserIdInt();
    if (userId == null || userId <= 0) return;

    await _saveFirebaseToken(userId);

    await _tokenRefreshSub?.cancel();
    _tokenRefreshSub =
        FirebaseMessaging.instance.onTokenRefresh.listen((_) async {
      final uid = await DBHelper.getUserIdInt();
      if (uid != null && uid > 0) {
        await _saveFirebaseToken(uid);
      }
    });
  }

  Future<void> _saveFirebaseToken(int userId) async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null || token.isEmpty) return;

    final res = await http.post(
      Uri.parse("https://jinntv.com/api_forApp/saveFirebaseToken.php"),
      body: {
        "user_id": userId.toString(),
        "fcm_token": token,
        "device": Platform.isIOS ? "ios" : "android",
      },
    );

    debugPrint("saveFirebaseToken => ${res.statusCode} ${res.body}");
  }

  void _openMoreSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      barrierColor: Colors.black.withOpacity(0.60),
      builder: (_) {
        return _MoreSheetWrapper(
          child: const MoreScreen(),
          bg: _bg,
        );
      },
    ).then((_) {
      if (!mounted) return;
      setState(() => _currentIndex = 0);
    });
  }

  Widget _body() {
    final idx = _currentIndex.clamp(0, 3);
    return IndexedStack(
      index: idx,
      children: _tabs,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: kIsWeb || !Platform.isAndroid,
      onPopInvokedWithResult: (didPop, _) async {
        if (kDebugMode) {
          debugPrint('[JinnTV Back] didPop=$didPop tab=$_currentIndex');
        }
        if (didPop) return;
        await _handleBackPress();
      },
      child: Scaffold(
        backgroundColor: _bg,
        body: _body(),
        bottomNavigationBar: AppBottomNav(
          backgroundColor: _bg,
          currentIndex: _currentIndex,
          onTap: (i) {
            if (i == 4) {
              _openMoreSheet();
              return;
            }
            setState(() => _currentIndex = i);
          },
        ),
      ),
    );
  }
}

class _MoreSheetWrapper extends StatelessWidget {
  final Widget child;
  final Color bg;

  const _MoreSheetWrapper({
    required this.child,
    required this.bg,
  });

  @override
  Widget build(BuildContext context) {
    final h = MediaQuery.of(context).size.height;
    final top = h * 0.12;

    return Padding(
      padding: EdgeInsets.only(top: top),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
        child: Container(
          color: bg,
          child: SafeArea(
            top: false,
            child: child,
          ),
        ),
      ),
    );
  }
}
