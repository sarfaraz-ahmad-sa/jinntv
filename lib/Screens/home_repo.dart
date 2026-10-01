import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'home_models.dart';
import '../db/db_helper.dart';

class HomeRepository {
  final ApiClient api;
  HomeRepository(this.api);

  // Version 2 prevents older public home cache from masking user-specific data.
  static const String _cacheKeyHomeBundle = 'home_bundle_v3';
  static const String _cacheKeyCatalogPrefix = 'catalog_v1';
  static const int _ttlSeconds = 60;

  Future<String?> _activeUserId() async {
    final id = (await DBHelper.getActiveUserId())?.trim();
    final numeric = int.tryParse(id ?? '');
    if (numeric == null || numeric <= 0) return null;
    // getActiveUserId is a locally stored identity; server must authorize it.
    return numeric.toString();
  }

  String _homeCacheKey(String? userId) =>
      '${_cacheKeyHomeBundle}_${userId == null ? 'guest' : 'user_$userId'}';

  /// Cache-first UI method. Network refresh is stored for the same identity.
  Future<HomeBundle> fetchHomeCacheFirst({bool forceRefresh = false}) async {
    final userId = await _activeUserId();
    final cacheKey = _homeCacheKey(userId);
    if (kDebugMode) {
      debugPrint('[JinnTV Home] userId=${userId ?? "guest"}, forceRefresh=$forceRefresh');
    }

    if (!forceRefresh) {
      final cached = await DBHelper.getCachedBundle(cacheKey);
      if (cached != null) {
        _refreshHomeInBackground(userId, cacheKey);
        return cached;
      }
    }

    final fresh = await _fetchFromNetworkAndMerge(userId: userId);
    if (await _activeUserId() == userId) {
      await DBHelper.setCachedBundle(
        cacheKey,
        fresh,
        ttlSeconds: _ttlSeconds,
      );
    }
    return fresh;
  }

  Future<HomeBundle> refreshHome() => fetchHomeCacheFirst(forceRefresh: true);

  Future<void> _refreshHomeInBackground(
    String? userId,
    String cacheKey,
  ) async {
    try {
      final fresh = await _fetchFromNetworkAndMerge(userId: userId);
      if (await _activeUserId() != userId) return;
      await DBHelper.setCachedBundle(
        cacheKey,
        fresh,
        ttlSeconds: _ttlSeconds,
      );
    } catch (_) {
      // Cached response remains available if refresh fails.
    }
  }

  Future<HomeBundle> _fetchFromNetworkAndMerge({String? userId}) async {
    const epSlider = '/api_forApp/home.php';
    const epSections = '/api_forApp/home_sections.php';

    Map<String, dynamic> sliderJson = const {};
    Map<String, dynamic> sectionsJson = const {};

    try {
      sliderJson = await api.getJson(epSlider);
      await DBHelper.addApiLog(
        endpoint: epSlider,
        statusCode: 200,
        req: null,
        res: sliderJson,
      );
    } catch (e) {
      await _logEndpointError(epSlider, e);
      rethrow;
    }

    final sectionsQuery = <String, String>{
      'limit': '20',
      if (userId != null) 'user_id': userId,
    };

    try {
      sectionsJson = await api.getJson(epSections, query: sectionsQuery);
      if (kDebugMode) {
        final rawSections = ((sectionsJson['data'] as Map?)?['sections'] as List?) ?? const [];
        for (final entry in rawSections) {
          if (entry is! Map) continue;
          if (entry['tag_id'].toString() == '52') {
            debugPrint('[JinnTV Home] tag52 raw items=${(entry['items'] as List?)?.length ?? 0} '
                'for userId=${userId ?? "guest"}');
          }
        }
      }
      await DBHelper.addApiLog(
        endpoint: epSections,
        statusCode: 200,
        req: sectionsQuery,
        res: sectionsJson,
      );
    } catch (e) {
      await _logEndpointError(epSections, e, req: sectionsQuery);
      rethrow;
    }

    final slider = _parseSliderItems(sliderJson);
    final ok = sectionsJson['ok'] == true;
    final message = (sectionsJson['message'] ?? '').toString();
    final data = (sectionsJson['data'] as Map?)?.cast<String, dynamic>() ?? {};
    final base = (data['base'] ?? '').toString();

    HomeAdItem? belowAd;
    final below = data['below_slider_ad'];
    if (below is Map) {
      belowAd = HomeAdItem.fromJson(below.cast<String, dynamic>());
    }

    final sectionsJsonList = (data['sections'] as List? ?? []);
    final sections = sectionsJsonList
        .whereType<Map>()
        .map((e) => HomeSection.fromJson(e.cast<String, dynamic>()))
        .toList();

    final cleaned = _filterSectionsForUser(sections, isLoggedIn: userId != null);
    if (kDebugMode) {
      final cw = cleaned.where((s) => s.tagId.toString() == '52').toList();
      debugPrint('[JinnTV Home] tag52 visible=${cw.isNotEmpty} '
          'items=${cw.isEmpty ? 0 : cw.first.items.length}');
    }

    return HomeBundle(
      ok: ok,
      message: message,
      base: base,
      slider: slider,
      belowSliderAd: belowAd,
      sections: cleaned,
    );
  }

  List<HomeSliderItem> _parseSliderItems(Map<String, dynamic> sliderJson) {
    final data = (sliderJson['data'] as Map?)?.cast<String, dynamic>();
    final list = (sliderJson['slider'] is List)
        ? (sliderJson['slider'] as List)
        : ((data?['slider'] is List) ? (data!['slider'] as List) : const []);

    return list
        .whereType<Map>()
        .map((m) => HomeSliderItem.fromJson(m.cast<String, dynamic>()))
        .toList();
  }

  List<HomeSection> _filterSectionsForUser(
    List<HomeSection> sections, {
    required bool isLoggedIn,
  }) {
    final out = <HomeSection>[];
    for (final s in sections) {
      // Tag 52 had needs_user=false in the old server response. Treat it as
      // user-specific regardless, so guests never see public tagged videos.
      final title = s.title.toLowerCase().trim();
      final isContinueWatching = s.tagId.toString() == '52' ||
          title == 'continue watching' ||
          title == 'continue watching for';
      final requiresUser = s.needsUser || isContinueWatching;

      if (requiresUser && !isLoggedIn) continue;
      if (s.items.isEmpty) continue;
      out.add(s);
    }
    return out;
  }

  Future<void> _logEndpointError(
    String endpoint,
    Object e, {
    Map<String, String>? req,
  }) async {
    await DBHelper.addApiLog(
      endpoint: endpoint,
      statusCode: (e is ApiHttpException) ? e.statusCode : 0,
      req: req,
      res: {
        'error': e.toString(),
        if (e is ApiHttpException) 'body': e.body,
        if (e is ApiHttpException) 'url': e.uri.toString(),
      },
    );
  }

  /// Typed catalog + accurate logs; unchanged behavior.
  Future<CatalogResponse> fetchCatalog({int categoryId = 0, String q = ''}) async {
    final key =
        '$_cacheKeyCatalogPrefix-cat_${categoryId.toString()}-q_${q.trim()}';
    const endpoint = '/api_forApp/catalog.php';
    final qs = {
      'category_id': categoryId.toString(),
      'q': q,
    };

    try {
      final json = await api.getJson(endpoint, query: qs);
      await DBHelper.addApiLog(
        endpoint: '$endpoint?category_id=$categoryId&q=$q',
        statusCode: 200,
        req: qs,
        res: json,
      );

      final resp = CatalogResponse.fromJson(json);
      await DBHelper.setCachedCatalog(
        key,
        resp,
        ttlSeconds: _ttlSeconds,
      );
      return resp;
    } catch (e) {
      final cached = await DBHelper.getCachedCatalog(key);
      if (cached != null) {
        _refreshCatalogInBackground(categoryId: categoryId, q: q, key: key);
        return cached;
      }

      await DBHelper.addApiLog(
        endpoint: '$endpoint?category_id=$categoryId&q=$q',
        statusCode: (e is ApiHttpException) ? e.statusCode : 0,
        req: qs,
        res: {
          'error': e.toString(),
          if (e is ApiHttpException) 'body': e.body,
          if (e is ApiHttpException) 'url': e.uri.toString(),
        },
      );
      rethrow;
    }
  }

  Future<void> _refreshCatalogInBackground({
    required int categoryId,
    required String q,
    required String key,
  }) async {
    const endpoint = '/api_forApp/catalog.php';
    final qs = {
      'category_id': categoryId.toString(),
      'q': q,
    };

    try {
      final json = await api.getJson(endpoint, query: qs);
      await DBHelper.addApiLog(
        endpoint: '$endpoint?category_id=$categoryId&q=$q',
        statusCode: 200,
        req: qs,
        res: json,
      );
      final resp = CatalogResponse.fromJson(json);
      await DBHelper.setCachedCatalog(
        key,
        resp,
        ttlSeconds: _ttlSeconds,
      );
    } catch (e) {
      await DBHelper.addApiLog(
        endpoint: '$endpoint?category_id=$categoryId&q=$q (bg)',
        statusCode: (e is ApiHttpException) ? e.statusCode : 0,
        req: qs,
        res: {
          'error': e.toString(),
          if (e is ApiHttpException) 'body': e.body,
          if (e is ApiHttpException) 'url': e.uri.toString(),
        },
      );
    }
  }
}
