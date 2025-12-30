import 'api_client.dart';
import 'home_models.dart';

class HomeRepository {
  final ApiClient api;
  HomeRepository(this.api);

  Future<HomeResponse> fetchHome() async {
    final json = await api.getJson("/api_forApp/home.php");
    return HomeResponse.fromJson(json as Map<String, dynamic>);
  }

  Future<HomeSectionsResponse> fetchHomeSections() async {
    final json = await api.getJson("/api_forApp/home_sections.php");
    return HomeSectionsResponse.fromJson(json as Map<String, dynamic>);
  }
}
