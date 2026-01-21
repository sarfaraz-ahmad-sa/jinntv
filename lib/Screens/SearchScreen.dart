import 'dart:async';
import 'dart:convert';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class SearchScreen extends StatefulWidget {
  final VoidCallback? onBack;
  final void Function(VideoItem video)? onVideoSelect;

  const SearchScreen({super.key, this.onBack, this.onVideoSelect});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  static const Color _bg = Color(0xFF000000);
  static const Color _card = Color(0xFF111318);

  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focus = FocusNode();

  String _q = "";
  bool _loading = false;
  bool _hasSearched = false;

  List<VideoItem> _results = [];

  final List<String> _recentSearches = const [
    'Kids Islamic Shows',
    'Prayer Guides',
    'Family Stories',
    'Nasheeds',
  ];

  final List<String> _categories = const [
    'Quran Studies',
    'Prayer Guides',
    'Islamic History',
    'Ramadan',
    'Hajj',
    'Daily Life',
  ];

  Timer? _debounce;
  static const String apiUrl = "https://jinntv.com/api_forApp/search.php";

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 200), () {
      if (mounted) _focus.requestFocus();
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onChanged(String v) {
    setState(() => _q = v.trim());

    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (_q.isEmpty) return;
      _search(_q);
    });
  }

  Map<String, dynamic> _safeDecodeJson(String raw) {
    final t = raw.trimLeft();
    // if clean json
    if (t.startsWith('{') || t.startsWith('[')) {
      return json.decode(t) as Map<String, dynamic>;
    }
    // fallback: try to find first { (in case server printed warnings/html)
    final idx = raw.indexOf('{');
    if (idx >= 0) {
      final jsonText = raw.substring(idx);
      return json.decode(jsonText) as Map<String, dynamic>;
    }
    throw FormatException("Non-JSON response");
  }

  Future<void> _search(String keyword) async {
    final q = keyword.trim();
    if (q.isEmpty) return;

    setState(() {
      _loading = true;
      _hasSearched = true;
    });

    try {
      final uri = Uri.parse(apiUrl).replace(queryParameters: {
        "keyword": q,
        "page": "1",
        "limit": "30",
      });

      final res = await http.get(uri, headers: {"Accept": "application/json"});

      // ✅ debug prints (remove later)
      debugPrint("SEARCH URI: $uri");
      debugPrint("STATUS: ${res.statusCode}");
      debugPrint("BODY: ${res.body}");

      if (res.statusCode != 200) {
        throw Exception("HTTP ${res.statusCode}");
      }

      final jsonMap = _safeDecodeJson(res.body);
      final ok = (jsonMap["ok"] == true);

      if (!ok) {
        throw Exception(jsonMap["message"] ?? "Search failed");
      }

      final data = (jsonMap["data"] as Map?) ?? {};
      final items = (data["items"] as List? ?? []);

      final list = items
          .map((e) => VideoItem.fromJson((e as Map).cast<String, dynamic>()))
          .toList();

      setState(() => _results = list);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Search error: $e")),
      );
      setState(() => _results = []);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  void _clear() {
    _ctrl.clear();
    setState(() {
      _q = "";
      _results = [];
      _hasSearched = false;
      _loading = false;
    });
    _focus.requestFocus();
  }

  void _searchWithPreset(String value) {
    _ctrl.text = value;
    _ctrl.selection = TextSelection.fromPosition(TextPosition(offset: value.length));
    setState(() => _q = value);
    _search(value);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Stack(
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 108),
              child: _buildBody(),
            ),
            _buildHeader(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.black, Colors.black87, Colors.transparent],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: widget.onBack ?? () => Navigator.maybePop(context),
                child: const Padding(
                  padding: EdgeInsets.all(8.0),
                  child: Icon(Icons.arrow_back, color: Colors.white, size: 24),
                ),
              ),
              const SizedBox(width: 8),
              const Text(
                "JinnTV",
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 20),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFF1B1E25),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white12),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Row(
              children: [
                const Icon(Icons.search, color: Colors.white54),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _ctrl,
                    focusNode: _focus,
                    style: const TextStyle(color: Colors.white),
                    cursorColor: Colors.white,
                    textInputAction: TextInputAction.search,
                    onSubmitted: (v) => _search(v),
                    onChanged: _onChanged,
                    decoration: InputDecoration(
                      hintText: "Search videos...",
                      hintStyle: TextStyle(color: Colors.white.withOpacity(0.45)),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                if (_q.isNotEmpty)
                  InkWell(
                    onTap: _clear,
                    borderRadius: BorderRadius.circular(20),
                    child: const Padding(
                      padding: EdgeInsets.all(6),
                      child: Icon(Icons.close, color: Colors.white54, size: 20),
                    ),
                  ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: () => _search(_q),
                  borderRadius: BorderRadius.circular(20),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: const BoxDecoration(
                      color: Color(0xFF7C3AED),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(Icons.search, color: Colors.white, size: 18),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_results.isEmpty && !_hasSearched && _q.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
        physics: const ClampingScrollPhysics(),
        children: [
          const SizedBox(height: 10),
          const Text("Recent Searches",
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: _recentSearches
                .map((s) => _ChipButton(text: s, onTap: () => _searchWithPreset(s)))
                .toList(),
          ),
          const SizedBox(height: 26),
          const Text("Popular Categories",
              style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          GridView.builder(
            itemCount: _categories.length,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 16 / 9,
            ),
            itemBuilder: (_, i) {
              final c = _categories[i];
              return InkWell(
                onTap: () => _searchWithPreset(c),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  decoration: BoxDecoration(
                    color: _card,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white10),
                  ),
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: Text(
                        c,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      );
    }

    if (_hasSearched && !_loading && _results.isEmpty) {
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 40, 16, 40),
        children: [
          const SizedBox(height: 20),
          const Icon(Icons.search, color: Colors.white24, size: 64),
          const SizedBox(height: 14),
          const Text(
            "No Results Found",
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 10),
          Text(
            'We couldn\'t find any videos matching "$_q"',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.white.withOpacity(0.6)),
          ),
        ],
      );
    }

    return Stack(
      children: [
        ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
          physics: const ClampingScrollPhysics(),
          itemCount: _results.length + 1,
          itemBuilder: (_, i) {
            if (i == 0) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Text(
                  "Search Results (${_results.length})",
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w800),
                ),
              );
            }
            final v = _results[i - 1];
            return _VideoRow(v: v, onTap: () => widget.onVideoSelect?.call(v));
          },
        ),
        if (_loading)
          const Positioned(
            left: 0,
            right: 0,
            top: 10,
            child: Center(
              child: SizedBox(width: 26, height: 26, child: CircularProgressIndicator(strokeWidth: 2)),
            ),
          )
      ],
    );
  }
}

class _ChipButton extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;

  const _ChipButton({required this.text, this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap ?? () {},
      borderRadius: BorderRadius.circular(24),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF1B1E25),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: Colors.white10),
        ),
        child: Text(
          text,
          style: TextStyle(color: Colors.white.withOpacity(0.75), fontWeight: FontWeight.w600),
        ),
      ),
    );
  }
}

class _VideoRow extends StatelessWidget {
  final VideoItem v;
  final VoidCallback? onTap;

  const _VideoRow({required this.v, this.onTap});

  @override
  Widget build(BuildContext context) {
    final thumb = v.thumbnailUrl ?? "";

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFF0F1218),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 120,
                height: 70,
                child: thumb.isEmpty
                    ? Container(
                        color: Colors.white10,
                        child: const Icon(Icons.play_circle_fill, color: Colors.white30, size: 36),
                      )
                    : CachedNetworkImage(
                        imageUrl: thumb,
                        fit: BoxFit.cover,
                        placeholder: (_, __) => Container(color: Colors.white10),
                        errorWidget: (_, __, ___) => Container(
                          color: Colors.white10,
                          child: const Icon(Icons.broken_image, color: Colors.white30),
                        ),
                      ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    v.title ?? "",
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    (v.description ?? "").isEmpty ? "" : (v.description ?? ""),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: Colors.white.withOpacity(0.55), height: 1.2),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.chevron_right, color: Colors.white.withOpacity(0.35)),
          ],
        ),
      ),
    );
  }
}

class VideoItem {
  final String? id;
  final String? title;
  final String? slug;
  final String? description;
  final String? thumbnailUrl;
  final String? thumbVideoUrl;
  final String? videoKind;
  final String? videoCategoryId;

  VideoItem({
    this.id,
    this.title,
    this.slug,
    this.description,
    this.thumbnailUrl,
    this.thumbVideoUrl,
    this.videoKind,
    this.videoCategoryId,
  });

  factory VideoItem.fromJson(Map<String, dynamic> j) {
    return VideoItem(
      id: (j["id"] ?? "").toString(),
      title: (j["title"] ?? "").toString(),
      slug: (j["slug"] ?? "").toString(),
      description: (j["description"] ?? "").toString(),
      thumbnailUrl: (j["thumbnail_url"] ?? "").toString(),
      thumbVideoUrl: (j["thumb_video_url"] ?? "").toString(),
      videoKind: (j["video_kind"] ?? "").toString(),
      videoCategoryId: (j["video_category_id"] ?? "").toString(),
    );
  }
}
