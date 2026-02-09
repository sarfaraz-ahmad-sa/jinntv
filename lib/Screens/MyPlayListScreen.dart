import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import '../db/db_helper.dart';
import 'video_player_screen.dart';

class MyPlayListScreen extends StatefulWidget {
  const MyPlayListScreen({super.key});

  @override
  State<MyPlayListScreen> createState() => _MyPlayListScreenState();
}

class _MyPlayListScreenState extends State<MyPlayListScreen> {
  static const bg = Color(0xFF0B0F14);

  bool _loading = true;
  List<Map<String, dynamic>> _rows = [];
  late String _userId;

  // ✅ UI controls
  bool _grid = false; // list default
  bool _searching = false;
  String _q = '';
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController(text: _q);
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    _userId = await DBHelper.currentUserId();
    final data = await DBHelper.getPlaylist(_userId);
    if (!mounted) return;
    setState(() {
      _rows = data;
      _loading = false;
    });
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

  void _applySearch(String v) => setState(() => _q = v);

  List<Map<String, dynamic>> get _filteredRows {
    final q = _q.trim().toLowerCase();
    if (q.isEmpty) return _rows;
    return _rows.where((r) {
      final t = (r['title'] ?? '').toString().toLowerCase();
      return t.contains(q);
    }).toList();
  }

  // ✅ convert dynamic -> int?
  int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    final s = v.toString().trim();
    if (s.isEmpty) return null;
    return int.tryParse(s);
  }

  void _open(Map<String, dynamic> r) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VideoPlayerScreen(
          title: (r['title'] ?? '').toString(),
          youtubeId: (r['youtube_id'] ?? '').toString(),
          mp4Url: (r['mp4_url'] ?? '').toString(),
          videoId: _toInt(r['video_id']),
        ),
      ),
    );
  }

  Future<void> _remove(String videoId) async {
    await DBHelper.removeFromPlaylist(userId: _userId, videoId: videoId);
    if (!mounted) return;
    setState(() => _rows.removeWhere((e) => (e['video_id'] ?? '').toString() == videoId));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Removed from playlist"), duration: Duration(seconds: 2)),
    );
  }

  Future<void> _confirmRemove(String videoId) async {
    final ok = await showModalBottomSheet<bool>(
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
              const Text(
                "Remove from playlist?",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
              ),
              const SizedBox(height: 10),
              const Text(
                "This video will be removed from your My Play List.",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60, fontWeight: FontWeight.w600),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text("Cancel", style: TextStyle(fontWeight: FontWeight.w800)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text("Remove", style: TextStyle(fontWeight: FontWeight.w900)),
                    ),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );

    if (ok == true) {
      await _remove(videoId);
    }
  }

  Widget _thumb(String url) {
    if (url.trim().isEmpty) return Container(color: Colors.white10);
    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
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
        child: const Icon(Icons.image_not_supported_outlined, color: Colors.white54),
      ),
    );
  }

  Widget _chip(String text, {IconData? icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: Colors.white70),
            const SizedBox(width: 6),
          ],
          Text(
            text,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 12,
              fontWeight: FontWeight.w800,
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
            Icon(Icons.playlist_play_rounded, size: 52, color: Colors.white.withOpacity(0.35)),
            const SizedBox(height: 12),
            Text(
              _q.trim().isEmpty ? 'No videos in your playlist' : 'No results for "$_q"',
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 14,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              _q.trim().isEmpty ? 'Add videos using “Add to Mylist”.' : 'Try a different keyword.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white54, fontWeight: FontWeight.w600),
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
                  'Search',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  Widget _listItem(Map<String, dynamic> r) {
    final title = (r['title'] ?? '').toString();
    final thumb = (r['thumb'] ?? '').toString();
    final videoId = (r['video_id'] ?? '').toString();

    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => _open(r),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(width: 150, height: 84, child: _thumb(thumb)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      height: 1.2,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    "JinnTV • Saved",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.65),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          InkWell(
            onTap: () => _confirmRemove(videoId),
            borderRadius: BorderRadius.circular(10),
            child: Padding(
              padding: const EdgeInsets.all(6),
              child: Icon(Icons.delete_outline, color: Colors.redAccent.withOpacity(0.95), size: 20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _gridItem(Map<String, dynamic> r) {
    final title = (r['title'] ?? '').toString();
    final thumb = (r['thumb'] ?? '').toString();
    final videoId = (r['video_id'] ?? '').toString();

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _open(r),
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
                  _thumb(thumb),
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
                  Positioned(
                    right: 8,
                    top: 8,
                    child: InkWell(
                      onTap: () => _confirmRemove(videoId),
                      borderRadius: BorderRadius.circular(999),
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.55),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: Colors.white12),
                        ),
                        child: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 18),
                      ),
                    ),
                  ),
                ],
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
              fontSize: 13,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            "Saved",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: Colors.white.withOpacity(0.65),
              fontSize: 12,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    final data = _filteredRows;
    final cross = w >= 900 ? 4 : (w >= 650 ? 3 : 2);

    return Scaffold(
      backgroundColor: bg,
      body: NestedScrollView(
        headerSliverBuilder: (_, __) => [
          SliverAppBar(
            backgroundColor: bg,
            pinned: true,
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            titleSpacing: 0,

            // ✅ AppBar title with search inline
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
                        hintText: 'Search in playlist...',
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
                : Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: Row(
                      children: [
                        Image.asset('assets/images/jinn-tv-logo.png', height: 40),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            "My Play List",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                            ),
                          ),
                        ),
                        // if (!_loading) ...[
                        //   const SizedBox(width: 8),
                        //   _chip("${_rows.length} saved", icon: Icons.bookmark_outline),
                        // ],
                      ],
                    ),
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

          // ✅ header stats line (IMPORTANT: must be child:)
          SliverToBoxAdapter(
            child: !_loading
                ? Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                    child: Row(
                      children: [
                        _chip("Saved for you (${_rows.length})", icon: Icons.favorite_border),
                        const SizedBox(width: 8),
                        if (_q.trim().isNotEmpty)
                          _chip('Filter: "$_q"', icon: Icons.filter_alt_outlined),
                      ],
                    ),
                  )
                : const SizedBox.shrink(),
          ),
        ],

        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : data.isEmpty
                ? _emptyState()
                : AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: _grid
                        ? GridView.builder(
                            key: const ValueKey('pl_grid'),
                            padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
                            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                              crossAxisCount: cross,
                              crossAxisSpacing: 10,
                              mainAxisSpacing: 14,
                              childAspectRatio: 0.95,
                            ),
                            itemCount: data.length,
                            itemBuilder: (_, i) => _gridItem(data[i]),
                          )
                        : ListView.separated(
                            key: const ValueKey('pl_list'),
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
                            itemCount: data.length,
                            separatorBuilder: (_, __) => const SizedBox(height: 12),
                            itemBuilder: (_, i) => _listItem(data[i]),
                          ),
                  ),
      ),
    );
  }
}
