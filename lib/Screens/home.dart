// lib/Screens/home.dart
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:url_launcher/url_launcher.dart';

import 'privacy_policy.dart';
import 'profile.dart';
import 'sql_logs_screen.dart';
import 'login.dart';
import 'ContactUs.dart';
import 'SupportUs.dart';
import 'AboutUs.dart';
import 'video_player_screen.dart';
import 'SearchScreen.dart';
import 'home_models.dart';
import 'SectionViewAllScreen.dart';

import 'widgets/sidebar.dart';
import 'widgets/More_menu.dart';

import 'api_client.dart';
import 'home_repo.dart';
import '../db/db_helper.dart';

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

  /// ✅ Hero ke niche sirf tab show hoga jab API me `below_slider_ad` ho
  HomeAdItem? _belowSliderAd;
  bool _hasBelowSliderAd = false;

  late final HomeRepository repo;
  Future<HomeResponse>? _futureHome;

  int _sliderCount = 0;

  List<HomeSection> _sectionsUi = [];
  bool _loadingSections = true;
  String? _sectionsError;

  String? _activeUserId;

  String _chip = "All";

  // ✅ Catalog Categories (YouTube style chips)
  List<CatalogCategory> _catalogCats = [];
  bool _catalogLoading = false;
  String? _catalogError;

  int _selectedCategoryId = 0; // 0 = All
  List<HomeVideoItem> _categoryItems = []; // selected category videos

  static const Color _bg = Color(0xFF0B0F14);
  static const Color _appBar = Color(0xFF0F1723);
  static const Color _accent = Color(0xFFB58BFF);

  static const ScrollPhysics _netPhysics = ClampingScrollPhysics();

  static const String _base = "https://www.jinntv.com/";
  static const String _thumbBase =
      "https://www.jinntv.com/jinn-tv-admin/uploads/videos/thumbs/";

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    // ✅ keep your baseUrl style
    repo = HomeRepository(ApiClient(baseUrl: "https://www.jinntv.com"));

    _futureHome = repo.fetchHomeWithLog();

    _initUser();
    _loadCacheThenRefresh();

    // ✅ NEW: load categories for chips
    _loadCatalogCategories();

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

    // Optional: refresh categories too
    await _loadCatalogCategories();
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

  double _adHeightFromSize(String size, double screenW) {
    final s = size.trim().toLowerCase();
    final parts = s.split('x');
    if (parts.length != 2) return 60;

    final w = double.tryParse(parts[0]) ?? 970;
    final h = double.tryParse(parts[1]) ?? 90;

    final availableW = screenW - 16;
    return availableW * (h / w);
  }

  Widget _netImage(String url, {BoxFit fit = BoxFit.cover}) {
    return CachedNetworkImage(
      imageUrl: url,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 120),
      memCacheWidth: 900,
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
    if (secs.isEmpty) return <HomeSection>[];

    final futures = secs.map((s) async {
      final key = (s['section_key'] ?? '').toString();
      final title = (s['title'] ?? '').toString();
      final vids = await DBHelper.fetchCachedVideosBySection(key, limit: 30);

      return HomeSection(
        key: key,
        title: title,
        items: vids.map(_videoFromMap).toList(),
        ads: const <HomeAdItem>[],
      );
    }).toList();

    return Future.wait(futures);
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

      final below = resp.belowSliderAd;
      setState(() {
        _sectionsUi = resp.sections;
        _loadingSections = false;
        _sectionsError = null;

        _belowSliderAd = below;
        _hasBelowSliderAd = below != null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loadingSections = false;
        _sectionsError = e.toString();
      });
    }
  }

  // ✅ NEW: Load categories from catalog API
Future<void> _loadCatalogCategories() async {
  try {
    final resp = await repo.fetchCatalog(categoryId: 0, q: "");
    if (!mounted) return;

    final filtered = resp.categories.where((c) => c.items.isNotEmpty).toList();
    filtered.sort((a, b) => b.items.length.compareTo(a.items.length));

    setState(() {
      _catalogCats = filtered;
      _catalogError = null;
    });
  } catch (e) {
    if (!mounted) return;
    setState(() => _catalogError = e.toString());
  }
}




  // ✅ NEW: Select category like YouTube
  Future<void> _selectCategory(int categoryId, String label) async {
    setState(() {
      _selectedCategoryId = categoryId;
      _chip = label;
      _catalogLoading = true;
      _catalogError = null;
      _categoryItems = [];
    });

    // All => show normal home sections
    if (categoryId == 0) {
      setState(() => _catalogLoading = false);
      return;
    }

    try {
      final resp = await repo.fetchCatalog(categoryId: categoryId, q: "");
      if (!mounted) return;

      CatalogCategory? cat;
      for (final c in resp.categories) {
        if (c.id == categoryId) {
          cat = c;
          break;
        }
      }
      cat ??= resp.categories.isNotEmpty ? resp.categories.first : null;

      final items = (cat?.items ?? const <Map<String, dynamic>>[])
          .map((m) => _videoFromMap(m))
          .toList();

      setState(() {
        _categoryItems = items;
        _catalogLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _catalogLoading = false;
        _catalogError = e.toString();
      });
    }
  }

  /// ✅ Hero/Slider ke niche ad (sirf below_slider_ad)
  Widget _belowHeroAd() {
    if (!_hasBelowSliderAd || _belowSliderAd == null) {
      return const SizedBox.shrink();
    }

    final ad = _belowSliderAd!;
    final screenW = MediaQuery.of(context).size.width;
    final h = ad.size.trim().isEmpty ? 60.0 : _adHeightFromSize(ad.size, screenW);

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: GestureDetector(
        onTap: () async {
          final link = ad.link.trim();
          if (link.isEmpty) return;
          final url = Uri.tryParse(link);
          if (url != null && await canLaunchUrl(url)) {
            await launchUrl(url, mode: LaunchMode.externalApplication);
          }
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            color: Colors.black,
            padding: const EdgeInsets.all(8),
            child: CachedNetworkImage(
              imageUrl: ad.image,
              height: h,
              fit: BoxFit.contain,
              placeholder: (_, __) => SizedBox(
                height: h,
                child: const Center(
                  child: SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                ),
              ),
              errorWidget: (_, __, ___) => SizedBox(height: h),
            ),
          ),
        ),
      ),
    );
  }

  /// ✅ Section ke niche ads (sections[i].ads)
  Widget _sectionAds(List<HomeAdItem> ads) {
    if (ads.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(9, 0, 9, 0),
      child: Column(
        children: ads.map((ad) {
          final screenW = MediaQuery.of(context).size.width;
          final h = ad.size.trim().isEmpty ? 60.0 : _adHeightFromSize(ad.size, screenW);

          return GestureDetector(
            onTap: () async {
              final link = ad.link.trim();
              if (link.isEmpty) return;
              final url = Uri.tryParse(link);
              if (url != null && await canLaunchUrl(url)) {
                await launchUrl(url, mode: LaunchMode.externalApplication);
              }
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                color: Colors.transparent,
                padding: const EdgeInsets.all(8),
                margin: const EdgeInsets.only(bottom: 10),
                child: CachedNetworkImage(
                  imageUrl: ad.image,
                  height: h,
                  fit: BoxFit.contain,
                  placeholder: (_, __) => SizedBox(
                    height: h,
                    child: const Center(
                      child: SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ),
                    ),
                  ),
                  errorWidget: (_, __, ___) => SizedBox(height: h),
                ),
              ),
            ),
          );
        }).toList(),
      ),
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

  void _openViewAll(HomeSection sec) {
    Navigator.of(context).push(
      _netflixRoute(
        SectionViewAllScreen(
          title: sec.title,
          items: sec.items,
          thumbToBg: _thumbToBg,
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
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ContactUsScreen()));
              break;
            case 'support':
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SupportUsScreen()));
              break;
            case 'logs':
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SqlLogsScreen()));
              break;
            case 'about':
              Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutUsScreen()));
              break;
            case 'privacy':
              Navigator.push(context, MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()));
              break;
            case 'profile':
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()));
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
                  leadingWidth: 145,
                  leading: Builder(
                    builder: (context) => IconButton(
                      icon: Image.asset('assets/images/jinn-tv-logo.png', height: 40),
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

                // ✅ YouTube style categories row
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

                if (_hasBelowSliderAd && _belowSliderAd != null)
                  SliverToBoxAdapter(child: _belowHeroAd()),

                // ✅ Category mode OR normal sections
                if (_catalogError != null)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      child: _errorInline(_catalogError!),
                    ),
                  ),

                if (_catalogLoading)
                  const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  )
                else if (_selectedCategoryId != 0)
                  SliverToBoxAdapter(
                    child: Column(
                      children: [
                        _rowHeaderText(_chip, onSeeAll: () {}),
                        _categoryItems.isEmpty
                            ? _emptyRow("No videos in this category")
                            : _posterRow(_categoryItems),
                      ],
                    ),
                  )
                else ...[
                  if (_sectionsError != null)
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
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

                              isTop10 ? _top10Row(sec.items) : _posterRow(sec.items),
                              if (sec.ads.isNotEmpty) ...[
                                const SizedBox(height: 14),
                                Padding(
                                  padding: const EdgeInsets.fromLTRB(15, 0, 12, 2),
                                  child: Align(
                                    alignment: Alignment.centerLeft,
                                    child: Text(
                                      "Advertisements",
                                      style: TextStyle(
                                        color: Colors.white.withOpacity(0.85),
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                ),
                                _sectionAds(sec.ads),
                              ],
                            ],
                          );
                        },
                        childCount: _sectionsUi.length,
                      ),
                    ),
                ],

                const SliverToBoxAdapter(child: SizedBox(height: 18)),
              ],
            ),
          );
        },
      ),
    );
  }
Widget _topflixChips() {
  const topCount = 4;
  final top = _catalogCats.take(topCount).toList();

  return SizedBox(
    height: 32,
    child: Row(
      children: [
        // ✅ left scroll chips
        Expanded(
          child: ListView(
            scrollDirection: Axis.horizontal,
            physics: _netPhysics,
            padding: const EdgeInsets.only(left: 10, right: 8),
            children: [
              _chipBtnDyn(
                "All",
                isSelected: _selectedCategoryId == 0,
                onTap: () => _selectCategory(0, "All"),
                isPrimary: true,
              ),
              const SizedBox(width: 8),
              ...top.expand((c) => [
                    _chipBtnDyn(
                      c.name,
                      isSelected: _selectedCategoryId == c.id,
                      onTap: () => _selectCategory(c.id, c.name),
                    ),
                    const SizedBox(width: 8),
                  ]),
            ],
          ),
        ),

        Padding(
          padding: const EdgeInsets.only(right: 10),
          child: (_catalogCats.length > topCount)
              ? _moreButtonFixed()
              : const SizedBox.shrink(),
        ),
      ],
    ),
  );
}




  Widget _chipBtnDyn(
    String text, {
    required bool isSelected,
    required VoidCallback onTap,
    bool isPrimary = false,
  }) {
    final bgColor = isSelected
        ? Colors.white
        : (isPrimary ? const Color(0xFF1E293B) : const Color(0xFF111827));

    final txtColor = isSelected ? Colors.black : Colors.white;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: isSelected ? Colors.transparent : Colors.white12,
            width: 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.22),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  )
                ]
              : null,
        ),
        child: Text(
          text,
          style: TextStyle(
            color: txtColor,
            fontWeight: FontWeight.w800,
            fontSize: 13,
            height: 1,
          ),
        ),
      ),
    );
  }

  Widget _chipHint(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        text,
        style: TextStyle(
          color: Colors.white.withOpacity(0.75),
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    );
  }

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
                      child: _netImage(_absUrl(s.backgroundImage), fit: BoxFit.cover),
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
                                    padding: const EdgeInsets.symmetric(vertical: 11),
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
                                  icon: const Icon(Icons.play_arrow, size: 26),
                                  label: const Text(
                                    "Play",
                                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    foregroundColor: Colors.white,
                                    side: BorderSide(color: Colors.white.withOpacity(0.25)),
                                    padding: const EdgeInsets.symmetric(vertical: 11),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                  ),
                                  onPressed: () {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text("Added to My List")),
                                    );
                                  },
                                  icon: const Icon(Icons.add, size: 26),
                                  label: const Text(
                                    "My List",
                                    style: TextStyle(fontWeight: FontWeight.w900, fontSize: 15),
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

  // ✅ your existing row widgets remain same (no changes)
  Widget _rowHeader(HomeSection sec, {required VoidCallback onSeeAll}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 10, 8, 3),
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
                fontSize: 18,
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            child: Row(
              children: const [
                Text(
                  "All",
                  style: TextStyle(
                    color: _accent,
                    fontWeight: FontWeight.w700,
                  ),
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


void _openAllCategoriesSheet() {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0B0F14),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
    ),
    builder: (_) {
      String q = "";
      return StatefulBuilder(
        builder: (context, setSheet) {
          final list = _catalogCats.where((c) {
            if (q.trim().isEmpty) return true;
            return c.name.toLowerCase().contains(q.toLowerCase());
          }).toList();

          return SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                left: 14,
                right: 14,
                top: 12,
                bottom: MediaQuery.of(context).viewInsets.bottom + 14,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 46,
                    height: 5,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(100),
                    ),
                  ),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          "All Categories",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close, color: Colors.white70),
                      )
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    onChanged: (v) => setSheet(() => q = v),
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: "Search category...",
                      hintStyle: TextStyle(color: Colors.white.withOpacity(0.45)),
                      prefixIcon: const Icon(Icons.search, color: Colors.white54),
                      filled: true,
                      fillColor: const Color(0xFF111827),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      itemCount: list.length + 1,
                      separatorBuilder: (_, __) => Divider(
                        height: 1,
                        color: Colors.white.withOpacity(0.06),
                      ),
                      itemBuilder: (_, i) {
                        if (i == 0) {
                          final selected = _selectedCategoryId == 0;
                          return ListTile(
                            dense: true,
                            title: Text(
                              "All",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                              ),
                            ),
                            trailing: selected
                                ? const Icon(Icons.check, color: Colors.white)
                                : null,
                            onTap: () {
                              Navigator.pop(context);
                              _selectCategory(0, "All");
                            },
                          );
                        }

                        final c = list[i - 1];
                        final selected = _selectedCategoryId == c.id;

                        return ListTile(
                          dense: true,
                          title: Text(
                            c.name,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                            ),
                          ),
                          subtitle: Text(
                            "${c.items.length} videos",
                            style: TextStyle(color: Colors.white.withOpacity(0.45), fontSize: 12),
                          ),
                          trailing: selected
                              ? const Icon(Icons.check, color: Colors.white)
                              : const Icon(Icons.chevron_right, color: Colors.white38),
                          onTap: () {
                            Navigator.pop(context);
                            _selectCategory(c.id, c.name);
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      );
    },
  );
}

Widget _moreButtonFixed() {
  return InkWell(
    onTap: _openAllCategoriesSheet,
    borderRadius: BorderRadius.circular(22),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 9),
      decoration: BoxDecoration(
        color: const Color(0xFF111827),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: Colors.white12),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.apps,
            size: 16,
            color: Colors.white,
          ),
          SizedBox(width: 8),
          Text(
            "",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 13,
              height: 1,
            ),
          ),
        ],
      ),
    ),
  );
}



Widget _moreChip() {
  return InkWell(
    onTap: _openAllCategoriesSheet,
    borderRadius: BorderRadius.circular(22),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: Colors.redAccent, // ✅ debug color
        borderRadius: BorderRadius.circular(22),
      ),
      child: const Text(
        "MORE",
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
      ),
    ),
  );
}



  Widget _posterRow(List<HomeVideoItem> items) {
    if (items.isEmpty) return _emptyRow("No videos");
    return SizedBox(
      height: 130,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: _netPhysics,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) {
          final v = items[index];
          final bg = _thumbToBg(v.thumb);
          return _posterCard(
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
    required String title,
    required String backgroundUrl,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SizedBox(
        width: 185,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: AspectRatio(
                aspectRatio: 15 / 8,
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
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w400,
                fontSize: 12,
                height: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }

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
    required String backgroundUrl,
    required int rank,
    required VoidCallback onTap,
  }) {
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
            Text(msg, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white)),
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
