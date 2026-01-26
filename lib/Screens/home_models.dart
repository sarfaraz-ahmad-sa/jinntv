class HomeResponse {
  final List<HomeSliderItem> slider;
  final List<HomeAdItem> ads; // 👈 NEW

  HomeResponse({
    required this.slider,
    required this.ads, // 👈 NEW
  });

  factory HomeResponse.fromJson(Map<String, dynamic> json) {
    final sliderList =
        (json['slider'] is List) ? (json['slider'] as List) : const <dynamic>[];

    final adsList =
        (json['ads'] is List) ? (json['ads'] as List) : const <dynamic>[]; // 👈 NEW

    return HomeResponse(
      slider: sliderList
          .whereType<Map>()
          .map((m) => HomeSliderItem.fromJson(m.cast<String, dynamic>()))
          .toList(),
      ads: adsList
          .whereType<Map>()
          .map((m) => HomeAdItem.fromJson(m.cast<String, dynamic>()))
          .toList(), // 👈 NEW
    );
  }
}

class HomeAdItem {
  final String image;
  final String link;
  final String size; // ✅ add

  HomeAdItem({
    required this.image,
    required this.link,
    this.size = '',
  });

  factory HomeAdItem.fromJson(Map<String, dynamic> json) {
    return HomeAdItem(
      image: (json['image'] ?? '').toString(),
      link: (json['link'] ?? '').toString(),
      size: (json['size'] ?? '').toString(),
    );
  }
}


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

class HomeSectionsResponse {
  final bool ok;
  final String message;
  final List<HomeSection> sections;

  HomeSectionsResponse({
    required this.ok,
    required this.message,
    required this.sections,
  });

  factory HomeSectionsResponse.fromJson(Map<String, dynamic> json) {
    final data =
        (json['data'] is Map) ? (json['data'] as Map) : <String, dynamic>{};
    final list =
        (data['sections'] is List) ? (data['sections'] as List) : const <dynamic>[];

    return HomeSectionsResponse(
      ok: (json['ok'] == true),
      message: (json['message'] ?? '').toString(),
      sections: list
          .whereType<Map>()
          .map((m) => HomeSection.fromJson(m.cast<String, dynamic>()))
          .toList(),
    );
  }
}

class HomeSection {
  final String key;
  final String title;
  final List<HomeVideoItem> items;
  final List<HomeAdItem> ads; // ✅ add

  HomeSection({
    required this.key,
    required this.title,
    required this.items,
    required this.ads, // ✅ add
  });

  factory HomeSection.fromJson(Map<String, dynamic> json) {
    final list =
        (json['items'] is List) ? (json['items'] as List) : const <dynamic>[];

    final adsList =
        (json['ads'] is List) ? (json['ads'] as List) : const <dynamic>[]; // ✅ add

    return HomeSection(
      // ✅ API me tag_id aa raha hai, key nahi
      key: (json['key'] ?? json['tag_id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      items: list
          .whereType<Map>()
          .map((m) => HomeVideoItem.fromJson(m.cast<String, dynamic>()))
          .toList(),
      ads: adsList
          .whereType<Map>()
          .map((m) => HomeAdItem.fromJson(m.cast<String, dynamic>()))
          .toList(),
    );
  }
}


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
    int _toInt(dynamic v) => int.tryParse((v ?? 0).toString()) ?? 0;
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
