import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';

import 'video_player_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  // ---------------- THEME ----------------
  static const bg = Color(0xFF000000);
  static const card = Color(0xFF0F1117);
  static const accent = Color(0xFFE50914); // YouTube / Netflix red

  // ---------------- STATE ----------------
  final _ctrl = TextEditingController();
  final _focus = FocusNode();
  Timer? _debounce;

  bool loading = false;
  bool searched = false;
  String query = "";
  String? error;

  List<VideoItem> results = [];

  static const api = "https://jinntv.com/api_forApp/search.php";

  @override
  void initState() {
    super.initState();
    // Auto-focus search on open
    Future.microtask(() => _focus.requestFocus());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  // ---------------- SEARCH ----------------
  void _onChanged(String v) {
    query = v.trim();

    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 300), () {
      if (query.isEmpty) {
        setState(() {
          results.clear();
          searched = false;
        });
        return;
      }
      _search(query);
    });
  }

  Future<void> _search(String q) async {
    setState(() {
      loading = true;
      searched = true;
      error = null;
    });

    try {
      final uri = Uri.parse(api).replace(queryParameters: {
        "keyword": q,
        "page": "1",
        "limit": "50",
      });

      final res = await http.get(uri);
      final map = json.decode(res.body);

      if (map["ok"] != true) {
        throw Exception(map["message"] ?? "Search failed");
      }

      final items = (map["data"]["items"] as List)
          .map((e) => VideoItem.fromJson(e))
          .toList();

      setState(() => results = items);
    } catch (e) {
      error = e.toString();
    } finally {
      setState(() => loading = false);
    }
  }

  void _open(VideoItem v) {
    HapticFeedback.selectionClick();
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VideoPlayerScreen(
          videoId: int.tryParse(v.id ?? "") ?? 0,
          title: v.title,
        ),
      ),
    );
  }

  // ---------------- UI ----------------
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: Column(
          children: [
            _searchBar(),
            Expanded(child: _body()),
          ],
        ),
      ),
    );
  }

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 12, 8, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  const Icon(Icons.search, color: Colors.black54),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      focusNode: _focus,
                      style: const TextStyle(
                        color: Colors.black87,
                        fontWeight: FontWeight.w600,
                      ),
                      cursorColor: accent,
                      onChanged: _onChanged,
                      textInputAction: TextInputAction.search,
                      decoration: const InputDecoration(
                        hintText: "Search on JinnTV",
                        hintStyle: TextStyle(color: Colors.black38),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                  if (query.isNotEmpty)
                    InkWell(
                      onTap: () {
                        _ctrl.clear();
                        setState(() {
                          query = "";
                          results.clear();
                          searched = false;
                        });
                      },
                      child: const Icon(Icons.close, color: Colors.black45),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _body() {
    if (!searched) {
      return _emptyHint();
    }

    if (loading) {
      return _shimmer();
    }

    if (error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline,
                  color: Colors.white54, size: 40),
              const SizedBox(height: 12),
              const Text(
                "Unable to load results",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                error!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (results.isEmpty) {
      return _noResults();
    }

    return ListView.builder(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 15),
      itemCount: results.length,
      itemBuilder: (_, i) => _VideoCard(
        video: results[i],
        onTap: () => _open(results[i]),
      ),
    );
  }

  Widget _emptyHint() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.search, color: Colors.white24, size: 80),
          SizedBox(height: 12),
          Text(
            "Search Islamic videos",
            style: TextStyle(color: Colors.white, fontSize: 18),
          ),
          SizedBox(height: 6),
          Text(
            "Start typing to see results",
            style: TextStyle(color: Colors.white54),
          ),
        ],
      ),
    );
  }

  Widget _noResults() {
    return Center(
      child: Text(
        "No videos found",
        style: TextStyle(color: Colors.white.withOpacity(0.7)),
      ),
    );
  }

  Widget _shimmer() {
    return ListView.builder(
      itemCount: 6,
      itemBuilder: (_, __) => Padding(
        padding: const EdgeInsets.all(14),
        child: Container(
          height: 210,
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(16),
          ),
        ),
      ),
    );
  }
}

// ---------------- VIDEO CARD (YouTube Style) ----------------

class _VideoCard extends StatelessWidget {
  final VideoItem video;
  final VoidCallback onTap;

  const _VideoCard({required this.video, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Thumbnail
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: video.thumbnailUrl ?? "",
                      fit: BoxFit.cover,
                      placeholder: (_, __) =>
                          Container(color: Colors.white10),
                      errorWidget: (_, __, ___) =>
                          Container(color: Colors.white10),
                    ),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Color(0xCC000000),
                            Color(0x00000000),
                          ],
                        ),
                      ),
                    ),
                    const Center(
                      child: Icon(
                        Icons.play_circle_fill_rounded,
                        color: Colors.white,
                        size: 40,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 5),

            // Title
            Text(
              video.title ?? "",
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 4),

            // Description
            Text(
              video.description ?? "",
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ---------------- MODEL ----------------

class VideoItem {
  final String? id;
  final String? title;
  final String? description;
  final String? thumbnailUrl;

  VideoItem({
    this.id,
    this.title,
    this.description,
    this.thumbnailUrl,
  });

  factory VideoItem.fromJson(Map<String, dynamic> j) {
    return VideoItem(
      id: j["id"]?.toString(),
      title: j["title"]?.toString(),
      description: j["description"]?.toString(),
      thumbnailUrl: j["thumbnail_url"]?.toString(),
    );
  }
}
