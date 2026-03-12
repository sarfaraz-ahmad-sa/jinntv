import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';

import 'api_client.dart';
import 'home_repo.dart';
import 'home_models.dart';
import 'video_player_screen.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  // ---------------- THEME ----------------
  static const Color bg = Color(0xFF000000);
  static const Color card = Color(0xFF0F1117);
  static const Color accent = Color(0xFFE50914);
  static const Color softText = Colors.white70;
  static const Color mutedText = Colors.white54;

  // ---------------- API ----------------
  static const String api = "https://jinntv.com/api_forApp/search.php";
  static const int _limit = 30;
  static const int _minChars = 2;

  // ---------------- STATE ----------------
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focus = FocusNode();

  Timer? _debounce;
  http.Client? _client;

  bool _loading = false;
  bool _searched = false;
  String _query = "";
  String? _error;

  List<VideoItem> _results = [];
  List<String> _recentSearches = []; // Local history (could be persisted later)

  // ---------------- CATALOG CATEGORIES ----------------
  late final HomeRepository _homeRepo;
  bool _catalogLoading = true;
  List<CatalogCategory> _catalogCats = [];

  int _searchToken = 0; // helps discard old responses

  @override
  void initState() {
    super.initState();
    _client = http.Client();
    _homeRepo = HomeRepository(ApiClient(baseUrl: "https://jinntv.com"));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });
    
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    try {
      final resp = await _homeRepo.fetchCatalog(categoryId: 0, q: "");
      
      // Top 10 categories
      final filtered = resp.categories
          .where((c) => c.name.toLowerCase() != "all" && c.id != 0)
          .take(10)
          .toList();

      if (mounted) {
        setState(() {
           _catalogCats = filtered;
           _catalogLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
           _catalogLoading = false;
        });
      }
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _client?.close();
    _ctrl.dispose();
    _focus.dispose();
    super.dispose();
  }

  // ---------------- SEARCH ----------------

  void _onChanged(String value) {
    final q = value.trim();
    _query = q;

    _debounce?.cancel();

    if (q.isEmpty) {
      if (!mounted) return;
      setState(() {
        _searched = false;
        _loading = false;
        _error = null;
        _results = [];
      });
      return;
    }

    if (q.length < _minChars) {
      if (!mounted) return;
      setState(() {
        _searched = false;
        _loading = false;
        _error = null;
        _results = [];
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 350), () {
      _search(q);
    });
  }

  Future<void> _search(String q) async {
    final int currentToken = ++_searchToken;

    if (!mounted) return;
    setState(() {
      _loading = true;
      _searched = true;
      _error = null;
    });

    try {
      final uri = Uri.parse(api).replace(queryParameters: {
        "keyword": q,
        "page": "1",
        "limit": "$_limit",
      });

      final response = await _client!
          .get(uri)
          .timeout(const Duration(seconds: 12));

      if (response.statusCode != 200) {
        throw Exception("Server returned ${response.statusCode}");
      }

      final dynamic decoded = json.decode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw Exception("Invalid server response");
      }

      if (decoded["ok"] != true) {
        throw Exception(decoded["message"]?.toString() ?? "Search failed");
      }

      final itemsRaw = decoded["data"]?["items"];
      if (itemsRaw is! List) {
        throw Exception("Invalid items format");
      }

      final List<VideoItem> items = itemsRaw
          .whereType<Map>()
          .map((e) => VideoItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false);

      // Ignore stale response
      if (!mounted || currentToken != _searchToken) return;

      setState(() {
        _results = items;
        _loading = false;
      });
    } catch (e) {
      if (!mounted || currentToken != _searchToken) return;

      setState(() {
        _loading = false;
        _error = e.toString().replaceFirst("Exception: ", "");
      });
    }
  }

  void _submitSearch([String? overrideQuery]) {
    final q = overrideQuery ?? _ctrl.text.trim();
    if (overrideQuery != null) {
      _ctrl.text = overrideQuery;
      _query = overrideQuery;
      // Move cursor to end
      _ctrl.selection = TextSelection.fromPosition(TextPosition(offset: _ctrl.text.length));
    }
    
    _debounce?.cancel();
    _focus.unfocus();

    if (q.length < _minChars) {
      setState(() {
        _searched = false;
        _results = [];
        _error = null;
      });
      return;
    }
    
    if (q.isNotEmpty && !_recentSearches.contains(q)) {
      _recentSearches.insert(0, q);
      if (_recentSearches.length > 10) {
        _recentSearches.removeLast();
      }
    }
    
    _search(q);
  }

  void _clearSearch() {
    _debounce?.cancel();
    _ctrl.clear();
    _query = "";

    if (!mounted) return;
    setState(() {
      _searched = false;
      _loading = false;
      _error = null;
      _results = [];
    });

    _focus.requestFocus();
  }

  void _fillSearch(String text) {
    _ctrl.text = text;
    _query = text;
    _ctrl.selection = TextSelection.fromPosition(TextPosition(offset: text.length));
    _onChanged(text); 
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
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 8),
      child: Row(
        children: [
          IconButton(
            splashRadius: 22,
            icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
            onPressed: () => Navigator.pop(context),
          ),
          Expanded(
            child: Container(
              height: 50,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  const Icon(Icons.search_rounded, color: Colors.black54),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      focusNode: _focus,
                      onChanged: _onChanged,
                      onSubmitted: (_) => _submitSearch(),
                      textInputAction: TextInputAction.search,
                      cursorColor: accent,
                      style: const TextStyle(
                        color: Colors.black87,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: const InputDecoration(
                        hintText: "Search on JinnTV",
                        hintStyle: TextStyle(
                          color: Colors.black38,
                          fontWeight: FontWeight.w500,
                        ),
                        border: InputBorder.none,
                        isCollapsed: true,
                      ),
                    ),
                  ),
                  if (_loading)
                    const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: accent,
                      ),
                    )
                  else if (_query.isNotEmpty)
                    InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: _clearSearch,
                      child: const Padding(
                        padding: EdgeInsets.all(4),
                        child: Icon(Icons.close_rounded, color: Colors.black45),
                      ),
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
    if (!_searched && _query.isEmpty) {
       return _buildEmptyState();
    }

    if (_loading && _results.isEmpty) {
      return _skeletonList();
    }

    if (_error != null && _results.isEmpty) {
      return _errorView();
    }

    if (_results.isEmpty) {
      return _noResults();
    }

    return Column(
      children: [
        _resultsHeader(),
        Expanded(
          child: ListView.builder(
            key: ValueKey("results_$_query"),
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.only(bottom: 18, top: 4),
            itemCount: _results.length,
            cacheExtent: 1200,
            itemBuilder: (_, i) {
              final item = _results[i];
              return RepaintBoundary(
                child: _VideoCard(
                  key: ValueKey(item.id ?? '$i-${item.title}'),
                  video: item,
                  onTap: () => _open(item),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyState() {
     return Column(
       crossAxisAlignment: CrossAxisAlignment.start,
       children: [
          if (_catalogLoading)
             const Padding(
               padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
               child: SizedBox(
                  width: 20, 
                  height: 20, 
                  child: CircularProgressIndicator(strokeWidth: 2, color: accent)
               ),
             )
          else if (_catalogCats.isNotEmpty) ...[
             const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
                child: Text("Top Categories", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
             ),
             SizedBox(
               height: 40,
               child: ListView.separated(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  scrollDirection: Axis.horizontal,
                  itemCount: _catalogCats.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 8),
                  itemBuilder: (context, index) {
                     final cat = _catalogCats[index];
                     return ActionChip(
                        backgroundColor: card,
                        side: BorderSide(color: Colors.white24, width: 0.5),
                        label: Text(cat.name, style: const TextStyle(color: Colors.white)),
                        onPressed: () => _fillSearch(cat.name),
                     );
                  },
               ),
             ),
             const SizedBox(height: 12),
          ],
          
          if (_recentSearches.isNotEmpty) ...[
             const Padding(
                padding: EdgeInsets.fromLTRB(16, 12, 16, 0),
                child: Text("Recent", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
             ),
             Expanded(
               child: ListView.builder(
                 itemCount: _recentSearches.length,
                 itemBuilder: (context, index) {
                   final recent = _recentSearches[index];
                   return ListTile(
                     leading: const Icon(Icons.history, color: Colors.white54),
                     title: Text(recent, style: const TextStyle(color: Colors.white)),
                     trailing: IconButton(
                       icon: const Icon(Icons.north_west, color: Colors.white54, size: 20),
                       onPressed: () => _fillSearch(recent),
                     ),
                     onTap: () => _submitSearch(recent),
                   );
                 },
               ),
             )
          ] else ...[
             Expanded(child: _emptyHint()),
          ]
       ],
     );
  }

  Widget _resultsHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              "${_results.length} result${_results.length == 1 ? '' : 's'}",
              style: const TextStyle(
                color: softText,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (_loading)
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white54,
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyHint() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            Icon(Icons.search_rounded, color: Colors.white24, size: 78),
            SizedBox(height: 14),
            Text(
              "Search Islamic videos",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 6),
            Text(
              "Start typing to discover lectures, naats and Islamic content",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white54,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _noResults() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.video_library_outlined,
                color: Colors.white24, size: 56),
            const SizedBox(height: 12),
            const Text(
              "No videos found",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Try another keyword for \"$_query\"",
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _errorView() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded,
                color: Colors.white54, size: 44),
            const SizedBox(height: 12),
            const Text(
              "Unable to load results",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? "Unknown error",
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),
            ElevatedButton(
              onPressed: _submitSearch,
              style: ElevatedButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                ),
              ),
              child: const Text("Retry"),
            ),
          ],
        ),
      ),
    );
  }

  Widget _skeletonList() {
    return ListView.builder(
      itemCount: 6,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 18),
      itemBuilder: (_, __) {
        return const _SkeletonCard();
      },
    );
  }
}

// ---------------- VIDEO CARD ----------------

class _VideoCard extends StatelessWidget {
  final VideoItem video;
  final VoidCallback onTap;

  const _VideoCard({
    super.key,
    required this.video,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final thumb = (video.thumbnailUrl ?? "").trim();
    final title = (video.title ?? "").trim();
    final description = (video.description ?? "").trim();

    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AspectRatio(
                aspectRatio: 16 / 9,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    if (thumb.isNotEmpty)
                      CachedNetworkImage(
                        imageUrl: thumb,
                        fit: BoxFit.cover,
                        fadeInDuration: const Duration(milliseconds: 180),
                        memCacheWidth: 900,
                        placeholder: (_, __) => const _ThumbPlaceholder(),
                        errorWidget: (_, __, ___) => const _ThumbPlaceholder(),
                      )
                    else
                      const _ThumbPlaceholder(),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const CircleAvatar(
                      radius: 20,
                      backgroundColor: Color(0xFF161A22),
                      child: Icon(Icons.account_circle, color: Colors.white24, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              height: 1.25,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (description.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              description,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white54,
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Icon(Icons.more_vert, color: Colors.white54, size: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------- PLACEHOLDERS ----------------

class _ThumbPlaceholder extends StatelessWidget {
  const _ThumbPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF161A22),
      child: const Center(
        child: Icon(
          Icons.ondemand_video_rounded,
          color: Colors.white24,
          size: 38,
        ),
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Container(color: Colors.white10),
          ),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white10,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(height: 16, width: double.infinity, color: Colors.white10),
                      const SizedBox(height: 8),
                      Container(height: 14, width: 220, color: Colors.white10),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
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

  const VideoItem({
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