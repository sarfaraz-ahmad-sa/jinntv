class HomeResponse {
  final List<HomeSliderItem> slider;

  HomeResponse({required this.slider});

  factory HomeResponse.fromJson(Map<String, dynamic> json) {
    final sliderList =
        (json['slider'] is List) ? json['slider'] as List : const [];

    return HomeResponse(
      slider: sliderList
          .whereType<Map>()
          .map((m) => HomeSliderItem.fromJson(m.cast<String, dynamic>()))
          .toList(),
    );
  }
}

/* ================= ADS MODEL ================= */

class HomeAdItem {
  final String image;
  final String link;
  final String size;

  HomeAdItem({
    required this.image,
    required this.link,
    required this.size,
  });

  factory HomeAdItem.fromJson(Map<String, dynamic> json) {
    return HomeAdItem(
      image: (json['image'] ?? '').toString(),
      link: (json['link'] ?? '').toString(),
      size: (json['size'] ?? '').toString(),
    );
  }
}

/* ================= SECTIONS RESPONSE ================= */

class HomeSectionsResponse {
  final bool ok;
  final String message;
  final HomeAdItem? belowSliderAd;
  final List<HomeSection> sections;

  HomeSectionsResponse({
    required this.ok,
    required this.message,
    required this.belowSliderAd,
    required this.sections,
  });

  factory HomeSectionsResponse.fromJson(Map<String, dynamic> json) {
    final data = json['data'] as Map? ?? {};
    final sectionsJson = data['sections'] as List? ?? [];
    final below = data['below_slider_ad'];

    HomeAdItem? belowAd;
    if (below is Map) {
      belowAd = HomeAdItem.fromJson(below.cast<String, dynamic>());
    }

    return HomeSectionsResponse(
      ok: json['ok'] == true,
      message: (json['message'] ?? '').toString(),
      belowSliderAd: belowAd,
      sections: sectionsJson
          .whereType<Map>()
          .map((e) => HomeSection.fromJson(e.cast<String, dynamic>()))
          .toList(),
    );
  }
}

/* ================= SECTION ================= */

class HomeSection {
  final String key;
  final String title;
  final List<HomeVideoItem> items;
  final List<HomeAdItem> ads;

  HomeSection({
    required this.key,
    required this.title,
    required this.items,
    required this.ads,
  });

  factory HomeSection.fromJson(Map<String, dynamic> json) {
    final itemsJson = json['items'] as List? ?? [];
    final adsJson = json['ads'] as List? ?? [];

    return HomeSection(
      key: (json['tag_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      items: itemsJson
          .whereType<Map>()
          .map((e) => HomeVideoItem.fromJson(e.cast<String, dynamic>()))
          .toList(),
      ads: adsJson
          .whereType<Map>()
          .map((e) => HomeAdItem.fromJson(e.cast<String, dynamic>()))
          .toList(),
    );
  }
}

/* ================= VIDEO ITEM ================= */

class HomeVideoItem {
  final int id;
  final String slug;
  final String title;
  final String thumb;
  final String youtubeId;
  final String mp4Url;
  final String episodeHeading;
  final String seasonHeading;

  HomeVideoItem({
    required this.id,
    required this.slug,
    required this.title,
    required this.thumb,
    required this.youtubeId,
    required this.mp4Url,
    required this.episodeHeading,
    required this.seasonHeading,
  });

  factory HomeVideoItem.fromJson(Map<String, dynamic> json) {
    int _toInt(dynamic v) => int.tryParse('$v') ?? 0;
    String _toStr(dynamic v) => (v ?? '').toString();

    return HomeVideoItem(
      id: _toInt(json['id']),
      slug: _toStr(json['slug']),
      title: _toStr(json['title']),
      thumb: _toStr(json['thumb']),
      youtubeId: _toStr(json['youtube_id']),
      mp4Url: _toStr(json['mp4_url']),
      episodeHeading: _toStr(json['episode_heading']),
      seasonHeading: _toStr(json['season_heading']),
    );
  }
}

/* ================= SLIDER ITEM ================= */

class HomeSliderItem {
  final int id;
  final int position;
  final String urlType;
  final String url;
  final String isPlay;
  final String sliderType;
  final String backgroundImage;
  final int videoId;
  final String sliderTitle;
  final String page_title;

  HomeSliderItem({
    required this.id,
    required this.position,
    required this.urlType,
    required this.url,
    required this.isPlay,
    required this.sliderType,
    required this.backgroundImage,
    required this.videoId,
    required this.sliderTitle,
    required this.page_title,
  });

  factory HomeSliderItem.fromJson(Map<String, dynamic> json) {
    int _toInt(dynamic v) => int.tryParse((v ?? 0).toString()) ?? 0;
    String _toStr(dynamic v) => (v ?? '').toString();

    return HomeSliderItem(
      id: _toInt(json['id']),
      position: _toInt(json['position']),
      urlType: _toStr(json['url_type']),
      url: _toStr(json['url']),
      isPlay: _toStr(json['is_play']),
      sliderType: _toStr(json['slider_type']),
      backgroundImage: _toStr(json['background_image']),
      videoId: _toInt(json['video_id']),
      sliderTitle: _toStr(json['slider_title']),
      page_title: _toStr(json['page_title']),
    );
  }
}

/* ================= CATALOG (NEW) ================= */

class CatalogResponse {
  final bool ok;
  final String message;
  final List<CatalogCategory> categories;
  final int categoryId; // filters.category_id (0 = All)

  CatalogResponse({
    required this.ok,
    required this.message,
    required this.categories,
    required this.categoryId,
  });

  factory CatalogResponse.fromJson(Map<String, dynamic> json) {
    final data = (json['data'] as Map?)?.cast<String, dynamic>() ?? {};
    final catsJson = (data['categories'] as List? ?? []);
    final filters = (data['filters'] as Map?)?.cast<String, dynamic>() ?? {};

    int _toInt(dynamic v) => int.tryParse('$v') ?? 0;

    return CatalogResponse(
      ok: json['ok'] == true,
      message: (json['message'] ?? '').toString(),
      categoryId: _toInt(filters['category_id']),
      categories: catsJson
          .whereType<Map>()
          .map((e) => CatalogCategory.fromJson(e.cast<String, dynamic>()))
          .toList(),
    );
  }
}

class CatalogCategory {
  final int id;
  final String name;
  final String slug;

  /// API keeps items as raw maps (same shape as HomeVideoItem)
  final List<Map<String, dynamic>> items;

  CatalogCategory({
    required this.id,
    required this.name,
    required this.slug,
    required this.items,
  });

  factory CatalogCategory.fromJson(Map<String, dynamic> json) {
    int _toInt(dynamic v) => int.tryParse('$v') ?? 0;

    final itemsJson = (json['items'] as List? ?? []);
    return CatalogCategory(
      id: _toInt(json['id']),
      name: (json['name'] ?? '').toString(),
      slug: (json['slug'] ?? '').toString(),
      items: itemsJson
          .whereType<Map>()
          .map((e) => e.cast<String, dynamic>())
          .toList(),
    );
  }
}
