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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F14),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B0F14),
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

  /// 🔧 Placeholder results UI
  /// Replace with your API call later.
  Widget _searchResultsPlaceholder(String q) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      children: [
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(
            'Results for "$q"',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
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
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.play_circle_fill, color: Colors.white54),
            ),
            title: Text(
              "Video Title ${i + 1}",
              style: const TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              "Category • Genre",
              style: TextStyle(color: Colors.white.withOpacity(0.55)),
            ),
            trailing: const Icon(Icons.chevron_right, color: Colors.white54),
            onTap: () {},
          ),
        ),
      ],
    );
  }
}

/// ✅ Home Screen (Netflix UI + Search + More slide)
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0; // bottom nav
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

  String _chip = "Series"; // Series / Films / Categories

  static const String _base = "https://www.jinntv.com/";
  static const String _thumbBase =
      "https://www.jinntv.com/jinn-tv-admin/uploads/videos/thumbs/";

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    repo = HomeRepository(ApiClient(baseUrl: "https://www.jinntv.com"));

    _futureHome = repo.fetchHomeWithLog();

    _initUser();
    _loadCacheThenRefresh();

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
    setState(() => _futureHome = repo.fetchHomeWithLog());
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

    // 1) cache ASAP
    try {
      final cached = await _loadSectionsFromCache();
      if (mounted && cached.isNotEmpty) {
        setState(() {
          _sectionsUi = cached;
          _loadingSections = false;
        });
      }
    } catch (_) {}

    // 2) live refresh ALWAYS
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

  // ================= MORE (slide up) =================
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

  Widget _moreItem({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
    bool isDestructive = false,
  }) {
    final color = isDestructive ? Colors.redAccent : Colors.white;
    final subColor =
        isDestructive ? Colors.redAccent.withOpacity(0.9) : Colors.white70;

    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon, color: color),
      title: Text(
        title,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w700,
        ),
      ),
      trailing: Icon(Icons.chevron_right, color: subColor),
      onTap: onTap,
    );
  }

  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0B0F14),

      appBar: AppBar(
        backgroundColor: const Color(0xFF1A2433),
        elevation: 0,
        leadingWidth: 120,
        leading: Builder(
          builder: (context) => IconButton(
            icon: Image.asset('assets/images/jinn-tv-logo.png', height: 38),
            onPressed: () => Scaffold.of(context).openDrawer(),
          ),
        ),
        title: const Text(
          '',//Home
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 20,
          ),
        ),
        actions: [
          // IconButton(
          //   icon: const Icon(Icons.download_outlined, color: Colors.white),
          //   onPressed: () {
          //     ScaffoldMessenger.of(context).showSnackBar(
          //       const SnackBar(content: Text("Downloads")),
          //     );
          //   },
          // ),
          IconButton(
            icon: const Icon(Icons.search, color: Colors.white),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              );
            },
          ),
          // PopupMenuButton<String>(
          //   icon: const Icon(Icons.more_vert, color: Colors.white),
          //   onSelected: (v) {
          //     switch (v) {
          //       case 'more':
          //         _openMoreSlide();
          //         break;
          //     }
          //   },
          //   itemBuilder: (_) => const [
          //     PopupMenuItem(value: 'more', child: Text('More')),
          //   ],
          // ),
        ],
      ),

      // Drawer kept (optional)
      drawer: AppSidebar(
        onLogout: () => _logout(context),
        onNavigate: (route) {
          Navigator.pop(context);
          switch (route) {
            case 'contact':
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ContactUsScreen()),
              );
              break;
            case 'support':
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SupportUsScreen()),
              );
              break;
            case 'logs':
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SqlLogsScreen()),
              );
              break;
            case 'about':
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutUsScreen()),
              );
              break;
            case 'privacy':
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
              );
              break;
            case 'profile':
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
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
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              slivers: [
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
                    child: _topflixChips(),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: _heroCard(slider),
                  ),
                ),
                if (_sectionsError != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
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
                        _rowHeader("New Releases", onSeeAll: () {}),
                        _emptyRow("No sections available"),
                      ],
                    ),
                  )
                else
                  SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final sec = _sectionsUi[index];
                        return Column(
                          children: [
                            _rowHeader(sec.title, onSeeAll: () {}),
                            _posterRow(sec.items),
                          ],
                        );
                      },
                      childCount: _sectionsUi.length,
                    ),
                  ),
                const SliverToBoxAdapter(child: SizedBox(height: 16)),
              ],
            ),
          );
        },
      ),

      bottomNavigationBar: BottomNavigationBar(
        backgroundColor: const Color(0xFF0B0F14),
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

  // ====================== UI PARTS ======================

  Widget _topflixChips() {
    return Row(
      children: [
        _chipBtn("Series"),
        const SizedBox(width: 10),
        _chipBtn("Films"),
        const SizedBox(width: 10),
        _chipMenu(),
      ],
    );
  }

  Widget _chipBtn(String text) {
    final selected = _chip == text;
    return InkWell(
      onTap: () => setState(() => _chip = text),
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white24),
          color: selected ? Colors.white12 : Colors.transparent,
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white24),
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              "Categories",
              style: TextStyle(
                  color: Colors.white, fontWeight: FontWeight.w600),
            ),
            SizedBox(width: 6),
            Icon(Icons.keyboard_arrow_down, color: Colors.white),
          ],
        ),
      ),
    );
  }

  // Hero card like screenshot
  // Widget _heroCard(List<HomeSliderItem> slider) {
  //   return ClipRRect(
  //     borderRadius: BorderRadius.circular(10),
  //     child: SizedBox(
  //       height: 400,
  //       child: PageView.builder(
  //         controller: _pageController,
  //         onPageChanged: (i) => setState(() => _currentSlide = i),
  //         itemCount: slider.length,
  //         itemBuilder: (_, index) {
  //           final s = slider[index];
  //           return Stack(
  //             fit: StackFit.expand,
  //             children: [
  //               Image.network(
  //                 _absUrl(s.backgroundImage),
  //                 fit: BoxFit.fill,
  //                 errorBuilder: (_, __, ___) =>
  //                     Container(color: Colors.black12),
  //               ),
  //               Container(
  //                 decoration: const BoxDecoration(
  //                   gradient: LinearGradient(
  //                     begin: Alignment.bottomCenter,
  //                     end: Alignment.topCenter,
  //                     colors: [Colors.black87, Colors.transparent],
  //                   ),
  //                 ),
  //               ),
  //               Positioned(
  //                 left: 0,
  //                 right: 0,
  //                 bottom: 14,
  //                 child: Column(
  //                   crossAxisAlignment: CrossAxisAlignment.center,
  //                   children: [
  //                     Text(
  //                       s.sliderTitle,
  //                       maxLines: 2,
  //                       overflow: TextOverflow.ellipsis,
  //                       textAlign: TextAlign.center,
  //                       style: const TextStyle(
  //                         color: Colors.white,
  //                         fontWeight: FontWeight.w800,
  //                         fontSize: 22,
  //                       ),
  //                     ),
  //                     const SizedBox(height: 10),
  //                     Text(
  //                       s.page_title,
  //                       textAlign: TextAlign.center,
  //                       style:
  //                           TextStyle(color: Colors.white.withOpacity(0.75)),
  //                     ),
  //                     const SizedBox(height: 10),
  //                     Row(
  //                       children: [
  //                         Expanded(
  //                           child: ElevatedButton.icon(
  //                             style: ElevatedButton.styleFrom(
  //                               backgroundColor: Colors.white,
  //                               foregroundColor: Colors.black,
  //                               padding:
  //                                   const EdgeInsets.symmetric(vertical: 12),
  //                               shape: RoundedRectangleBorder(
  //                                 borderRadius: BorderRadius.circular(5),
  //                               ),
  //                             ),
  //                             onPressed: () {
  //                               Navigator.push(
  //                                 context,
  //                                 MaterialPageRoute(
  //                                   builder: (_) => VideoPlayerScreen(
  //                                     videoId: s.videoId,
  //                                     title: s.sliderTitle,
  //                                   ),
  //                                 ),
  //                               );
  //                             },
  //                             icon: const Icon(Icons.play_arrow),
  //                             label: const Text(
  //                               "Play",
  //                               style: TextStyle(fontWeight: FontWeight.w800),
  //                             ),
  //                           ),
  //                         ),
  //                         const SizedBox(width: 12),
  //                         Expanded(
  //                           child: OutlinedButton.icon(
  //                             style: OutlinedButton.styleFrom(
  //                               foregroundColor: Colors.white,
  //                               side: BorderSide(
  //                                   color: Colors.white.withOpacity(0.25)),
  //                               padding:
  //                                   const EdgeInsets.symmetric(vertical: 12),
  //                               shape: RoundedRectangleBorder(
  //                                 borderRadius: BorderRadius.circular(10),
  //                               ),
  //                             ),
  //                             onPressed: () {
  //                               ScaffoldMessenger.of(context).showSnackBar(
  //                                 const SnackBar(
  //                                     content: Text("Added to My List")),
  //                               );
  //                             },
  //                             icon: const Icon(Icons.add),
  //                             label: const Text(
  //                               "My List",
  //                               style: TextStyle(fontWeight: FontWeight.w800),
  //                             ),
  //                           ),
  //                         ),
  //                       ],
  //                     ),
  //                   ],
  //                 ),
  //               ),
  //             ],
  //           );
  //         },
  //       ),
  //     ),
  //   );
  // }

  
  Widget _heroCard(List<HomeSliderItem> slider) {
  final screenHeight = MediaQuery.of(context).size.height;

  return ClipRRect(
    borderRadius: BorderRadius.circular(10),
    child: SizedBox(
      height: screenHeight * 0.45, // responsive height
      child: PageView.builder(
        controller: _pageController,
        onPageChanged: (i) => setState(() => _currentSlide = i),
        itemCount: slider.length,
        itemBuilder: (_, index) {
          final s = slider[index];
          return Stack(
            fit: StackFit.expand,
            children: [
              // Background Image
              Image.network(
                _absUrl(s.backgroundImage),
                fit: BoxFit.cover, // keeps aspect ratio
                errorBuilder: (_, __, ___) =>
                    Container(color: Colors.black12),
              ),

              // Gradient Overlay
              Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.bottomCenter,
                    end: Alignment.topCenter,
                    colors: [Colors.black87, Colors.transparent],
                  ),
                ),
              ),

              // Content
              Positioned(
                left: 16,
                right: 16,
                bottom: 20,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Slider Title
                    Text(
                      s.sliderTitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        fontSize: 21,
                      ),
                    ),
                    const SizedBox(height: 8),

                    // Page Subtitle
                    Text(
                      s.page_title,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.75),
                        fontSize: 15,
                        // fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Buttons Row
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(7),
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
                             icon: const Icon(
                            Icons.play_arrow,
                            size: 30,
                          ),
                            label: const Text(
                              "Play",
                              style: TextStyle(fontWeight: FontWeight.w900,fontSize: 15),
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
                              padding: const EdgeInsets.symmetric(vertical: 10),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(7),
                              ),
                            ),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text("Added to My List")),
                              );
                            },
                            icon: const Icon(
                            Icons.add,
                            size: 30,
                          ),
                            label: const Text(
                              "My List",
                              style: TextStyle(fontWeight: FontWeight.w900,fontSize: 15),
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
    ),
  );
}


  // Widget _rowHeader(String title, {required VoidCallback onSeeAll}) {
  //   return Padding(
  //     padding: const EdgeInsets.fromLTRB(12, 18, 12, 10),
  //     child: Row(
  //       children: [
  //         Expanded(
  //           child: Text(
  //             title,
  //             maxLines: 1,
  //             overflow: TextOverflow.ellipsis,
  //             style: const TextStyle(
  //               color: Colors.white,
  //               fontWeight: FontWeight.w800,
  //               fontSize: 18,
  //             ),
  //           ),
  //         ),
  //         TextButton(
  //           onPressed: onSeeAll,
  //           child: const Row(
  //             children: [
  //               Text("See all", style: TextStyle(color: Colors.white70)),
  //               SizedBox(width: 4),
  //               Icon(Icons.chevron_right, color: Colors.white70),
  //             ],
  //           ),
  //         ),
  //       ],
  //     ),
  //   );
  // }


Widget _rowHeader(String title, {required VoidCallback onSeeAll}) {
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
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
          ),
        ),
        InkWell(
          onTap: onSeeAll,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              children: const [
                Text(
                  "View All",
                  style: TextStyle(
                    color: Color(0xFFB58BFF), // purple-ish like screenshot
                    fontWeight: FontWeight.w600,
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


  // Widget _posterRow(List<HomeVideoItem> items) {
  //   if (items.isEmpty) return _emptyRow("No videos");

  //   return SizedBox(
  //     height: 170,
  //     child: ListView.builder(
  //       scrollDirection: Axis.horizontal,
  //       physics: const BouncingScrollPhysics(),
  //       padding: const EdgeInsets.symmetric(horizontal: 12),
  //       itemCount: items.length,
  //       itemBuilder: (_, index) {
  //         final v = items[index];
  //         final bg = _thumbToBg(v.thumb);

  //         return Padding(
  //           padding: const EdgeInsets.only(right: 10),
  //           child: _posterCard(
  //             videoId: v.id,
  //             title: v.title,
  //             backgroundUrl: bg,
  //             onTap: () {
  //               Navigator.push(
  //                 context,
  //                 MaterialPageRoute(
  //                   builder: (_) => VideoPlayerScreen(
  //                     title: v.title,
  //                     youtubeId: v.youtubeId,
  //                     mp4Url: v.mp4Url,
  //                     videoId: v.id,
  //                   ),
  //                 ),
  //               );
  //             },
  //           ),
  //         );
  //       },
  //     ),
  //   );
  // }
  Widget _posterRow(List<HomeVideoItem> items) {
  if (items.isEmpty) return _emptyRow("No videos");

  return SizedBox(
    height: 235, // image + title + views (screenshot feel)
    child: ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(width: 14),
      itemBuilder: (_, index) {
        final v = items[index];
        final bg = _thumbToBg(v.thumb);

        // NOTE: views agar aapke model me nahi hain, null rehne dein.
        // Agar future me add karain to yahan pass kar dena.
        return _posterCard(
          videoId: v.id,
          title: v.title,
          backgroundUrl: bg,
          viewsText: null, // e.g. "${v.views} views" (agar aapke model me ho)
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


  // Widget _posterCard({
  //   required int videoId,
  //   required String title,
  //   required String backgroundUrl,
  //   required VoidCallback onTap,
  // }) {
  //   final uid = _activeUserId;

  //   return InkWell(
  //     onTap: onTap,
  //     borderRadius: BorderRadius.circular(12),
  //     child: SizedBox(
  //       width: 110,
  //       child: Stack(
  //         children: [
  //           ClipRRect(
  //             borderRadius: BorderRadius.circular(12),
  //             child: AspectRatio(
  //               aspectRatio: 2 / 3,
  //               child: Image.network(
  //                 backgroundUrl,
  //                 fit: BoxFit.cover,
  //                 errorBuilder: (_, __, ___) => Container(
  //                   color: Colors.white10,
  //                   alignment: Alignment.center,
  //                   child: const Icon(Icons.image_not_supported_outlined,
  //                       color: Colors.white54),
  //                 ),
  //               ),
  //             ),
  //           ),
  //           Positioned(
  //             top: 8,
  //             right: 8,
  //             child: (uid == null)
  //                 ? const SizedBox.shrink()
  //                 : FutureBuilder<bool>(
  //                     future: DBHelper.isLiked(uid, videoId),
  //                     builder: (_, snap) {
  //                       final liked = snap.data == true;
  //                       return InkWell(
  //                         onTap: () async {
  //                           await DBHelper.setLike(
  //                             userid: uid,
  //                             videoId: videoId,
  //                             liked: !liked,
  //                           );
  //                           if (mounted) setState(() {});
  //                         },
  //                         child: Container(
  //                           padding: const EdgeInsets.all(6),
  //                           decoration: BoxDecoration(
  //                             color: Colors.black45,
  //                             borderRadius: BorderRadius.circular(18),
  //                           ),
  //                           child: Icon(
  //                             liked ? Icons.favorite : Icons.favorite_border,
  //                             size: 18,
  //                             color: liked ? Colors.redAccent : Colors.white,
  //                           ),
  //                         ),
  //                       );
  //                     },
  //                   ),
  //           ),
  //         ],
  //       ),
  //     ),
  //   );
  // }

Widget _posterCard({
  required int videoId,
  required String title,
  required String backgroundUrl,
  required VoidCallback onTap,
  String? viewsText, // optional
}) {
  final uid = _activeUserId;

  return InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: SizedBox(
      width: 260, // wide card like screenshot
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // THUMB
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Image.network(
                    backgroundUrl,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => Container(
                      color: Colors.white10,
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.image_not_supported_outlined,
                        color: Colors.white54,
                      ),
                    ),
                  ),
                  // subtle bottom gradient (nice readability)
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withOpacity(0.45),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),

                  // LIKE (top-right) same as your old code
                  if (uid != null)
                    Positioned(
                      top: 10,
                      right: 10,
                      child: FutureBuilder<bool>(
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
                              padding: const EdgeInsets.all(7),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.35),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.12),
                                ),
                              ),
                              child: Icon(
                                liked ? Icons.favorite : Icons.favorite_border,
                                size: 18,
                                color: liked ? Colors.redAccent : Colors.white,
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

          const SizedBox(height: 10),

          // TITLE
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w700,
              fontSize: 16,
              height: 1.2,
            ),
          ),

          const SizedBox(height: 6),

          // VIEWS (optional) like screenshot "32,000 views"
          if (viewsText != null && viewsText.trim().isNotEmpty)
            Text(
              viewsText,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: Colors.white.withOpacity(0.55),
                fontSize: 13,
                fontWeight: FontWeight.w500,
              ),
            ),
        ],
      ),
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
            Text(
              msg,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white),
            ),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: onRetry, child: const Text("Retry")),
          ],
        ),
      ),
    );
  }

  Widget _errorInline(String msg) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Text(
        msg,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white70),
      ),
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

/// ✅ TOP-LEVEL helper (must be outside _HomeScreenState)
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
    title: Text(
      title,
      style: TextStyle(color: color, fontWeight: FontWeight.w700),
    ),
    trailing: const Icon(Icons.chevron_right, color: Colors.white54),
    onTap: onTap,
  );
}

/// ✅ More Screen (full-page slide up)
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
        title: const Text(
          "More",
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
        children: [
          // Profile header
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
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (_) => const ProfileScreen()),
                    );
                  },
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
          Divider(color: Colors.white.withOpacity(0.12)),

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
