import 'dart:async';
import 'package:flutter/material.dart';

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
import '../db/db_helper.dart'; // ✅ adjust path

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

  Future<HomeResponse>? _futureHome; // slider future

  int _sliderCount = 0;

  // Sections UI: cache + live refresh
  List<HomeSection> _sectionsUi = [];
  bool _loadingSections = true;
  String? _sectionsError;

  // Active user for likes
  String? _activeUserId;

  static const String _base = "https://www.jinntv.com/";
  static const String _thumbBase =
      "https://www.jinntv.com/jinn-tv-admin/uploads/videos/thumbs/";

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    repo = HomeRepository(ApiClient(baseUrl: "https://www.jinntv.com"));

    // ✅ slider live
    _futureHome = repo.fetchHomeWithLog();

    // ✅ load user + cache then refresh sections
    _initUser();
    _loadCacheThenRefresh();

    // ✅ slider auto
    _timer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!_pageController.hasClients) return;
      if (_sliderCount <= 1) return;

      final next = (_currentSlide + 1) % _sliderCount;
      _pageController.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeOut,
      );
      _currentSlide = next;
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
    setState(() {
      _futureHome = repo.fetchHomeWithLog();
    });
  }

  Future<void> _reloadAll() async {
    _reloadSlider();
    await _refreshSectionsFromApi();
  }

  // --- helpers ---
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

  // ================= CACHE LOAD =================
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

      out.add(
        HomeSection(
          key: key,
          title: title,
          items: vids.map(_videoFromMap).toList(),
        ),
      );
    }
    return out;
  }

  Future<void> _loadCacheThenRefresh() async {
    setState(() {
      _loadingSections = true;
      _sectionsError = null;
    });

    // 1) cache ASAP
    try {
      final cached = await _loadSectionsFromCache();
      if (mounted && cached.isNotEmpty) {
        setState(() {
          _sectionsUi = cached;
          _loadingSections = false;
        });
      }
    } catch (_) {
      // ignore cache errors
    }

    // 2) live refresh ALWAYS
    await _refreshSectionsFromApi();
  }

  Future<void> _refreshSectionsFromApi() async {
    try {
      final resp = await repo.fetchHomeSectionsAndCache();
      if (!mounted) return;

      setState(() {
        _sectionsUi = resp.sections; // live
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

  // ================= LOGOUT =================
  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel')),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,

      appBar: AppBar(
        elevation: 0,
        backgroundColor: Theme.of(context).appBarTheme.backgroundColor,
        leading: Builder(
          builder: (context) => IconButton(
            icon: const Icon(Icons.menu),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: Image.asset('assets/images/jinn-tv-logo.png', height: 42),
      ),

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
          if (slider.isEmpty) return _emptyBlock("Home slider empty", onReload: _reloadAll);

          _sliderCount = slider.length;
          _currentSlide = _currentSlide % slider.length;

          // ✅ Slider + Sections (cache+live) + Pull Refresh
          return RefreshIndicator(
            onRefresh: _reloadAll,
            child: ListView(
              children: [
                _bannerSlider(slider),
                _dotsIndicator(context, slider.length),

                if (_loadingSections) ...[
                  const SizedBox(height: 24),
                  const Center(child: CircularProgressIndicator()),
                ] else if (_sectionsUi.isEmpty) ...[
                  _section(context, "New Releases"),
                  _emptyRow("No sections available"),
                ] else ...[
                  if (_sectionsError != null) ...[
                    const SizedBox(height: 8),
                    _errorInline(_sectionsError!),
                  ],
                  for (final sec in _sectionsUi) ...[
                    _section(context, sec.title),
                    _videoRowFromSection(sec.items),
                  ],
                ],
                const SizedBox(height: 16),
              ],
            ),
          );
        },
      ),

      // ✅ Bottom navigation (your merged one)
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (i) {
          setState(() => _currentIndex = i);

          if (i == 0) return; // Home

          Widget page;
          switch (i) {
            case 1:
              page = const Scaffold(body: Center(child: Text("Search Screen")));
              break;
            case 2:
              page = const AboutUsScreen();
              break;
            case 3:
              page = const SupportUsScreen();
              break;
            case 4:
              page = const ProfileScreen();
              break;
            default:
              return;
          }

          Navigator.push(context, MaterialPageRoute(builder: (_) => page))
              .then((_) {
            if (mounted) setState(() => _currentIndex = 0);
          });
        },
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Theme.of(context)
            .textTheme
            .bodySmall
            ?.color
            ?.withOpacity(0.6),
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
          BottomNavigationBarItem(icon: Icon(Icons.info_outline), label: 'About'),
          BottomNavigationBarItem(icon: Icon(Icons.favorite_border), label: 'Support'),
          BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profile'),
        ],
      ),
    );
  }

  // ---------- blocks ----------
  Widget _errorBlock(String msg, {required Future<void> Function() onRetry}) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(msg, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text("Retry")),
          ],
        ),
      ),
    );
  }

  Widget _errorInline(String msg) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Text(msg, textAlign: TextAlign.center),
    );
  }

  Widget _emptyBlock(String msg, {required Future<void> Function() onReload}) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(msg),
          const SizedBox(height: 10),
          ElevatedButton(onPressed: onReload, child: const Text("Reload")),
        ],
      ),
    );
  }

  Widget _emptyRow(String msg) {
    return SizedBox(height: 80, child: Center(child: Text(msg)));
  }

  // ================= WIDGETS =================

  Widget _bannerSlider(List<HomeSliderItem> slider) {
    return SizedBox(
      height: 220,
      child: PageView.builder(
        controller: _pageController,
        onPageChanged: (i) => setState(() => _currentSlide = i),
        itemCount: slider.length,
        itemBuilder: (_, index) {
          final s = slider[index];

          return Padding(
            padding: const EdgeInsets.all(12),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: GestureDetector(
                onTap: () {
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
                child: Image.network(
                  _absUrl(s.backgroundImage),
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) =>
                      Container(color: Colors.black12),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _dotsIndicator(BuildContext context, int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(
        count,
        (index) => AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: 6,
          width: _currentSlide == index ? 20 : 6,
          decoration: BoxDecoration(
            color: _currentSlide == index
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).dividerColor,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  Widget _section(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          TextButton(
            onPressed: () {},
            child: Text('View All',
                style: TextStyle(color: Theme.of(context).colorScheme.primary)),
          ),
        ],
      ),
    );
  }

  Widget _videoRowFromSection(List<HomeVideoItem> items) {
    if (items.isEmpty) return _emptyRow("No videos");

    return SizedBox(
      height: 220,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: items.length,
        itemBuilder: (_, index) {
          final v = items[index];
          final bg = _thumbToBg(v.thumb);

          return _videoCard(
            videoId: v.id,
            backgroundUrl: bg,
            title: v.title,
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

  Widget _videoCard({
    required int videoId,
    required String backgroundUrl,
    required String title,
    required VoidCallback onTap,
  }) {
    final uid = _activeUserId; // if null => hide like

    return InkWell(
      onTap: onTap,
      child: Container(
        width: 180,
        margin: const EdgeInsets.only(right: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 120,
                width: 180,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.network(
                      backgroundUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        color: Colors.black12,
                        alignment: Alignment.center,
                        child: const Icon(Icons.image_not_supported_outlined),
                      ),
                    ),

                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Colors.black54, Colors.transparent],
                        ),
                      ),
                    ),

                    const Center(
                      child: Icon(Icons.play_circle_fill,
                          size: 44, color: Colors.white70),
                    ),

                    // ✅ Like button top-right
                    Positioned(
                      top: 8,
                      right: 8,
                      child: (uid == null)
                          ? const SizedBox.shrink()
                          : FutureBuilder<bool>(
                              future: DBHelper.isLiked(uid, videoId),
                              builder: (_, snap) {
                                final liked = snap.data == true;
                                return InkWell(
                                  onTap: () async {
                                    await DBHelper.setLike(
                                      userid: uid,
                                      videoId: videoId,
                                      liked: !liked,
                                    );
                                    if (mounted) setState(() {});
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: Colors.black45,
                                      borderRadius: BorderRadius.circular(20),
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
            const SizedBox(height: 8),
            Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
          ],
        ),
      ),
    );
  }
}
