import 'api_client.dart';
import 'home_models.dart';
import '../db/db_helper.dart';

class HomeRepository {
  final ApiClient api;
  HomeRepository(this.api);

  Future<HomeResponse> fetchHomeWithLog() async {
    const endpoint = "/api_forApp/home.php";
    final json = await api.getJson(endpoint);

    await DBHelper.addApiLog(
      endpoint: endpoint,
      statusCode: 200,
      req: null,
      res: json,
    );

    return HomeResponse.fromJson(json);
  }

  Future<HomeSectionsResponse> fetchHomeSectionsAndCache() async {
    const endpoint = "/api_forApp/home_sections.php";
    final json = await api.getJson(endpoint);

    await DBHelper.addApiLog(
      endpoint: endpoint,
      statusCode: 200,
      req: null,
      res: json,
    );

    final resp = HomeSectionsResponse.fromJson(json);

    int totalAds = 0;
    for (final s in resp.sections) {
      totalAds += s.ads.length;
    }

    if (resp.ok) {
      await DBHelper.saveHomeSectionsToCache(resp);
    }

    return resp;
  }

  /// ✅ NEW: Catalog API (Categories + Filter)
  Future<CatalogResponse> fetchCatalog({
    int categoryId = 0,
    String q = "",
  }) async {
    const endpoint = "/api_forApp/catalog.php";

    final json = await api.getJson(
      endpoint,
      query: {
        "category_id": categoryId.toString(),
        "q": q,
      },
    );

    // ✅ Optional log (same style)
    await DBHelper.addApiLog(
      endpoint: "$endpoint?category_id=$categoryId&q=$q",
      statusCode: 200,
      req: {"category_id": categoryId, "q": q},
      res: json,
    );

    return CatalogResponse.fromJson(json);
  }
}
  