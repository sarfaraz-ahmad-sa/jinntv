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

  Future<HomeResponse>? _futureHome;                 // slider
  Future<HomeSectionsResponse>? _futureSections;     // sections

  int _sliderCount = 0;

  static const String _base = "https://www.jinntv.com/";
  // NOTE: thumb files usually live here (adjust if your real folder differs)
  static const String _thumbBase = "https://www.jinntv.com/jinn-tv-admin/uploads/videos/thumbs/";

  @override
  void initState() {
    super.initState();
    _pageController = PageController();

    repo = HomeRepository(ApiClient(baseUrl: "https://www.jinntv.com"));

    _futureHome = repo.fetchHome();
    _futureSections = repo.fetchHomeSections();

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

  void _reload() {
    setState(() {
      _futureHome = repo.fetchHome();
      _futureSections = repo.fetchHomeSections();
    });
  }

  // --- helpers ---
  String _absUrl(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return '';
    final u = Uri.tryParse(s);
    if (u != null && u.hasScheme) return s;
    return Uri.parse(_base).resolve(s).toString();
  }

  /// ✅ thumb filename/path ko background image URL banata hai
  String _thumbToBg(String thumb) {
    final t = thumb.trim();
    if (t.isEmpty) return '';

    // already absolute?
    final u = Uri.tryParse(t);
    if (u != null && u.hasScheme) return t;

    // if API returns path like "03/xxx.jpg" treat it as under thumbs folder
    return _thumbBase + t;
  }

  // ================= LOGOUT =================
  void _logout(BuildContext context) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Logout'),
        content: const Text('Are you sure you want to logout?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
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
            return _errorBlock("${homeSnap.error}");
          }

          final slider = homeSnap.data?.slider ?? [];
          if (slider.isEmpty) return _emptyBlock("Home slider empty");

          _sliderCount = slider.length;
          _currentSlide = _currentSlide % slider.length;

          // ✅ now sections future inside
          return FutureBuilder<HomeSectionsResponse>(
            future: _futureSections,
            builder: (context, secSnap) {
              if (secSnap.connectionState != ConnectionState.done) {
                // slider show, sections loading...
                return ListView(
                  children: [
                    _bannerSlider(slider),
                    _dotsIndicator(context, slider.length),
                    const SizedBox(height: 24),
                    const Center(child: CircularProgressIndicator()),
                  ],
                );
              }

              if (secSnap.hasError) {
                // slider works, sections failed -> still show slider + retry
                return ListView(
                  children: [
                    _bannerSlider(slider),
                    _dotsIndicator(context, slider.length),
                    const SizedBox(height: 16),
                    _errorInline("${secSnap.error}"),
                    const SizedBox(height: 16),
                    Center(child: ElevatedButton(onPressed: _reload, child: const Text("Retry"))),
                  ],
                );
              }

              final sections = secSnap.data?.sections ?? [];

              return ListView(
                children: [
                  _bannerSlider(slider),
                  _dotsIndicator(context, slider.length),

                  // ✅ sections dynamic
                  if (sections.isNotEmpty) ...[
                    for (final sec in sections) ...[
                      _section(context, sec.title),
                      _videoRowFromSection(sec.items),
                    ]
                  ] else ...[
                    _section(context, "New Releases"),
                    _emptyRow("No sections from API"),
                  ]
                ],
              );
            },
          );
        },
      ),

      // bottomNavigationBar: BottomNavigationBar(
      //   currentIndex: _currentIndex,
      //   onTap: (i) => setState(() => _currentIndex = i),
      //   selectedItemColor: Theme.of(context).colorScheme.primary,
      //   unselectedItemColor: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6),
      //   items: const [
      //     BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
      //     BottomNavigationBarItem(icon: Icon(Icons.search), label: 'Search'),
      //     BottomNavigationBarItem(icon: Icon(Icons.info_outline), label: 'About'),
      //     BottomNavigationBarItem(icon: Icon(Icons.favorite_border), label: 'Support'),
      //     BottomNavigationBarItem(icon: Icon(Icons.person_outline), label: 'Profile'),
      //   ],
      // ),

      // ======= REPLACE ONLY YOUR bottomNavigationBar WITH THIS MERGED CODE =======

bottomNavigationBar: BottomNavigationBar(
  currentIndex: _currentIndex,
  onTap: (i) {
    setState(() => _currentIndex = i);

    // Home
    if (i == 0) return;

    Widget page;
    switch (i) {
      case 1:
        // TODO: Replace with your actual Search screen widget
        // page = const SearchScreen();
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

    Navigator.push(context, MaterialPageRoute(builder: (_) => page)).then((_) {
      if (mounted) setState(() => _currentIndex = 0); // back to Home tab highlight
    });
  },
  selectedItemColor: Theme.of(context).colorScheme.primary,
  unselectedItemColor: Theme.of(context).textTheme.bodySmall?.color?.withOpacity(0.6),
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
  Widget _errorBlock(String msg) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(msg, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _reload, child: const Text("Retry")),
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

  Widget _emptyBlock(String msg) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(msg),
          const SizedBox(height: 10),
          ElevatedButton(onPressed: _reload, child: const Text("Reload")),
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
                  // ✅ IMPORTANT: slider item has videoId (actual)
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
                  errorBuilder: (_, __, ___) => Container(color: Colors.black12),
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
            child: Text('View All', style: TextStyle(color: Theme.of(context).colorScheme.primary)),
          ),
        ],
      ),
    );
  }

  /// ✅ sections items show as cards with BACKGROUND IMAGE (thumb)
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
            backgroundUrl: bg,
            title: v.title,
            onTap: () {

              Navigator.push(
  context,
  MaterialPageRoute(
    builder: (_) => VideoPlayerScreen(
      title: v.title,
      youtubeId: v.youtubeId,   // like "snZyBAICmyU"
      mp4Url: v.mp4Url,         // agar ho
      videoId: v.id,            // optional
    ),
  ),
);

            },
          );
        },
      ),
    );
  }

  /// ✅ card is "background image" style like Netflix thumbnails
  Widget _videoCard({
    required String backgroundUrl,
    required String title,
    required VoidCallback onTap,
  }) {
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
                    // dark gradient bottom for readability
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Colors.black54, Colors.transparent],
                        ),
                      ),
                    ),
                    // play icon overlay (optional)
                    const Center(
                      child: Icon(Icons.play_circle_fill, size: 44, color: Colors.white70),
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
