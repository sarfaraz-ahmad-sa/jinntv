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

  // ✅ Sort
  String _sort = 'Newest'; // Newest | A-Z | Z-A

  // ✅ Multi-select
  bool _selectMode = false;
  final Set<String> _selected = <String>{};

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

  Future<void> _refresh() async {
    setState(() => _loading = true);
    await _load();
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

  // ✅ convert dynamic -> int?
  int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    final s = v.toString().trim();
    if (s.isEmpty) return null;
    return int.tryParse(s);
  }

  String _idOf(Map<String, dynamic> r) => (r['video_id'] ?? '').toString();

  String _titleOf(Map<String, dynamic> r) => (r['title'] ?? '').toString();

  List<Map<String, dynamic>> get _filteredRows {
    final q = _q.trim().toLowerCase();
    var list = q.isEmpty
        ? List<Map<String, dynamic>>.from(_rows)
        : _rows.where((r) => _titleOf(r).toLowerCase().contains(q)).toList();

    // ✅ Sort
    if (_sort == 'A-Z') {
      list.sort((a, b) => _titleOf(a).toLowerCase().compareTo(_titleOf(b).toLowerCase()));
    } else if (_sort == 'Z-A') {
      list.sort((a, b) => _titleOf(b).toLowerCase().compareTo(_titleOf(a).toLowerCase()));
    } else {
      // Newest: try by created_at if exists, otherwise keep DB order
      final hasCreated = list.any((e) => e.containsKey('created_at') || e.containsKey('createdAt'));
      if (hasCreated) {
        DateTime parseDT(dynamic v) {
          final s = (v ?? '').toString().trim();
          if (s.isEmpty) return DateTime.fromMillisecondsSinceEpoch(0);
          return DateTime.tryParse(s) ?? DateTime.fromMillisecondsSinceEpoch(0);
        }

        list.sort((a, b) {
          final ad = parseDT(a['created_at'] ?? a['createdAt']);
          final bd = parseDT(b['created_at'] ?? b['createdAt']);
          return bd.compareTo(ad);
        });
      }
    }

    return list;
  }

  void _open(Map<String, dynamic> r) {
    if (_selectMode) {
      _toggleSelect(r);
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VideoPlayerScreen(
          title: _titleOf(r),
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

  // ✅ runtime refresh (reload from DB)
  setState(() => _loading = true);
  await _load(); // _load already sets _rows and _loading=false

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(content: Text("Removed from playlist"), duration: Duration(seconds: 2)),
  );
}


  // ✅ faster multi delete
Future<void> _removeMany(List<String> ids) async {
  await Future.wait(
    ids.map((id) => DBHelper.removeFromPlaylist(userId: _userId, videoId: id)),
  );

  if (!mounted) return;

  // ✅ runtime refresh (reload from DB)
  setState(() => _loading = true);
  await _load();

  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text("Removed ${ids.length} item(s)"),
      duration: const Duration(seconds: 2),
    ),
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

  Future<bool> _confirmRemoveMany(int count) async {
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
              Text(
                "Remove $count videos?",
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
              ),
              const SizedBox(height: 10),
              const Text(
                "Selected videos will be removed from your My Play List.",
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
    return ok == true;
  }

  void _toggleSelectMode([bool? v]) {
    setState(() {
      _selectMode = v ?? !_selectMode;
      if (!_selectMode) _selected.clear();
    });
  }

  void _toggleSelect(Map<String, dynamic> r) {
    final id = _idOf(r);
    setState(() {
      _selectMode = true;
      if (_selected.contains(id)) {
        _selected.remove(id);
        if (_selected.isEmpty) _selectMode = false;
      } else {
        _selected.add(id);
      }
    });
  }

  void _openRowMenu(Map<String, dynamic> r) {
    final title = _titleOf(r);
    final id = _idOf(r);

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
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 15,
                ),
              ),
              const SizedBox(height: 10),
              ListTile(
                leading: const Icon(Icons.play_circle_outline, color: Colors.white),
                title: const Text("Play", style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _open(r);
                },
              ),
              ListTile(
                leading: const Icon(Icons.check_circle_outline, color: Colors.white),
                title: const Text("Select", style: TextStyle(color: Colors.white)),
                onTap: () {
                  Navigator.pop(context);
                  _toggleSelect(r);
                },
              ),
              ListTile(
                leading: const Icon(Icons.delete_outline, color: Colors.redAccent),
                title: const Text("Remove from playlist", style: TextStyle(color: Colors.redAccent)),
                onTap: () {
                  Navigator.pop(context);
                  _confirmRemove(id);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openSortSheet() {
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
              const Text(
                "Sort by",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w900, fontSize: 16),
              ),
              const SizedBox(height: 10),
              ...["Newest", "A-Z", "Z-A"].map((s) {
                final selected = _sort == s;
                return ListTile(
                  leading: Icon(
                    selected ? Icons.radio_button_checked : Icons.radio_button_off,
                    color: Colors.white,
                  ),
                  title: Text(
                    s,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: selected ? FontWeight.w900 : FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    setState(() => _sort = s);
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  // ✅ used by swipe confirm (must return bool)
  Future<bool> _confirmRemoveForSwipe() async {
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
    return ok == true;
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
    final title = _titleOf(r);
    final thumb = (r['thumb'] ?? '').toString();
    final videoId = _idOf(r);
    final selected = _selected.contains(videoId);

    return Dismissible(
      key: ValueKey("pl_$videoId"),
      direction: _selectMode ? DismissDirection.none : DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 18),
        decoration: BoxDecoration(
          color: Colors.redAccent.withOpacity(0.20),
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.redAccent),
      ),
      confirmDismiss: (_) async => await _confirmRemoveForSwipe(),
      onDismissed: (_) async => await _remove(videoId),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _open(r),
        onLongPress: () => _toggleSelect(r),
        child: Container(
          decoration: BoxDecoration(
            color: selected ? Colors.white.withOpacity(0.06) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: selected ? Border.all(color: Colors.white24) : null,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // thumbnail
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox(
                  width: 160,
                  height: 92,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      _thumb(thumb),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [Colors.black.withOpacity(0.20), Colors.transparent],
                          ),
                        ),
                      ),
                      const Center(
                        child: Icon(Icons.play_circle_fill_rounded, color: Colors.white, size: 34),
                      ),
                      if (_selectMode)
                        Positioned(
                          left: 8,
                          top: 8,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.black.withOpacity(0.55),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: Colors.white12),
                            ),
                            child: Icon(
                              selected ? Icons.check_circle : Icons.radio_button_unchecked,
                              color: selected ? Colors.white : Colors.white70,
                              size: 18,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),

              // title/meta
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
                          fontSize: 13,
                          height: 1.2,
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

              // 3 dots menu
              InkWell(
                onTap: () => _openRowMenu(r),
                borderRadius: BorderRadius.circular(10),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: Icon(Icons.more_vert, color: Colors.white.withOpacity(0.78), size: 20),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _gridItem(Map<String, dynamic> r) {
    final title = _titleOf(r);
    final thumb = (r['thumb'] ?? '').toString();
    final id = _idOf(r);
    final selected = _selected.contains(id);

    return InkWell(
      borderRadius: BorderRadius.circular(14),
      onTap: () => _open(r),
      onLongPress: () => _toggleSelect(r),
      child: Container(
        decoration: BoxDecoration(
          color: selected ? Colors.white.withOpacity(0.06) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: selected ? Border.all(color: Colors.white24) : null,
        ),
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
                      right: 6,
                      top: 6,
                      child: InkWell(
                        onTap: () => _openRowMenu(r),
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: const Icon(Icons.more_vert, color: Colors.white, size: 18),
                        ),
                      ),
                    ),
                    if (_selectMode)
                      Positioned(
                        left: 8,
                        top: 8,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.55),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.white12),
                          ),
                          child: Icon(
                            selected ? Icons.check_circle : Icons.radio_button_unchecked,
                            color: selected ? Colors.white : Colors.white70,
                            size: 18,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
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
            ),
            const SizedBox(height: 4),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Text(
                "Saved",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.65),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  PreferredSizeWidget _appBar() {
    return AppBar(
      backgroundColor: Colors.black,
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
          : Row(
              children: [
                Image.asset('assets/images/jinn-tv-logo.png', height: 40),
                const SizedBox(width: 10),
                const Text(
                  "My Play List",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
      actions: [
        // if (_selectMode)
        //   IconButton(
        //     tooltip: "Cancel selection",
        //     onPressed: () => _toggleSelectMode(false),
        //     icon: const Icon(Icons.close_rounded, color: Colors.white),
        //   )
        // else
        //   IconButton(
        //     tooltip: 'Select',
        //     onPressed: () => _toggleSelectMode(true),
        //     icon: const Icon(Icons.checklist_rounded, color: Colors.white),
        //   ),
        IconButton(
          tooltip: _grid ? 'List view' : 'Grid view',
          onPressed: () => setState(() => _grid = !_grid),
          icon: Icon(_grid ? Icons.view_agenda_rounded : Icons.grid_view_rounded, color: Colors.white),
        ),
        IconButton(
          tooltip: 'Sort',
          onPressed: _openSortSheet,
          icon: const Icon(Icons.swap_vert_rounded, color: Colors.white),
        ),
        IconButton(
          tooltip: _searching ? 'Close search' : 'Search',
          onPressed: () => _toggleSearch(),
          icon: Icon(_searching ? Icons.close_rounded : Icons.search_rounded, color: Colors.white),
        ),
      ],
    );
  }

  Widget _topBarLine(List<Map<String, dynamic>> data) {
    if (_loading) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _chip("Saved for you (${_rows.length})", icon: Icons.favorite_border),
          _chip("Showing (${data.length})", icon: Icons.visibility_outlined),
          _chip("Sort: $_sort", icon: Icons.swap_vert_rounded),
          if (_q.trim().isNotEmpty) _chip('Filter: "$_q"', icon: Icons.filter_alt_outlined),
        ],
      ),
    );
  }

  Widget _selectionActionBar() {
    if (!_selectMode) return const SizedBox.shrink();
    final count = _selected.length;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1115),
          border: Border(top: BorderSide(color: Colors.white.withOpacity(0.08))),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                "$count selected",
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: BorderSide(color: Colors.white.withOpacity(0.20)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              onPressed: () {
                final visible = _filteredRows.map(_idOf).toSet();
                setState(() => _selected.addAll(visible));
              },
              icon: const Icon(Icons.select_all_rounded, size: 18),
              label: const Text("All", style: TextStyle(fontWeight: FontWeight.w900)),
            ),
            const SizedBox(width: 10),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              onPressed: count == 0
                  ? null
                  : () async {
                      final ok = await _confirmRemoveMany(count);
                      if (!ok) return;
                      await _removeMany(_selected.toList());
                    },
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text("Remove", style: TextStyle(fontWeight: FontWeight.w900)),
            ),
          ],
        ),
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
      appBar: _appBar(),
      bottomNavigationBar: _selectionActionBar(),
      body: RefreshIndicator(
        onRefresh: _refresh,
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : data.isEmpty
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      const SizedBox(height: 80),
                      _emptyState(),
                      const SizedBox(height: 40),
                    ],
                  )
                : ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: [
                      _topBarLine(data),
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 220),
                        child: _grid
                            ? GridView.builder(
                                key: const ValueKey('pl_grid'),
                                padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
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
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: data.length,
                                separatorBuilder: (_, __) => const SizedBox(height: 12),
                                itemBuilder: (_, i) => _listItem(data[i]),
                              ),
                      ),
                    ],
                  ),
      ),
    );
  }
}
