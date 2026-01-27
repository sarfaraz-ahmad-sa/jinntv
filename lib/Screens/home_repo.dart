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

print("resp=${resp}");

    int totalAds = 0;
    for (final s in resp.sections) {
      totalAds += s.ads.length;
    

    }
    // print("HOME_SECTIONS sections=${resp.sections.length} totalAds=$totalAds");

    if (resp.ok) {
      await DBHelper.saveHomeSectionsToCache(resp);
    }

    return resp; 
  }
}
