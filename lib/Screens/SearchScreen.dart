import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'api_client.dart';
import 'home_repo.dart';
import 'home_models.dart';
import 'video_player_screen.dart';
import 'app_shell.dart';
import '../theme/jinntv_theme.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  // ---------------- THEME ----------------
  static const Color card = Color(0xFF111318);
  static const Color accent = JinnTvTheme.pink;
  static const Color softText = Colors.white70;
  static const Color mutedText = Colors.white54;
  static const Color field = Color(0xFF0E1116);
  static const Color fieldBorder = Color(0x22FFFFFF);

  // ---------------- API ----------------
  static const String api = "https://jinntv.com/api_forApp/search.php";
  static const int _limit = 20;
  static const int _minChars = 1;

  // ---------------- STATE ----------------
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focus = FocusNode();
  final ScrollController _scroll = ScrollController();

  Timer? _debounce;
  http.Client? _client;

  bool _loading = false;
  bool _loadingMore = false;
  bool _searched = false;
  bool _hasMore = false;

  String _query = "";
  String? _error;
  String? _friendlyMessage;
  bool _fallbackUsed = false;

  int _page = 1;
  int _searchToken = 0;

  List<VideoItem> _results = [];
  List<String> _recentSearches = [];
  List<String> _apiSuggestions = [];

  // ---------------- CACHE ----------------
  final Map<String, List<VideoItem>> _queryCache = {};
  final Map<String, List<String>> _suggestionsCache = {};
  final Map<String, String?> _friendlyCache = {};
  final Map<String, bool> _fallbackCache = {};
  final Map<String, DateTime> _cacheTime = {};
  static const Duration _cacheTtl = Duration(minutes: 10);

  // ---------------- CATALOG ----------------
  late final HomeRepository _homeRepo;
  bool _catalogLoading = true;
  List<CatalogCategory> _catalogCats = [];

  @override
  void initState() {
    super.initState();
    _client = http.Client();
    _homeRepo = HomeRepository(ApiClient(baseUrl: "https://jinntv.com"));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _focus.requestFocus();
    });

    _scroll.addListener(_onScroll);
    _loadCatalog();
    _loadRecentSearches();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _client?.close();
    _ctrl.dispose();
    _focus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  // ---------------- INIT LOADS ----------------

  Future<void> _loadCatalog() async {
    try {
      final resp = await _homeRepo.fetchCatalog(categoryId: 0, q: "");

      final filtered = resp.categories
          .where((c) => c.name.toLowerCase() != "all" && c.id != 0)
          .take(10)
          .toList();

      if (!mounted) return;
      setState(() {
        _catalogCats = filtered;
        _catalogLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _catalogLoading = false;
      });
    }
  }

  Future<void> _loadRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getStringList("jinntv_recent_searches") ?? [];
    if (!mounted) return;
    setState(() {
      _recentSearches = saved;
    });
  }

  Future<void> _saveRecentSearches() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList("jinntv_recent_searches", _recentSearches);
  }

  // ---------------- HELPERS ----------------

  void _onScroll() {
    if (!_scroll.hasClients) return;
    if (_loading || _loadingMore || !_hasMore) return;

    final position = _scroll.position;
    if (position.pixels >= position.maxScrollExtent - 350) {
      _loadMore();
    }
  }

  bool _isCacheFresh(String q) {
    final time = _cacheTime[q];
    if (time == null) return false;
    return DateTime.now().difference(time) <= _cacheTtl;
  }

  void _addToRecent(String q) {
    final normalized = q.trim();
    if (normalized.isEmpty) return;

    _recentSearches.remove(normalized);
    _recentSearches.insert(0, normalized);

    if (_recentSearches.length > 10) {
      _recentSearches = _recentSearches.take(10).toList();
    }

    _saveRecentSearches();
  }

  List<String> _buildSuggestions() {
    final q = _ctrl.text.trim().toLowerCase();
    final Set<String> suggestions = {};

    for (final item in _apiSuggestions) {
      if (item.trim().isNotEmpty) suggestions.add(item.trim());
    }

    if (q.isEmpty) {
      suggestions.addAll(_recentSearches);
      for (final cat in _catalogCats) {
        if (cat.name.trim().isNotEmpty) suggestions.add(cat.name.trim());
      }
      return suggestions.take(12).toList();
    }

    for (final item in _recentSearches) {
      if (item.toLowerCase().contains(q)) {
        suggestions.add(item);
      }
    }

    for (final cat in _catalogCats) {
      if (cat.name.toLowerCase().contains(q)) {
        suggestions.add(cat.name);
      }
    }

    for (final entry in _queryCache.entries) {
      for (final item in entry.value) {
        final title = (item.title ?? "").trim();
        if (title.isNotEmpty && title.toLowerCase().contains(q)) {
          suggestions.add(title);
          if (suggestions.length >= 12) break;
        }
      }
      if (suggestions.length >= 12) break;
    }

    return suggestions.take(12).toList();
  }

  void _handleBack() {
    _focus.unfocus();

    if (Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
      return;
    }

    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => const AppShell(),
      ),
    );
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
        _loadingMore = false;
        _error = null;
        _friendlyMessage = null;
        _fallbackUsed = false;
        _results = [];
        _apiSuggestions = [];
        _page = 1;
        _hasMore = false;
      });
      return;
    }

    if (_queryCache.containsKey(q) && _isCacheFresh(q)) {
      if (!mounted) return;
      setState(() {
        _searched = true;
        _loading = false;
        _error = null;
        _page = 1;
        _results = List<VideoItem>.from(_queryCache[q]!);
        _apiSuggestions = List<String>.from(_suggestionsCache[q] ?? []);
        _friendlyMessage = _friendlyCache[q];
        _fallbackUsed = _fallbackCache[q] ?? false;
        _hasMore = _results.length >= _limit;
      });
    } else {
      if (mounted) {
        setState(() {
          _apiSuggestions = _buildSuggestions();
        });
      }
    }

    _debounce = Timer(const Duration(milliseconds: 150), () {
      _submitSearch();
    });

    if (mounted) setState(() {});
  }

  Future<void> _search(String q, {bool loadMore = false}) async {
    final int currentToken = ++_searchToken;
    final int nextPage = loadMore ? _page + 1 : 1;

    if (!mounted) return;

    if (!loadMore) {
      try {
        _client?.close();
      } catch (_) {}
      _client = http.Client();
    }

    setState(() {
      if (loadMore) {
        _loadingMore = true;
      } else {
        _loading = true;
        _searched = true;
        _error = null;
        _page = 1;
        _hasMore = false;

        if (!_queryCache.containsKey(q) || !_isCacheFresh(q)) {
          _results = [];
        }
      }
    });

    try {
      final uri = Uri.parse(api).replace(queryParameters: {
        "keyword": q,
        "page": "$nextPage",
        "limit": "$_limit",
      });

      final response = await _client!
          .get(uri)
          .timeout(const Duration(seconds: 10));

      if (response.statusCode != 200) {
        throw Exception("Server returned ${response.statusCode}");
      }

      final dynamic decoded = json.decode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw Exception("Invalid server response");
      }

      final bool ok = decoded["ok"] == true;
      final Map<String, dynamic> data =
          (decoded["data"] is Map<String, dynamic>)
              ? decoded["data"] as Map<String, dynamic>
              : <String, dynamic>{};

      final itemsRaw = data["items"];
      if (itemsRaw is! List) {
        throw Exception("Invalid items format");
      }

      final suggestionsRaw = data["suggestions"];
      final List<String> suggestions = suggestionsRaw is List
          ? suggestionsRaw
              .map((e) => e.toString().trim())
              .where((e) => e.isNotEmpty)
              .toList()
          : [];

      final List<VideoItem> items = itemsRaw
          .whereType<Map>()
          .map((e) => VideoItem.fromJson(Map<String, dynamic>.from(e)))
          .toList(growable: false);

      final bool hasMore = data["has_more"] == true ||
          ((data["total_pages"] is num) &&
              (data["page"] is num) &&
              (data["page"] as num) < (data["total_pages"] as num));

      final String? friendly = data["friendly_message"]?.toString();
      final bool fallbackUsed = data["fallback_used"] == true;

      if (!mounted || currentToken != _searchToken) return;

      setState(() {
        if (loadMore) {
          _results.addAll(items);
          _page = nextPage;
        } else {
          _results = items;
          _page = 1;
          _apiSuggestions = suggestions;
          _friendlyMessage = friendly;
          _fallbackUsed = fallbackUsed;
        }

        _loading = false;
        _loadingMore = false;
        _error = ok ? null : (decoded["message"]?.toString() ?? "Search issue");
        _hasMore = hasMore;
      });

      if (!loadMore) {
        _queryCache[q] = List<VideoItem>.from(_results);
        _suggestionsCache[q] = List<String>.from(_apiSuggestions);
        _friendlyCache[q] = _friendlyMessage;
        _fallbackCache[q] = _fallbackUsed;
        _cacheTime[q] = DateTime.now();
      }
    } catch (_) {
      if (!mounted || currentToken != _searchToken) return;

      setState(() {
        _loading = false;
        _loadingMore = false;
        _error = "Please check your internet and try again.";
      });
    }
  }

  void _submitSearch([String? overrideQuery]) {
    final q = (overrideQuery ?? _ctrl.text).trim();

    if (overrideQuery != null) {
      _ctrl.text = overrideQuery;
      _query = overrideQuery;
      _ctrl.selection = TextSelection.fromPosition(
        TextPosition(offset: _ctrl.text.length),
      );
    }

    _debounce?.cancel();
    _focus.unfocus();

    if (q.isEmpty) {
      setState(() {
        _searched = false;
        _results = [];
        _apiSuggestions = [];
        _error = null;
        _friendlyMessage = null;
        _fallbackUsed = false;
        _page = 1;
        _hasMore = false;
      });
      return;
    }

    _addToRecent(q);
    _search(q);
  }

  Future<void> _loadMore() async {
    final q = _ctrl.text.trim();
    if (q.isEmpty) return;
    await _search(q, loadMore: true);
  }

  void _clearSearch() {
    _debounce?.cancel();
    _ctrl.clear();
    _query = "";

    if (!mounted) return;
    setState(() {
      _searched = false;
      _loading = false;
      _loadingMore = false;
      _error = null;
      _friendlyMessage = null;
      _fallbackUsed = false;
      _results = [];
      _apiSuggestions = [];
      _page = 1;
      _hasMore = false;
    });

    _focus.requestFocus();
  }

  void _fillSearch(String text) {
    _ctrl.text = text;
    _query = text;
    _ctrl.selection =
        TextSelection.fromPosition(TextPosition(offset: text.length));
    setState(() {});
  }

  void _removeRecent(String text) {
    setState(() {
      _recentSearches.remove(text);
    });
    _saveRecentSearches();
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
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (didPop) return;
        _handleBack();
      },
      child: Scaffold(
        backgroundColor: JinnTvTheme.bg,
        body: Stack(
          children: [
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: JinnTvTheme.backgroundGradient,
                ),
              ),
            ),
            Positioned(
              top: -90,
              left: -60,
              child: Container(
                width: 240,
                height: 240,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: JinnTvTheme.purple.withOpacity(.20),
                ),
              ),
            ),
            Positioned(
              top: 110,
              right: -70,
              child: Container(
                width: 200,
                height: 200,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: JinnTvTheme.pink.withOpacity(.14),
                ),
              ),
            ),
            Positioned(
              bottom: -70,
              left: 30,
              child: Container(
                width: 180,
                height: 180,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: JinnTvTheme.blue.withOpacity(.08),
                ),
              ),
            ),
            SafeArea(
              child: CustomScrollView(
                controller: _scroll,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                slivers: [
                  SliverToBoxAdapter(child: _searchBar()),
                  SliverFillRemaining(
                    hasScrollBody: true,
                    child: _body(),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _searchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 8),
      child: Row(
        children: [
          Container(
            child: IconButton(
              splashRadius: 22,
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 26,
              ),
              onPressed: _handleBack,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: fieldBorder),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  const Icon(
                    Icons.search_rounded,
                    color: Colors.white54,
                    size: 24,
                  ),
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
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: const InputDecoration(
                        hintText: "Search on JinnTV",
                        hintStyle: TextStyle(
                          color: Colors.white38,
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
                        child: Icon(Icons.close_rounded, color: Colors.white54),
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
    final currentText = _ctrl.text.trim();
    final showSuggestions =
        currentText.isNotEmpty && (!_searched || (_results.isEmpty && !_loading));

    if (!_searched && currentText.isEmpty) {
      return _buildIdleState();
    }

    if (showSuggestions && _results.isEmpty && !_loading) {
      return _buildSuggestionsView();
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
          child: RefreshIndicator(
            color: accent,
            backgroundColor: card,
            onRefresh: () async => _submitSearch(),
            child: GridView.builder(
              key: ValueKey("results_$_query"),
              physics: const BouncingScrollPhysics(
                parent: AlwaysScrollableScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 20),
              itemCount: _results.length + (_loadingMore ? 2 : 0),
              cacheExtent: 2200,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: MediaQuery.of(context).size.width >= 900
                    ? 4
                    : MediaQuery.of(context).size.width >= 600
                        ? 3
                        : 2,
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: 0.78,
              ),
              itemBuilder: (_, i) {
                if (i >= _results.length) {
                  return const _GridLoadingTile();
                }
                final item = _results[i];
                return RepaintBoundary(
                  child: _VideoGridCard(
                    key: ValueKey(item.id ?? '$i-${item.title}'),
                    video: item,
                    onTap: () => _open(item),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildIdleState() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_catalogLoading)
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: accent,
              ),
            ),
          )
        else if (_catalogCats.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Text(
              "Top Categories",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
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
                  backgroundColor: JinnTvTheme.card,
                  side: BorderSide(color: JinnTvTheme.border, width: 0.8),
                  label: Text(
                    cat.name,
                    style: const TextStyle(color: Colors.white),
                  ),
                  onPressed: () {
                    _fillSearch(cat.name);
                    _submitSearch(cat.name);
                  },
                );
              },
            ),
          ),
          const SizedBox(height: 12),
        ],
        if (_recentSearches.isNotEmpty)
          Expanded(child: _recentList())
        else
          Expanded(child: _emptyHint()),
      ],
    );
  }

  Widget _buildSuggestionsView() {
    final suggestions = _buildSuggestions();

    if (suggestions.isEmpty) {
      return _buildIdleState();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_friendlyMessage != null && _friendlyMessage!.trim().isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              _friendlyMessage!,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 12.5,
              ),
            ),
          ),
        Expanded(
          child: ListView.separated(
            padding: const EdgeInsets.only(top: 4),
            itemCount: suggestions.length,
            separatorBuilder: (_, __) => const Divider(
              color: Colors.white12,
              height: 1,
              indent: 16,
              endIndent: 16,
            ),
            itemBuilder: (context, index) {
              final s = suggestions[index];
              return ListTile(
                leading: const Icon(Icons.search, color: Colors.white54),
                title: Text(
                  s,
                  style: const TextStyle(color: Colors.white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                trailing:
                    const Icon(Icons.north_west, color: Colors.white38, size: 18),
                onTap: () => _submitSearch(s),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _recentList() {
    return ListView.builder(
      itemCount: _recentSearches.length,
      itemBuilder: (context, index) {
        final recent = _recentSearches[index];
        return ListTile(
          leading: const Icon(Icons.history, color: Colors.white54),
          title: Text(recent, style: const TextStyle(color: Colors.white)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.north_west, color: Colors.white54, size: 20),
                onPressed: () => _fillSearch(recent),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white38, size: 18),
                onPressed: () => _removeRecent(recent),
              ),
            ],
          ),
          onTap: () => _submitSearch(recent),
        );
      },
    );
  }

  Widget _resultsHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "${_results.length} result${_results.length == 1 ? '' : 's'}",
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          if ((_friendlyMessage ?? '').isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                _friendlyMessage!,
                style: TextStyle(
                  color: _fallbackUsed ? Colors.white54 : Colors.white38,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _emptyHint() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.search_rounded, color: Colors.white24, size: 78),
            SizedBox(height: 14),
            Text(
              "Search videos on JinnTV",
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            SizedBox(height: 6),
            Text(
              "Start typing to discover shows, episodes and Islamic content",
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
            const Icon(Icons.search_off_rounded, color: Colors.white24, size: 56),
            const SizedBox(height: 12),
            Text(
              _friendlyMessage ?? "No exact match found",
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 10),
            if (_apiSuggestions.isNotEmpty) ...[
              const Text(
                "Try these searches",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: _apiSuggestions.map((s) {
                  return ActionChip(
                    backgroundColor: JinnTvTheme.card,
                    side: BorderSide(color: JinnTvTheme.border, width: 0.8),
                    label: Text(
                      s,
                      style: const TextStyle(color: Colors.white),
                    ),
                    onPressed: () => _submitSearch(s),
                  );
                }).toList(),
              ),
            ],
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
            const Icon(
              Icons.wifi_off_rounded,
              color: Colors.white54,
              size: 44,
            ),
            const SizedBox(height: 12),
            const Text(
              "Check your connection",
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _error ?? "Please try again.",
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white54,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 14),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: JinnTvTheme.primaryGradient,
                borderRadius: BorderRadius.circular(22),
              ),
              child: ElevatedButton(
                onPressed: _submitSearch,
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(22),
                  ),
                ),
                child: const Text("Retry"),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _skeletonList() {
    return GridView.builder(
      itemCount: 8,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: MediaQuery.of(context).size.width >= 900
            ? 4
            : MediaQuery.of(context).size.width >= 600
                ? 3
                : 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.78,
      ),
      itemBuilder: (_, __) => const _GridSkeletonCard(),
    );
  }
}

// ---------------- VIDEO CARD ----------------

class _GridLoadingTile extends StatelessWidget {
  const _GridLoadingTile();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: SizedBox(
        width: 18,
        height: 18,
        child: CircularProgressIndicator(
          strokeWidth: 2,
          color: Colors.white54,
        ),
      ),
    );
  }
}

class _VideoGridCard extends StatelessWidget {
  final VideoItem video;
  final VoidCallback onTap;

  const _VideoGridCard({
    super.key,
    required this.video,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final thumb = (video.thumbnailUrl ?? "").trim();
    final title = (video.title ?? "").trim();

    return Material(
      color: JinnTvTheme.card,
      borderRadius: BorderRadius.circular(14),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              color: const Color(0xFF0B0D12),
              child: AspectRatio(
                aspectRatio: 10 / 9,
                child: thumb.isNotEmpty
                    ? CachedNetworkImage(
                        imageUrl: thumb,
                        fit: BoxFit.cover,
                        fadeInDuration: const Duration(milliseconds: 120),
                        memCacheWidth: 720,
                        placeholder: (_, __) => const _ThumbPlaceholder(),
                        errorWidget: (_, __, ___) => const _ThumbPlaceholder(),
                      )
                    : const _ThumbPlaceholder(),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
              child: Text(
                title.isEmpty ? "Untitled Video" : title,
                maxLines: 5,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13.5,
                  height: 1.25,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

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
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Material(
        color: JinnTvTheme.card,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                color: const Color(0xFF0B0D12),
                child: AspectRatio(
                  aspectRatio: 16 / 9,
                  child: thumb.isNotEmpty
                      ? CachedNetworkImage(
                          imageUrl: thumb,
                          fit: BoxFit.contain,
                          fadeInDuration: const Duration(milliseconds: 120),
                          memCacheWidth: 1000,
                          placeholder: (_, __) => const _ThumbPlaceholder(),
                          errorWidget: (_, __, ___) => const _ThumbPlaceholder(),
                        )
                      : const _ThumbPlaceholder(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title.isEmpty ? "Untitled Video" : title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              height: 1.28,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (description.isNotEmpty) ...[
                            const SizedBox(height: 5),
                            Text(
                              description,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 12.5,
                                height: 1.3,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    const Padding(
                      padding: EdgeInsets.only(top: 2),
                      child: Icon(
                        Icons.more_vert,
                        color: Colors.white38,
                        size: 20,
                      ),
                    ),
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
          size: 42,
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
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
      child: Material(
        color: JinnTvTheme.card,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
              child: AspectRatio(
                aspectRatio: 16 / 9,
                child: Container(color: Colors.white10),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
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
    );
  }
}

class _GridSkeletonCard extends StatelessWidget {
  const _GridSkeletonCard();

  @override
  Widget build(BuildContext context) {
    return Material(
      color: JinnTvTheme.card,
      borderRadius: BorderRadius.circular(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Container(color: Colors.white10),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(10, 10, 10, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 14, width: double.infinity, color: Colors.white10),
                const SizedBox(height: 8),
                Container(height: 12, width: 120, color: Colors.white10),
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