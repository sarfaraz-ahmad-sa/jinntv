import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'privacy_policy.dart';
import 'profile.dart';
import 'sql_logs_screen.dart';
import 'login.dart';
import 'ContactUs.dart';
import 'SupportUs.dart';
import 'AboutUs.dart';
import 'video_player_screen.dart';
import 'home_models.dart';

import 'widgets/sidebar.dart';
import 'api_client.dart';
import 'home_repo.dart';
import '../db/db_helper.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _controller = TextEditingController();
  String _q = "";

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  static const Color _bg = Color(0xFF0B0F14);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: AppBar(
        backgroundColor: _bg,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        title: TextField(
          controller: _controller,
          autofocus: true,
          style: const TextStyle(color: Colors.white),
          cursorColor: Colors.white,
          decoration: InputDecoration(
            hintText: "Search movies, series, videos...",
            hintStyle: TextStyle(color: Colors.white.withOpacity(0.55)),
            border: InputBorder.none,
          ),
          onChanged: (v) => setState(() => _q = v.trim()),
        ),
        actions: [
          if (_q.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.close),
              onPressed: () {
                _controller.clear();
                setState(() => _q = "");
              },
            ),
        ],
      ),
      body: _q.isEmpty ? _searchEmpty() : _searchResultsPlaceholder(_q),
    );
  }

  Widget _searchEmpty() {
    return Center(
      child: Text(
        "Search for something to watch",
        style: TextStyle(color: Colors.white.withOpacity(0.7)),
      ),
    );
  }

  Widget _searchResultsPlaceholder(String q) {
    return ListView(
      physics: const ClampingScrollPhysics(),
      children: [
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Results for "$q"',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 16,
            ),
          ),
        ),
        const SizedBox(height: 12),
        ...List.generate(
          8,
          (i) => ListTile(
            leading: Container(
              width: 90,
              height: 54,
              decoration: BoxDecoration(
                color: Colors.white12,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.play_circle_fill, color: Colors.white54),
            ),
            title: Text("Video Title ${i + 1}",
                style: const TextStyle(color: Colors.white)),
            subtitle: Text("Category • Genre",
                style: TextStyle(color: Colors.white.withOpacity(0.55))),
            trailing: const Icon(Icons.chevron_right, color: Colors.white54),
            onTap: () {},
          ),
        ),
      ],
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;
  int _currentSlide = 0;

  late final PageController _pageController;
  Timer? _timer;

  late final HomeRepository repo;
  Future<HomeResponse>? _futureHome;

  int _sliderCount = 0;

  List<HomeSection> _sectionsUi = [];
  bool _loadingSections = true;
  String? _sectionsError;

  String? _activeUserId;

  String _chip = "Series";

  static const Color _bg = Color(0xFF0B0F14);
  static const Color _appBar = Color(0xFF0F1723);
  static const Color _accent = Color(0xFFB58BFF);

  static const ScrollPhysics _netPhysics = ClampingScrollPhysics();

  static const String _base = "https://www.jinntv.com/";
  static const String _thumbBase =
      "https://www.jinntv.com/jinn-tv-admin/uploads/videos/thumbs/";

  // ✅ Like status cache (prevents repeated DB calls)
  final Map<int, bool> _liked = {};
  final Map<int, Future<bool>> _likedFuture = {};

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    repo = HomeRepository(ApiClient(baseUrl: "https://www.jinntv.com"));

    _futureHome = repo.fetchHomeWithLog();

    _initUser();
    _loadCacheThenRefresh();

    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted) return;
      if (!_pageController.hasClients) return;
      if (_sliderCount <= 1) return;

      final next = (_currentSlide + 1) % _sliderCount;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 520),
        curve: Curves.easeOutCubic,
      );
      setState(() => _currentSlide = next);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _initUser() async {
    final uid = await DBHelper.getActiveUserId();
    if (!mounted) return;
    setState(() => _activeUserId = uid);
  }

  void _reloadSlider() {
    setState(() => _futureHome = repo.fetchHomeWithLog());
  }

  Future<void> _reloadAll() async {
    _reloadSlider();
    await _refreshSectionsFromApi();
  }

  String _absUrl(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return '';
    final u = Uri.tryParse(s);
    if (u != null && u.hasScheme) return s;
    return Uri.parse(_base).resolve(s).toString();
  }

  String _thumbToBg(String thumb) {
    final t = thumb.trim();
    if (t.isEmpty) return '';
    final u = Uri.tryParse(t);
    if (u != null && u.hasScheme) return t;
    return _thumbBase + t;
  }

  // ✅ Cached image (faster scrolling)
  Widget _netImage(
    String url, {
    BoxFit fit = BoxFit.cover,
  }) {
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 120),
      memCacheWidth: 900, // ✅ reduce decode cost
      placeholder: (_, __) => Container(
        color: Colors.white10,
        alignment: Alignment.center,
        child: const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      errorWidget: (_, __, ___) => Container(
        color: Colors.white10,
        alignment: Alignment.center,
        child: const Icon(
          Icons.image_not_supported_outlined,
          color: Colors.white54,
        ),
      ),
    );
  }

  HomeVideoItem _videoFromMap(Map<String, dynamic> m) {
    int _toInt(dynamic v) => int.tryParse((v ?? 0).toString()) ?? 0;
    String _toStr(dynamic v) => (v ?? '').toString();

    return HomeVideoItem(
      id: _toInt(m['id']),
      slug: _toStr(m['slug']),
      title: _toStr(m['title']),
      thumb: _toStr(m['thumb']),
      youtubeId: _toStr(m['youtube_id']),
      mp4Url: _toStr(m['mp4_url']),
      episodeHeading: _toStr(m['episode_heading']),
      seasonHeading: _toStr(m['season_heading']),
    );
  }

  Future<List<HomeSection>> _loadSectionsFromCache() async {
    final secs = await DBHelper.fetchCachedSections();
    final out = <HomeSection>[];

    for (final s in secs) {
      final key = (s['section_key'] ?? '').toString();
      final title = (s['title'] ?? '').toString();
      final vids = await DBHelper.fetchCachedVideosBySection(key, limit: 30);

      out.add(HomeSection(
        key: key,
        title: title,
        items: vids.map(_videoFromMap).toList(),
      ));
    }
    return out;
  }

  Future<void> _loadCacheThenRefresh() async {
    setState(() {
      _loadingSections = true;
      _sectionsError = null;
    });

    try {
      final cached = await _loadSectionsFromCache();
      if (mounted && cached.isNotEmpty) {
        setState(() {
          _sectionsUi = cached;
          _loadingSections = false;
        });
      }
    } catch (_) {}

    await _refreshSectionsFromApi();
  }

  Future<void> _refreshSectionsFromApi() async {
    try {
      final resp = await repo.fetchHomeSectionsAndCache();
      if (!mounted) return;
      setState(() {
        _sectionsUi = resp.sections;
        _loadingSections = false;
        _sectionsError = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingSections = false;
        _sectionsError = e.toString();
      });
    }
  }

  // ✅ Like cache helpers (fast scroll)
  Future<bool> _getLiked(int videoId) {
    final uid = _activeUserId;
    if (uid == null) return Future.value(false);

    final cached = _liked[videoId];
    if (cached != null) return Future.value(cached);

    final inflight = _likedFuture[videoId];
    if (inflight != null) return inflight;

    final f = DBHelper.isLiked(uid, videoId).then((v) {
      _liked[videoId] = v;
      _likedFuture.remove(videoId);
      return v;
    });

    _likedFuture[videoId] = f;
    return f;
  }

  Future<void> _toggleLike(int videoId) async {
    final uid = _activeUserId;
    if (uid == null) return;

    final current = _liked[videoId] ?? false;
    final next = !current;

    setState(() => _liked[videoId] = next);

    await DBHelper.setLike(
      userid: uid,
      videoId: videoId,
      liked: next,
    );
  }

  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
            child: const Text('Logout', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _openMoreSlide() {
    Navigator.of(context).push(_slideUpRoute(const MoreScreen())).then((_) {
      if (mounted) setState(() => _currentIndex = 0);
    });
  }

  Route _slideUpRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (_, __, ___) => page,
      transitionDuration: const Duration(milliseconds: 260),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      transitionsBuilder: (_, animation, __, child) {
        final tween = Tween<Offset>(
          begin: const Offset(0, 1),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeOutCubic));

        return SlideTransition(
          position: animation.drive(tween),
          child: child,
        );
      },
    );
  }

  // ✅ NEW: View All action (single place)
  void _openViewAll(HomeSection sec) {
    Navigator.of(context).push(
      _netflixRoute(
        SectionViewAllScreen(
          title: sec.title,
          items: sec.items,
          thumbToBg: _thumbToBg,
          activeUserId: _activeUserId,
          // ✅ pass like helpers (so ViewAll also becomes fast)
          getLiked: _getLiked,
          toggleLike: _toggleLike,
        ),
      ),
    );
  }

  Route _netflixRoute(Widget page) {
    return PageRouteBuilder(
      pageBuilder: (_, __, ___) => page,
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 240),
      transitionsBuilder: (_, animation, __, child) {
        final slide = Tween<Offset>(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).chain(CurveTween(curve: Curves.easeOutCubic));

        final fade = Tween<double>(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut));

        return SlideTransition(
          position: animation.drive(slide),
          child: FadeTransition(
            opacity: animation.drive(fade),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      drawer: AppSidebar(
        onLogout: () => _logout(context),
        onNavigate: (route) {
          Navigator.pop(context);
          switch (route) {
            case 'contact':
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ContactUsScreen()));
              break;
            case 'support':
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SupportUsScreen()));
              break;
            case 'logs':
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const SqlLogsScreen()));
              break;
            case 'about':
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const AboutUsScreen()));
              break;
            case 'privacy':
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()));
              break;
            case 'profile':
              Navigator.push(context,
                  MaterialPageRoute(builder: (_) => const ProfileScreen()));
              break;
          }
        },
      ),
      body: FutureBuilder<HomeResponse>(
        future: _futureHome,
        builder: (context, homeSnap) {
          if (homeSnap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (homeSnap.hasError) {
            return _errorBlock("${homeSnap.error}", onRetry: _reloadAll);
          }

          final slider = homeSnap.data?.slider ?? [];
          if (slider.isEmpty) {
            return _emptyBlock("Home slider empty", onReload: _reloadAll);
          }

          _sliderCount = slider.length;
          _currentSlide = _currentSlide % slider.length;

          return RefreshIndicator(
            onRefresh: _reloadAll,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(parent: _netPhysics),
              slivers: [
                SliverAppBar(
                  backgroundColor: Colors.black,
                  elevation: 0,
                  pinned: true,
                  floating: true,
                  snap: true,
                  leadingWidth: 140,
                  leading: Builder(
                    builder: (context) => IconButton(
                      icon: Image.asset('assets/images/jinn-tv-logo.png',
                          height: 34),
                      onPressed: () => Scaffold.of(context).openDrawer(),
                    ),
                  ),
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.search, color: Colors.white),
                      onPressed: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const SearchScreen()),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  flexibleSpace: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          _bg.withOpacity(0.92),
                          _bg.withOpacity(0.55),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),

                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
                    child: _topflixChips(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 9),
                    child: _heroCard(slider),
                  ),
                ),

                if (_sectionsError != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      child: _errorInline(_sectionsError!),
                    ),
                  ),

                if (_loadingSections)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  )
                else if (_sectionsUi.isEmpty)
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        _rowHeaderText("New Releases", onSeeAll: () {}),
                        _emptyRow("No sections available"),
                      ],
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final sec = _sectionsUi[index];
                        final key = sec.key.toLowerCase().trim();
                        final title = sec.title.toLowerCase().trim();

                        final hideMyList = title == "my list" ||
                            title.contains("my list") ||
                            key == "my_list" ||
                            key.contains("my list") ||
                            key.contains("my_list");

                        final hideContinueWatching =
                            title.contains("continue watching") ||
                                (title.contains("continue") &&
                                    title.contains("watch")) ||
                                (key.contains("continue") &&
                                    key.contains("watch")) ||
                                key.contains("continue_watching");

                        if (hideMyList || hideContinueWatching) {
                          return const SizedBox.shrink();
                        }

                        final isTop10 = title.contains("top 10") ||
                            key.contains("top10world") ||
                            key.contains("top_10world");

                        return Column(
                          children: [
                            _rowHeader(sec, onSeeAll: () => _openViewAll(sec)),
                            isTop10
                                ? _top10Row(sec.items)
                                : _posterRow(sec.items),
                          ],
                        );
                      },
                      childCount: _sectionsUi.length,
                    ),
                  ),

                const SliverToBoxAdapter(child: SizedBox(height: 18)),
              ],
            ),
          );
        },
      ),
      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: _bg,
        type: BottomNavigationBarType.fixed,
        currentIndex: _currentIndex,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white54,
        onTap: (i) {
          setState(() => _currentIndex = i);

          if (i == 0) return;

          if (i == 1) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SearchScreen()),
            ).then((_) => mounted ? setState(() => _currentIndex = 0) : null);
            return;
          }

          if (i == 2) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AboutUsScreen()),
            ).then((_) => mounted ? setState(() => _currentIndex = 0) : null);
            return;
          }

          if (i == 3) {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SupportUsScreen()),
            ).then((_) => mounted ? setState(() => _currentIndex = 0) : null);
            return;
          }

          if (i == 4) {
            _openMoreSlide();
            return;
          }
        },
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
          BottomNavigationBarItem(icon: Icon(Icons.info_outline), label: 'About'),
          BottomNavigationBarItem(
              icon: Icon(Icons.favorite_border), label: 'Support'),
          BottomNavigationBarItem(icon: Icon(Icons.more_horiz), label: 'More'),
        ],
      ),
    );
  }

  // ====================== CHIPS ======================
  Widget _topflixChips() {
    return SizedBox(
      height: 44,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: _netPhysics,
        children: [
          _chipBtn("Series"),
          const SizedBox(width: 10),
          _chipBtn("Films"),
          const SizedBox(width: 10),
          _chipMenu(),
        ],
      ),
    );
  }

  Widget _chipBtn(String text) {
    final selected = _chip == text;
    return InkWell(
      onTap: () => setState(() => _chip = text),
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white24),
          color: selected ? Colors.white12 : Colors.transparent,
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _chipMenu() {
    return PopupMenuButton<String>(
      onSelected: (v) => setState(() => _chip = v),
      itemBuilder: (_) => const [
        PopupMenuItem(value: "Categories", child: Text("Categories")),
        PopupMenuItem(value: "Trending", child: Text("Trending")),
        PopupMenuItem(value: "New", child: Text("New")),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white24),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text("Categories",
                style: TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w700)),
            SizedBox(width: 6),
            Icon(Icons.keyboard_arrow_down, color: Colors.white),
          ],
        ),
      ),
    );
  }

  // ====================== HERO ======================
  Widget _heroCard(List<HomeSliderItem> slider) {
    final screenHeight = MediaQuery.of(context).size.height;
    final heroH = screenHeight * 0.50;

    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        height: heroH,
        child: Stack(
          children: [
            PageView.builder(
              controller: _pageController,
              onPageChanged: (i) => setState(() => _currentSlide = i),
              itemCount: slider.length,
              itemBuilder: (_, index) {
                final s = slider[index];
                return Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: _netImage(_absUrl(s.backgroundImage),
                          fit: BoxFit.cover),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withOpacity(0.82),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 16,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.sliderTitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 22,
                              height: 1.1,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            s.page_title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.78),
                              fontSize: 14,
                              height: 1.2,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: Colors.white,
                                    foregroundColor: Colors.black,
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 11),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  onPressed: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (_) => VideoPlayerScreen(
                                          videoId: s.videoId,
                                          title: s.sliderTitle,
                                        ),
                                      ),
                                    );
                                  },
                                  icon:
                                      const Icon(Icons.play_arrow, size: 26),
                                  label: const Text(
                                    "Play",
                                    style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: BorderSide(
                                        color: Colors.white.withOpacity(0.25)),
                                    padding: const EdgeInsets.symmetric(
                                        vertical: 11),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                          content: Text("Added to My List")),
                                    );
                                  },
                                  icon: const Icon(Icons.add, size: 26),
                                  label: const Text(
                                    "My List",
                                    style: TextStyle(
                                        fontWeight: FontWeight.w900,
                                        fontSize: 15),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  // ✅ WORKING HEADER
  Widget _rowHeader(
    HomeSection sec, {
    required VoidCallback onSeeAll,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 17, 9, 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              sec.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w500,
                fontSize: 19,
              ),
            ),
          ),
          InkWell(
            onTap: onSeeAll,
            borderRadius: BorderRadius.circular(10),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                children: [
                  Text(
                    "All",
                    style: TextStyle(
                      color: Color(0xFFB58BFF),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(Icons.chevron_right, color: Color(0xFFB58BFF)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _rowHeaderText(String title, {required VoidCallback onSeeAll}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 18, 12, 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 19,
              ),
            ),
          ),
          InkWell(
            onTap: onSeeAll,
            borderRadius: BorderRadius.circular(10),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 6),
              child: Row(
                children: [
                  Text(
                    "View All",
                    style:
                        TextStyle(color: _accent, fontWeight: FontWeight.w700),
                  ),
                  SizedBox(width: 6),
                  Icon(Icons.chevron_right, color: _accent),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _posterRow(List<HomeVideoItem> items) {
    if (items.isEmpty) return _emptyRow("No videos");
    return SizedBox(
      height: 162,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: _netPhysics,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 9),
        itemBuilder: (_, index) {
          final v = items[index];
          final bg = _thumbToBg(v.thumb);
          return _posterCard(
            videoId: v.id,
            title: v.title,
            backgroundUrl: bg,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => VideoPlayerScreen(
                    title: v.title,
                    youtubeId: v.youtubeId,
                    mp4Url: v.mp4Url,
                    videoId: v.id,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _posterCard({
    required int videoId,
    required String title,
    required String backgroundUrl,
    required VoidCallback onTap,
  }) {
    final uid = _activeUserId;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 195,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 15 / 9,
                child: RepaintBoundary(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _netImage(backgroundUrl, fit: BoxFit.cover),
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [Colors.transparent, Colors.transparent],
                          ),
                        ),
                      ),
                      if (uid != null)
                        Positioned(
                          top: 10,
                          right: 10,
                          child: FutureBuilder<bool>(
                            future: _getLiked(videoId),
                            builder: (_, snap) {
                              final liked = snap.data == true;
                              return InkWell(
                                onTap: () => _toggleLike(videoId),
                                child: Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.35),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.12),
                                    ),
                                  ),
                                  child: Icon(
                                    liked
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    size: 18,
                                    color: liked
                                        ? Colors.redAccent
                                        : Colors.white,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w400,
                fontSize: 14,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ✅ TOP 10
  Widget _top10Row(List<HomeVideoItem> items) {
    if (items.isEmpty) return _emptyRow("No videos");
    final list = items.take(10).toList();

    return SizedBox(
      height: 180,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: _netPhysics,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        itemCount: list.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, index) {
          final v = list[index];
          final bg = _thumbToBg(v.thumb);
          final rank = index + 1;

          return _top10Card(
            videoId: v.id,
            backgroundUrl: bg,
            rank: rank,
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => VideoPlayerScreen(
                    title: v.title,
                    youtubeId: v.youtubeId,
                    mp4Url: v.mp4Url,
                    videoId: v.id,
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _top10Card({
    required int videoId,
    required String backgroundUrl,
    required int rank,
    required VoidCallback onTap,
  }) {
    final uid = _activeUserId;

    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6
      ..color = Colors.white.withOpacity(0.22);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: SizedBox(
        width: 230,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Positioned(
              left: 10,
              bottom: 12,
              child: Text(
                "$rank",
                style: TextStyle(
                  fontSize: 140,
                  fontWeight: FontWeight.w900,
                  foreground: strokePaint,
                  height: 0.70,
                  letterSpacing: -12,
                ),
              ),
            ),
            Positioned(
              left: 70,
              top: 0,
              right: 0,
              bottom: 0,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: RepaintBoundary(
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _netImage(backgroundUrl, fit: BoxFit.cover),
                      Container(
                        decoration: const BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [Colors.transparent, Colors.transparent],
                          ),
                        ),
                      ),
                      if (uid != null)
                        Positioned(
                          top: 10,
                          right: 10,
                          child: FutureBuilder<bool>(
                            future: _getLiked(videoId),
                            builder: (_, snap) {
                              final liked = snap.data == true;
                              return InkWell(
                                onTap: () => _toggleLike(videoId),
                                child: Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withOpacity(0.35),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: Colors.white.withOpacity(0.12),
                                    ),
                                  ),
                                  child: Icon(
                                    liked
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    size: 18,
                                    color: liked
                                        ? Colors.redAccent
                                        : Colors.white,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorBlock(String msg, {required Future<void> Function() onRetry}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(msg,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white)),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text("Retry")),
          ],
        ),
      ),
    );
  }

  Widget _errorInline(String msg) {
    return Text(
      msg,
      textAlign: TextAlign.center,
      style: TextStyle(color: Colors.white.withOpacity(0.75)),
    );
  }

  Widget _emptyBlock(String msg, {required Future<void> Function() onReload}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(msg, style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 10),
          ElevatedButton(onPressed: onReload, child: const Text("Reload")),
        ],
      ),
    );
  }

  Widget _emptyRow(String msg) {
    return SizedBox(
      height: 90,
      child: Center(
        child: Text(msg, style: const TextStyle(color: Colors.white70)),
      ),
    );
  }
}

class SectionViewAllScreen extends StatefulWidget {
  final String title;
  final List<HomeVideoItem> items;
  final String Function(String) thumbToBg;
  final String? activeUserId;

  // ✅ added for fast likes in ViewAll
  final Future<bool> Function(int videoId) getLiked;
  final Future<void> Function(int videoId) toggleLike;

  const SectionViewAllScreen({
    super.key,
    required this.title,
    required this.items,
    required this.thumbToBg,
    required this.activeUserId,
    required this.getLiked,
    required this.toggleLike,
  });

  @override
  State<SectionViewAllScreen> createState() => _SectionViewAllScreenState();
}

class _SectionViewAllScreenState extends State<SectionViewAllScreen> {
  static const Color _bg = Color(0xFF0B0F14);
  static const Color _appBar = Color(0xFF0F1723);

  final _searchCtrl = TextEditingController();
  String _q = "";

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<HomeVideoItem> get _filtered {
    final q = _q.trim().toLowerCase();
    if (q.isEmpty) return widget.items;

    return widget.items.where((v) {
      final t = (v.title).toLowerCase();
      final slug = (v.slug).toLowerCase();
      return t.contains(q) || slug.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;

    return Scaffold(
      backgroundColor: _bg,
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        slivers: [
          SliverAppBar(
            backgroundColor: _appBar,
            elevation: 0,
            pinned: true,
            foregroundColor: Colors.white,
            titleSpacing: 12,
            title: Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600),
                        cursorColor: Colors.white,
                        decoration: InputDecoration(
                          hintText: "Search in ${widget.title}",
                          hintStyle:
                              TextStyle(color: Colors.white.withOpacity(0.55)),
                          border: InputBorder.none,
                        ),
                        onChanged: (v) => setState(() => _q = v),
                      ),
                    ),
                    if (_q.trim().isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _q = "");
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text(
                _q.trim().isEmpty
                    ? "${widget.items.length} items"
                    : "${items.length} results for \"${_q.trim()}\"",
                style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontWeight: FontWeight.w600),
              ),
            ),
          ),

          if (items.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(
                  child: Text(
                    "No results found",
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 16 / 12,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final v = items[index];
                    final bg = widget.thumbToBg(v.thumb);

                    return _ViewAllPosterCard(
                      videoId: v.id,
                      title: v.title,
                      backgroundUrl: bg,
                      activeUserId: widget.activeUserId,
                      getLiked: widget.getLiked,
                      toggleLike: widget.toggleLike,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VideoPlayerScreen(
                              title: v.title,
                              youtubeId: v.youtubeId,
                              mp4Url: v.mp4Url,
                              videoId: v.id,
                            ),
                          ),
                        );
                      },
                      onLikeChanged: () => setState(() {}),
                    );
                  },
                  childCount: items.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ViewAllPosterCard extends StatelessWidget {
  final int videoId;
  final String title;
  final String backgroundUrl;
  final String? activeUserId;
  final VoidCallback onTap;
  final VoidCallback onLikeChanged;

  final Future<bool> Function(int videoId) getLiked;
  final Future<void> Function(int videoId) toggleLike;

  const _ViewAllPosterCard({
    required this.videoId,
    required this.title,
    required this.backgroundUrl,
    required this.activeUserId,
    required this.onTap,
    required this.onLikeChanged,
    required this.getLiked,
    required this.toggleLike,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: RepaintBoundary(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: backgroundUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: 900,
                      fadeInDuration: const Duration(milliseconds: 120),
                      placeholder: (_, __) => Container(
                        color: Colors.white10,
                        alignment: Alignment.center,
                        child: const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      errorWidget: (_, __, ___) => Container(
                        color: Colors.white10,
                        alignment: Alignment.center,
                        child: const Icon(
                          Icons.image_not_supported_outlined,
                          color: Colors.white54,
                        ),
                      ),
                    ),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Colors.transparent, Colors.transparent],
                        ),
                      ),
                    ),
                    if (activeUserId != null)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: FutureBuilder<bool>(
                          future: getLiked(videoId),
                          builder: (_, snap) {
                            final liked = snap.data == true;

                            return InkWell(
                              onTap: () async {
                                await toggleLike(videoId);
                                onLikeChanged();
                              },
                              borderRadius: BorderRadius.circular(22),
                              child: Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.35),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.12),
                                  ),
                                ),
                                child: Icon(
                                  liked
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  size: 18,
                                  color:
                                      liked ? Colors.redAccent : Colors.white,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 14,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}

// ✅ More tile helper (outside)
Widget moreTile({
  required IconData icon,
  required String title,
  required VoidCallback onTap,
  bool destructive = false,
}) {
  final color = destructive ? Colors.redAccent : Colors.white;
  return ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(icon, color: color),
    title: Text(title,
        style: TextStyle(color: color, fontWeight: FontWeight.w700)),
    trailing: const Icon(Icons.chevron_right, color: Colors.white54),
    onTap: onTap,
  );
}

class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F14),
        elevation: 0,
        foregroundColor: Colors.white,
        title: const Text("More", style: TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: ListView(
        physics: const ClampingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white10,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 22,
                  backgroundColor: Colors.white12,
                  child: Icon(Icons.person, color: Colors.white70),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text(
                    "Profile",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ProfileScreen()),
                  ),
                  child: const Text("Open"),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Divider(color: Colors.white.withOpacity(0.12)),
          moreTile(
            icon: Icons.favorite_border,
            title: "Support Us",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SupportUsScreen()),
            ),
          ),
          moreTile(
            icon: Icons.info_outline,
            title: "About Us",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AboutUsScreen()),
            ),
          ),
          moreTile(
            icon: Icons.privacy_tip_outlined,
            title: "Privacy Policy",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
            ),
          ),
          moreTile(
            icon: Icons.call_outlined,
            title: "Contact Us",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ContactUsScreen()),
            ),
          ),
          moreTile(
            icon: Icons.receipt_long_outlined,
            title: "SQL Logs",
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SqlLogsScreen()),
            ),
          ),
          const SizedBox(height: 10),
          moreTile(
            icon: Icons.logout,
            title: "Logout",
            destructive: true,
            onTap: () {
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const LoginScreen()),
                (_) => false,
              );
            },
          ),
        ],
      ),
    );
  }
}
