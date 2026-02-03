import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'home_models.dart';
import 'video_player_screen.dart';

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
  String _q = '';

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

  Future<void> _showTopSearch() async {
    final res = await showDialog<String>(
      context: context,
      barrierColor: Colors.black87,
      builder: (_) => _SearchDialog(initial: _q),
    );
    if (res == null) return;
    setState(() => _q = res.trim());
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
              ListTile(
                leading: const Icon(Icons.watch_later_outlined, color: Colors.white),
                title: const Text("Watch later", style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.playlist_add, color: Colors.white),
                title: const Text("Save to playlist", style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Icon(Icons.share_outlined, color: Colors.white),
                title: const Text("Share", style: TextStyle(color: Colors.white)),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------- YouTube-ish UI ----------
  Widget _topSearchBar({required int count}) {
    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: _showTopSearch,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            const Icon(Icons.search_rounded, color: Colors.white70, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                _q.trim().isEmpty ? 'Search in ${widget.title}...' : _q,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: _q.trim().isEmpty ? Colors.white38 : Colors.white,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.06),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: Colors.white10),
              ),
              child: Text(
                '$count',
                style: const TextStyle(
                  color: Colors.white70,
                  fontWeight: FontWeight.w900,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(width: 8),
            if (_q.trim().isNotEmpty)
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: () => setState(() => _q = ''),
                child: const Padding(
                  padding: EdgeInsets.all(6),
                  child: Icon(Icons.close_rounded, color: Colors.white70, size: 18),
                ),
              ),
          ],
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
                    child: Icon(Icons.play_circle_fill_rounded,
                        color: Colors.white, size: 34),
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
              child: Icon(Icons.more_vert,
                  color: Colors.white.withOpacity(0.75), size: 20),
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
                    child: Icon(Icons.play_circle_fill_rounded,
                        color: Colors.white, size: 38),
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
          const SizedBox(height: 10),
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
            Icon(Icons.live_tv_rounded,
                size: 46, color: Colors.white.withOpacity(0.35)),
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
              onTap: _showTopSearch,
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
            title: Row(
              children: [
                Image.asset('assets/images/jinn-tv-logo.png', height: 34),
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
                tooltip: 'Search',
                onPressed: _showTopSearch,
                icon: const Icon(Icons.search_rounded, color: Colors.white),
              ),
            ],
            bottom: PreferredSize(
              preferredSize: const Size.fromHeight(64),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
                child: _topSearchBar(count: data.length),
              ),
            ),
          ),
        ],
        body: data.isEmpty
            ? _emptyState()
            : AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: _grid
                    ? _youtubeGrid(data, crossAxisCount)
                    : _youtubeList(data),
              ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: _accent,
        onPressed: _showTopSearch,
        child: const Icon(Icons.search, color: Colors.white),
      ),
    );
  }
}

// ---------------------- Search Dialog ----------------------

class _SearchDialog extends StatefulWidget {
  final String initial;
  const _SearchDialog({required this.initial});

  @override
  State<_SearchDialog> createState() => _SearchDialogState();
}

class _SearchDialogState extends State<_SearchDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF0F151D),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 14, 14, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.search_rounded, color: Colors.white70, size: 20),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    autofocus: true,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800),
                    cursorColor: Colors.white,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: 'Search videos...',
                      hintStyle: const TextStyle(color: Colors.white38),
                      filled: true,
                      fillColor: Colors.white.withOpacity(0.06),
                      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onSubmitted: (v) => Navigator.pop(context, v.trim()),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context, ''),
                    child: const Text('Clear', style: TextStyle(color: Colors.white70)),
                  ),
                ),
                Expanded(
                  child: TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
                  ),
                ),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => Navigator.pop(context, _ctrl.text.trim()),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE50914),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      alignment: Alignment.center,
                      child: const Text(
                        'Go',
                        style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }
}
