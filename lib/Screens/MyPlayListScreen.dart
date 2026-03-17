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
  bool _busy = false;
  bool _grid = false;
  bool _searching = false;
  bool _selectMode = false;
  bool _leaving = false;

  String _q = '';
  String _sort = 'Newest';
  String _userId = '';

  List<Map<String, dynamic>> _rows = <Map<String, dynamic>>[];
  List<Map<String, dynamic>> _filtered = <Map<String, dynamic>>[];

  final Set<String> _selected = <String>{};
  late final TextEditingController _searchCtrl;

  @override
  void initState() {
    super.initState();
    _searchCtrl = TextEditingController();
    _load(initial: true);
  }

  @override
  void dispose() {
    _leaving = true;
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool initial = false}) async {
    if (_busy || _leaving) return;

    if (initial && mounted) {
      setState(() => _loading = true);
    }

    try {
      final uid = await DBHelper.currentUserId();
      if (_leaving || !mounted) return;

      final data = await DBHelper.getPlaylist(uid);
      if (_leaving || !mounted) return;

      _userId = uid;
      _rows = List<Map<String, dynamic>>.from(data);
      _rebuildFiltered();
    } catch (e) {
      if (mounted && !_leaving) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to load playlist: $e')),
        );
      }
    } finally {
      if (mounted && !_leaving) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _refresh() async {
    if (_busy || _leaving) return;
    await _load();
    if (mounted && !_leaving) {
      setState(() {});
    }
  }

  void _rebuildFiltered() {
    final q = _q.trim().toLowerCase();

    List<Map<String, dynamic>> list = q.isEmpty
        ? List<Map<String, dynamic>>.from(_rows)
        : _rows.where((r) {
            final title = _titleOf(r).toLowerCase();
            return title.contains(q);
          }).toList();

    if (_sort == 'A-Z') {
      list.sort(
        (a, b) => _titleOf(a).toLowerCase().compareTo(_titleOf(b).toLowerCase()),
      );
    } else if (_sort == 'Z-A') {
      list.sort(
        (a, b) => _titleOf(b).toLowerCase().compareTo(_titleOf(a).toLowerCase()),
      );
    } else {
      final hasCreated = list.any(
        (e) => e.containsKey('created_at') || e.containsKey('createdAt'),
      );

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

    _filtered = list;
  }

  void _toggleSearch([bool? v]) {
    if (_busy || _leaving) return;

    setState(() {
      _searching = v ?? !_searching;

      if (_searching) {
        _searchCtrl.text = _q;
        _searchCtrl.selection = TextSelection.fromPosition(
          TextPosition(offset: _searchCtrl.text.length),
        );
      } else {
        FocusManager.instance.primaryFocus?.unfocus();
      }
    });
  }

  void _applySearch(String v) {
    _q = v;
    _rebuildFiltered();
    if (mounted && !_leaving) {
      setState(() {});
    }
  }

  int? _toInt(dynamic v) {
    if (v == null) return null;
    if (v is int) return v;
    final s = v.toString().trim();
    if (s.isEmpty) return null;
    return int.tryParse(s);
  }

  String _idOf(Map<String, dynamic> r) => (r['video_id'] ?? '').toString();
  String _titleOf(Map<String, dynamic> r) => (r['title'] ?? '').toString();

  void _open(Map<String, dynamic> r) {
    if (_busy || _leaving) return;

    if (_selectMode) {
      _toggleSelect(r);
      return;
    }

    _leaving = true;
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
    ).then((_) {
      if (mounted) {
        _leaving = false;
      }
    });
  }

  Future<void> _remove(String videoId) async {
    if (_busy || _leaving) return;

    setState(() => _busy = true);

    try {
      await DBHelper.removeFromPlaylist(userId: _userId, videoId: videoId);

      _rows.removeWhere((e) => _idOf(e) == videoId);
      _selected.remove(videoId);
      if (_selected.isEmpty) {
        _selectMode = false;
      }
      _rebuildFiltered();

      if (!mounted || _leaving) return;

      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Removed from playlist"),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted || _leaving) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Remove failed: $e")),
      );
    } finally {
      if (mounted && !_leaving) {
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _removeMany(List<String> ids) async {
    if (_busy || _leaving || ids.isEmpty) return;

    setState(() => _busy = true);

    try {
      for (final id in ids) {
        await DBHelper.removeFromPlaylist(userId: _userId, videoId: id);
      }

      final idSet = ids.toSet();
      _rows.removeWhere((e) => idSet.contains(_idOf(e)));
      _selected.clear();
      _selectMode = false;
      _rebuildFiltered();

      if (!mounted || _leaving) return;

      setState(() {});
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Removed ${ids.length} item(s)"),
          duration: const Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted || _leaving) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Bulk remove failed: $e")),
      );
    } finally {
      if (mounted && !_leaving) {
        setState(() => _busy = false);
      }
    }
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
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "This video will be removed from your My Play List.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white60,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text(
                        "Remove",
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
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
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "Selected videos will be removed from your My Play List.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white60,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text(
                        "Remove",
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return ok == true;
  }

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
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "This video will be removed from your My Play List.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white60,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white70,
                        side: const BorderSide(color: Colors.white24),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text(
                        "Cancel",
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => Navigator.pop(context, true),
                      child: const Text(
                        "Remove",
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    return ok == true;
  }

  void _toggleSelectMode([bool? v]) {
    if (_busy || _leaving) return;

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
        if (_selected.isEmpty) {
          _selectMode = false;
        }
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
                leading: const Icon(
                  Icons.play_circle_outline,
                  color: Colors.white,
                ),
                title: const Text(
                  "Play",
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _open(r);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.check_circle_outline,
                  color: Colors.white,
                ),
                title: const Text(
                  "Select",
                  style: TextStyle(color: Colors.white),
                ),
                onTap: () {
                  Navigator.pop(context);
                  _toggleSelect(r);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.delete_outline,
                  color: Colors.redAccent,
                ),
                title: const Text(
                  "Remove from playlist",
                  style: TextStyle(color: Colors.redAccent),
                ),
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
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                ),
              ),
              const SizedBox(height: 10),
              ...["Newest", "A-Z", "Z-A"].map((s) {
                final selected = _sort == s;
                return ListTile(
                  leading: Icon(
                    selected
                        ? Icons.radio_button_checked
                        : Icons.radio_button_off,
                    color: Colors.white,
                  ),
                  title: Text(
                    s,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight:
                          selected ? FontWeight.w900 : FontWeight.w600,
                    ),
                  ),
                  onTap: () {
                    Navigator.pop(context);
                    _sort = s;
                    _rebuildFiltered();
                    setState(() {});
                  },
                );
              }),
            ],
          ),
        ),
      ),
    );
  }

  Widget _thumb(String url) {
    if (url.trim().isEmpty) {
      return Container(
        color: Colors.white10,
        alignment: Alignment.center,
        child: const Icon(
          Icons.image_not_supported_outlined,
          color: Colors.white54,
        ),
      );
    }

    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.cover,
      memCacheWidth: 600,
      fadeInDuration: const Duration(milliseconds: 80),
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
            Icon(
              Icons.playlist_play_rounded,
              size: 52,
              color: Colors.white.withOpacity(0.35),
            ),
            const SizedBox(height: 12),
            Text(
              _q.trim().isEmpty
                  ? 'No videos in your playlist'
                  : 'No results for "$_q"',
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
                  ? 'Add videos using “Add to Mylist”.'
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
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.white10),
                ),
                child: const Text(
                  'Search',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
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

    return RepaintBoundary(
      child: Dismissible(
        key: ValueKey("pl_$videoId"),
        direction:
            _selectMode ? DismissDirection.none : DismissDirection.endToStart,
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
              color: selected
                  ? Colors.white.withOpacity(0.06)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: selected ? Border.all(color: Colors.white24) : null,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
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
                              colors: [
                                Colors.black.withOpacity(0.20),
                                Colors.transparent,
                              ],
                            ),
                          ),
                        ),
                        const Center(
                          child: Icon(
                            Icons.play_circle_fill_rounded,
                            color: Colors.white,
                            size: 34,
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
                                selected
                                    ? Icons.check_circle
                                    : Icons.radio_button_unchecked,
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
                InkWell(
                  onTap: () => _openRowMenu(r),
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.all(6),
                    child: Icon(
                      Icons.more_vert,
                      color: Colors.white.withOpacity(0.78),
                      size: 20,
                    ),
                  ),
                ),
              ],
            ),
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

    return RepaintBoundary(
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => _open(r),
        onLongPress: () => _toggleSelect(r),
        child: Container(
          decoration: BoxDecoration(
            color: selected
                ? Colors.white.withOpacity(0.06)
                : Colors.transparent,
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
                            colors: [
                              Colors.black.withOpacity(0.25),
                              Colors.transparent,
                            ],
                          ),
                        ),
                      ),
                      const Center(
                        child: Icon(
                          Icons.play_circle_fill_rounded,
                          color: Colors.white,
                          size: 38,
                        ),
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
                            child: const Icon(
                              Icons.more_vert,
                              color: Colors.white,
                              size: 18,
                            ),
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
                              selected
                                  ? Icons.check_circle
                                  : Icons.radio_button_unchecked,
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
      ),
    );
  }

  PreferredSizeWidget _appBar() {
    return AppBar(
      backgroundColor: Colors.black,
      elevation: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
        onPressed: _busy
            ? null
            : () {
                _leaving = true;
                Navigator.pop(context);
              },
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
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                ),
                cursorColor: Colors.white,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search in playlist...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  suffixIcon: _q.trim().isEmpty
                      ? IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            color: Colors.white70,
                          ),
                          onPressed: () => _toggleSearch(false),
                        )
                      : IconButton(
                          icon: const Icon(
                            Icons.clear_rounded,
                            color: Colors.white70,
                          ),
                          onPressed: () {
                            _searchCtrl.clear();
                            _applySearch('');
                          },
                        ),
                ),
                onChanged: _applySearch,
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
        IconButton(
          tooltip: _grid ? 'List view' : 'Grid view',
          onPressed: _busy
              ? null
              : () {
                  setState(() => _grid = !_grid);
                },
          icon: Icon(
            _grid ? Icons.view_agenda_rounded : Icons.grid_view_rounded,
            color: Colors.white,
          ),
        ),
        IconButton(
          tooltip: 'Sort',
          onPressed: _busy ? null : _openSortSheet,
          icon: const Icon(Icons.swap_vert_rounded, color: Colors.white),
        ),
        IconButton(
          tooltip: _searching ? 'Close search' : 'Search',
          onPressed: _busy ? null : () => _toggleSearch(),
          icon: Icon(
            _searching ? Icons.close_rounded : Icons.search_rounded,
            color: Colors.white,
          ),
        ),
      ],
    );
  }

  Widget _topBarLine() {
    if (_loading) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          _chip("Saved for you (${_rows.length})", icon: Icons.favorite_border),
          _chip("Showing (${_filtered.length})", icon: Icons.visibility_outlined),
          _chip("Sort: $_sort", icon: Icons.swap_vert_rounded),
          if (_q.trim().isNotEmpty)
            _chip('Filter: "$_q"', icon: Icons.filter_alt_outlined),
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
          border: Border(
            top: BorderSide(color: Colors.white.withOpacity(0.08)),
          ),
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
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              onPressed: () {
                final visible = _filtered.map(_idOf).toSet();
                setState(() => _selected.addAll(visible));
              },
              icon: const Icon(Icons.select_all_rounded, size: 18),
              label: const Text(
                "All",
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
            const SizedBox(width: 10),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.redAccent,
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              ),
              onPressed: count == 0
                  ? null
                  : () async {
                      final ok = await _confirmRemoveMany(count);
                      if (!ok) return;
                      await _removeMany(_selected.toList());
                    },
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text(
                "Remove",
                style: TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody(double width) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_filtered.isEmpty) {
      return ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        children: [
          const SizedBox(height: 80),
          _emptyState(),
          const SizedBox(height: 40),
        ],
      );
    }

    final cross = width >= 900 ? 4 : (width >= 650 ? 3 : 2);

    if (_grid) {
      return GridView.builder(
        key: const PageStorageKey('my_playlist_grid'),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
        physics: const AlwaysScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: cross,
          crossAxisSpacing: 10,
          mainAxisSpacing: 14,
          childAspectRatio: 0.95,
        ),
        itemCount: _filtered.length + 1,
        itemBuilder: (_, i) {
          if (i == 0) {
            return const SizedBox.shrink();
          }
          return _gridItem(_filtered[i - 1]);
        },
      );
    }

    return ListView.separated(
      key: const PageStorageKey('my_playlist_list'),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      physics: const AlwaysScrollableScrollPhysics(),
      itemCount: _filtered.length + 1,
      separatorBuilder: (_, i) {
        if (i == 0) return const SizedBox.shrink();
        return const SizedBox(height: 12);
      },
      itemBuilder: (_, i) {
        if (i == 0) {
          return _topBarLine();
        }
        return _listItem(_filtered[i - 1]);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final w = MediaQuery.of(context).size.width;

    return WillPopScope(
      onWillPop: () async {
        if (_busy) return false;
        _leaving = true;
        return true;
      },
      child: Scaffold(
        backgroundColor: bg,
        appBar: _appBar(),
        bottomNavigationBar: _selectionActionBar(),
        body: RefreshIndicator(
          onRefresh: _refresh,
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _filtered.isEmpty
                  ? ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      children: [
                        _topBarLine(),
                        const SizedBox(height: 80),
                        _emptyState(),
                        const SizedBox(height: 40),
                      ],
                    )
                  : _grid
                      ? CustomScrollView(
                          key: const PageStorageKey('playlist_grid_scroll'),
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: [
                            SliverToBoxAdapter(child: _topBarLine()),
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
                              sliver: SliverGrid(
                                delegate: SliverChildBuilderDelegate(
                                  (_, i) => _gridItem(_filtered[i]),
                                  childCount: _filtered.length,
                                ),
                                gridDelegate:
                                    SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: w >= 900
                                      ? 4
                                      : (w >= 650 ? 3 : 2),
                                  crossAxisSpacing: 10,
                                  mainAxisSpacing: 14,
                                  childAspectRatio: 0.95,
                                ),
                              ),
                            ),
                          ],
                        )
                      : ListView.separated(
                          key: const PageStorageKey('playlist_list_scroll'),
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
                          itemCount: _filtered.length + 1,
                          separatorBuilder: (_, i) {
                            if (i == 0) return const SizedBox(height: 0);
                            return const SizedBox(height: 12);
                          },
                          itemBuilder: (_, i) {
                            if (i == 0) return _topBarLine();
                            return _listItem(_filtered[i - 1]);
                          },
                        ),
        ),
      ),
    );
  }
}