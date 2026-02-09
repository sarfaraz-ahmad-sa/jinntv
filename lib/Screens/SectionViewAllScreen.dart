import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'home_models.dart';
import 'video_player_screen.dart';
import 'MyPlayListScreen.dart';
import '../db/db_helper.dart';

class SectionViewAllScreen extends StatefulWidget {
  final String title; // e.g. "New Releases"
  final List<HomeVideoItem> items;
  final String Function(String) thumbToBg;

  const SectionViewAllScreen({
    super.key,
    required this.title,
    required this.items,
    required this.thumbToBg,
  });

  @override
  State<SectionViewAllScreen> createState() => _SectionViewAllScreenState();
}

class _SectionViewAllScreenState extends State<SectionViewAllScreen> {
  static const Color _bg = Color(0xFF0B0F14);
  static const Color _accent = Color(0xFFE50914);

  bool _grid = true;

  // ✅ inline search (no modal)
  bool _searching = false;
  String _q = '';
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: _q);
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  void _toggleSearch([bool? v]) {
    setState(() {
      _searching = v ?? !_searching;
      if (_searching) {
        _searchCtrl.text = _q;
        _searchCtrl.selection = TextSelection.fromPosition(
          TextPosition(offset: _searchCtrl.text.length),
        );
      }
    });
  }

  void _applySearch(String v) {
    setState(() => _q = v);
  }

  // ---------- helpers ----------
  Widget _netImage(String url, {BoxFit fit = BoxFit.cover}) {
    if (url.trim().isEmpty) return Container(color: Colors.white10);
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
        child: const Icon(Icons.image_not_supported_outlined, color: Colors.white54),
      ),
    );
  }

  void _open(HomeVideoItem v) {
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
  }

  List<HomeVideoItem> get _filtered {
    final q = _q.trim().toLowerCase();
    if (q.isEmpty) return widget.items;
    return widget.items.where((v) => v.title.toLowerCase().contains(q)).toList();
  }

  // If your model has views, it will show. Otherwise returns ''.
  String _viewsText(HomeVideoItem v) {
    try {
      final dyn = v as dynamic;
      final views = dyn.views ?? dyn.viewCount ?? dyn.totalViews ?? dyn.total_views;
      if (views == null) return '';
      if (views is int) return '${_formatNum(views)} views';
      final s = views.toString().trim();
      if (s.isEmpty) return '';
      return s.toLowerCase().contains('view') ? s : '$s views';
    } catch (_) {
      return '';
    }
  }

  String _formatNum(int n) {
    final s = n.toString();
    final out = StringBuffer();
    for (int i = 0; i < s.length; i++) {
      final left = s.length - i;
      out.write(s[i]);
      if (left > 1 && left % 3 == 1) out.write(',');
    }
    return out.toString();
  }

  // Duration badge text (if you don’t have duration in API, keep static or empty)
  String _durationText(HomeVideoItem v) {
    try {
      final dyn = v as dynamic;
      final d = dyn.duration ?? dyn.durationText ?? dyn.length ?? dyn.videoLength;
      if (d == null) return ' ';
      final s = d.toString().trim();
      return s.isEmpty ? ' ' : s;
    } catch (_) {
      return ' ';
    }
  }

  void _openVideoMenu(HomeVideoItem v) {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF121417),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 4,
                width: 44,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),

              // ✅ Add to Mylist (DB save, user-wise)
              ListTile(
                leading: const Icon(Icons.playlist_add, color: Colors.white),
                title: const Text("Add to Mylist",
                    style: TextStyle(color: Colors.white)),
                onTap: () async {
                  Navigator.pop(context);

                  final userId = await DBHelper.currentUserId();
                  final ok = await DBHelper.addToPlaylist(
                    userId: userId,
                    videoId: v.id.toString(),
                    title: v.title,
                    thumb: v.thumb,
                    youtubeId: v.youtubeId,
                    mp4Url: v.mp4Url,
                  );

                  if (!context.mounted) return;

                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content:
                          Text(ok ? "Added to Mylist" : "Already in Mylist"),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),

              // ✅ Open My Play List
              ListTile(
                leading:
                    const Icon(Icons.playlist_play_rounded, color: Colors.white),
                title: const Text("Open My Play List",
                    style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const MyPlayListScreen()),
                  );
                },
              ),

              ListTile(
                leading: const Icon(Icons.share_outlined, color: Colors.white),
                title:
                    const Text("Share", style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _youtubeList(List<HomeVideoItem> data) {
    return ListView.separated(
      key: const ValueKey('yt_list'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      itemCount: data.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _ytListTile(data[i]),
    );
  }

  Widget _ytListTile(HomeVideoItem v) {
    final poster = widget.thumbToBg(v.thumb);
    final views = _viewsText(v);
    final dur = _durationText(v);

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _open(v),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 150,
              height: 84,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _netImage(poster),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black.withOpacity(0.22), Colors.transparent],
                      ),
                    ),
                  ),
                  const Center(
                    child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 34),
                  ),
                  if (dur.trim().isNotEmpty)
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.75),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          dur,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    v.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    views.isNotEmpty ? views : "JinnTV • Recommended",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.65),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ),
          InkWell(
            onTap: () => _openVideoMenu(v),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(Icons.more_vert, color: Colors.white.withOpacity(0.75), size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _youtubeGrid(List<HomeVideoItem> data, int crossAxisCount) {
    return GridView.builder(
      key: const ValueKey('yt_grid'),
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 8,
      ),
      itemCount: data.length,
      itemBuilder: (_, i) => _ytGridCard(data[i]),
    );
  }

  Widget _ytGridCard(HomeVideoItem v) {
    final poster = widget.thumbToBg(v.thumb);
    final views = _viewsText(v);
    final dur = _durationText(v);

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _open(v),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _netImage(poster),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [Colors.black.withOpacity(0.25), Colors.transparent],
                      ),
                    ),
                  ),
                  const Center(
                    child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 38),
                  ),
                  if (dur.trim().isNotEmpty)
                    Positioned(
                      right: 8,
                      bottom: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.75),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          dur,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 15),
          Text(
            v.title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            views.isNotEmpty ? views : "JinnTV",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withOpacity(0.65),
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.live_tv_rounded, size: 46, color: Colors.white.withOpacity(0.35)),
            const SizedBox(height: 12),
            Text(
              _q.trim().isEmpty ? 'No videos found' : 'No results for "$_q"',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _q.trim().isEmpty
                  ? 'Try again later or check your connection.'
                  : 'Try a different keyword.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white54,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _toggleSearch(true),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white10),
                ),
                child: const Text(
                  'Searchs',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final data = _filtered;
    final crossAxisCount = w >= 900 ? 4 : (w >= 650 ? 3 : 2);

    return Scaffold(
      backgroundColor: _bg,
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverAppBar(
            backgroundColor: Colors.black,
            pinned: true,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            titleSpacing: 0,
            title: _searching
                ? Container(
                    height: 40,
                    margin: const EdgeInsets.only(right: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: TextField(
                      controller: _searchCtrl,
                      autofocus: true,
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                      cursorColor: Colors.white,
                      textInputAction: TextInputAction.search,
                      decoration: InputDecoration(
                        hintText: 'Search in ${widget.title}...',
                        hintStyle: const TextStyle(color: Colors.white38),
                        border: InputBorder.none,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        suffixIcon: _q.trim().isEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, color: Colors.white70),
                                onPressed: () => _toggleSearch(false),
                              )
                            : IconButton(
                                icon: const Icon(Icons.clear_rounded, color: Colors.white70),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  _applySearch('');
                                },
                              ),
                      ),
                      onChanged: (v) => _applySearch(v.trim()),
                      onSubmitted: (_) => _toggleSearch(false),
                    ),
                  )
                : Row(
                    children: [
                      Image.asset('assets/images/jinn-tv-logo.png', height: 40),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          widget.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                          ),
                        ),
                      ),
                    ],
                  ),
            actions: [
              IconButton(
                tooltip: _grid ? 'List view' : 'Grid view',
                onPressed: () => setState(() => _grid = !_grid),
                icon: Icon(
                  _grid ? Icons.view_agenda_rounded : Icons.grid_view_rounded,
                  color: Colors.white,
                ),
              ),
              IconButton(
                tooltip: _searching ? 'Close search' : 'Search',
                onPressed: () => _toggleSearch(),
                icon: Icon(
                  _searching ? Icons.close_rounded : Icons.search_rounded,
                  color: Colors.white,
                ),
              ),
            ],
          ),
        ],
        body: data.isEmpty
            ? _emptyState()
            : AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: !_grid ? _youtubeGrid(data, crossAxisCount) : _youtubeList(data),
              ),
      ),
    
    );
  }
}
