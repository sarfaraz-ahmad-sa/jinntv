import 'api_client.dart';
import 'home_models.dart';
import '../db/db_helper.dart'; // ✅ adjust path


class HomeRepository {
  final ApiClient api;
  HomeRepository(this.api);

  Future<HomeResponse> fetchHomeWithLog() async {
    const endpoint = "/api_forApp/home.php";
    try {
      final json = await api.getJson(endpoint);

      await DBHelper.addApiLog(
        endpoint: endpoint,
        statusCode: 200,
        req: null,
        res: json,
      );

      return HomeResponse.fromJson(json);
    } catch (e) {
      await DBHelper.addApiLog(
        endpoint: endpoint,
        statusCode: -1,
        req: null,
        res: {"error": e.toString()},
      );
      rethrow;
    }
  }

  Future<HomeSectionsResponse> fetchHomeSectionsAndCache() async {
    const endpoint = "/api_forApp/home_sections.php";
    try {
      final json = await api.getJson(endpoint);

      await DBHelper.addApiLog(
        endpoint: endpoint,
        statusCode: 200,
        req: null,
        res: json,
      );

      final resp = HomeSectionsResponse.fromJson(json);
      if (resp.ok) {
        await DBHelper.saveHomeSectionsToCache(resp);
      }
      return resp;
    } catch (e) {
      await DBHelper.addApiLog(
        endpoint: endpoint,
        statusCode: -1,
        req: null,
        res: {"error": e.toString()},
      );
      rethrow;
    }
  }
}
