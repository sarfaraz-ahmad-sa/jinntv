// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';
import 'package:share_plus/share_plus.dart';

import 'api_client.dart';

enum _PlayerMode { none, youtube, mp4 }

class VideoPlayerScreen extends StatefulWidget {
  final String? title;
  final String? youtubeId;
  final String? mp4Url; 
  final int? videoId; 

  const VideoPlayerScreen({
    super.key,
    this.title,
    this.youtubeId,
    this.mp4Url,
    this.videoId,
  });

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  final api = ApiClient(baseUrl: "https://jinntv.com");

  static const Color _bg = Colors.black;
  static const Color _accent = Color(0xFFE50914);

  bool loading = true;
  String? err;

  Map<String, dynamic> _video = {};
  List<dynamic> _languages = [];
  List<dynamic> _moreEpisodes = [];
  List<dynamic> _relatedVideos = [];
  String _selectedLang = "";

  YoutubePlayerController? _yt;
  VideoPlayerController? _vp;
  _PlayerMode _mode = _PlayerMode.none;

  int _ytErrorCode = 0;
  bool get _ytHasError => _ytErrorCode != 0;

  bool _descExpanded = false;

  // MP4 overlay controls
  bool _mp4OverlayVisible = true;
  Timer? _overlayTimer;

  // Netflix actions states (local only)
  bool _inMyList = false;
  bool _downloading = false;
  bool _downloaded = false;

  // ✅ avoid multiple related fallback fetches
  bool _relatedEnsured = false;

  // ✅ avoid YouTube error setState spam
  int _lastYtError = 0;

  // ---------- helpers ----------
  String _s(dynamic v) => (v ?? '').toString().trim();
  int _i(dynamic v) => int.tryParse((v ?? 0).toString()) ?? 0;

  String _makeAbsoluteUrl(String baseUrl, String url) {
    final s = url.trim();
    if (s.isEmpty) return '';
    final uri = Uri.tryParse(s);
    if (uri != null && uri.hasScheme) return s;
    return Uri.parse(baseUrl).resolve(s).toString();
  }

  String _extractYoutubeId(String input) {
    final s = input.trim();
    if (s.isEmpty) return '';

    final idLike = RegExp(r'^[a-zA-Z0-9_-]{11}$');
    if (idLike.hasMatch(s)) return s;

    final uri = Uri.tryParse(s);
    if (uri == null) return '';

    if (uri.host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
      return uri.pathSegments.first;
    }

    final v = uri.queryParameters['v'];
    if (v != null && v.isNotEmpty) return v;

    if (uri.pathSegments.length >= 2) {
      final a = uri.pathSegments[0];
      final b = uri.pathSegments[1];
      if (a == 'shorts' || a == 'embed') return b;
    }

    return '';
  }

  List<Map<String, dynamic>> _normalizedLanguages() {
    final out = <Map<String, dynamic>>[];

    for (final it in _languages) {
      if (it is! Map) continue;

      final lang = _s(it["language"]);
      if (lang.isEmpty) continue;

      final y = _s(it["youtube_id"] ?? it["video_youtube_id"] ?? it["youtubeId"]);
      final mp4 = _s(it["mp4_url"] ?? it["video_url"] ?? it["mp4Url"]);

      out.add({
        "language": lang,
        "youtube_id": y,
        "mp4_url": mp4,
      });
    }

    // unique by language
    final seen = <String>{};
    return out.where((m) {
      final key = _s(m["language"]).toLowerCase();
      if (seen.contains(key)) return false;
      seen.add(key);
      return true;
    }).toList();
  }

  String _pickYoutubeRawForLang() {
    final langs = _normalizedLanguages();
    if (langs.isNotEmpty && _selectedLang.isNotEmpty) {
      for (final m in langs) {
        final lang = _s(m["language"]);
        if (lang.toLowerCase() == _selectedLang.toLowerCase()) {
          final y = _s(m["youtube_id"]);
          if (y.isNotEmpty) return y;
        }
      }
    }

    return _s(_video["youtube_id"] ??
        _video["video_youtube_id"] ??
        widget.youtubeId ??
        "");
  }

  String _pickMp4Url() {
    final langs = _normalizedLanguages();
    if (langs.isNotEmpty && _selectedLang.isNotEmpty) {
      for (final m in langs) {
        final lang = _s(m["language"]);
        if (lang.toLowerCase() == _selectedLang.toLowerCase()) {
          final mp4raw = _s(m["mp4_url"]);
          final abs = _makeAbsoluteUrl(api.baseUrl, mp4raw);
          if (abs.isNotEmpty) return abs;
        }
      }
    }

    final raw = _s(_video["mp4_url"] ?? _video["video_url"] ?? widget.mp4Url ?? "");
    return _makeAbsoluteUrl(api.baseUrl, raw);
  }

  String _pickThumbUrl() {
    final raw = _s(
      _video["thumbnail_image"] ??
          _video["video_thumbnail_image"] ??
          _video["thumb"] ??
          _video["background_image"] ??
          "",
    );
    return raw.isEmpty ? '' : _makeAbsoluteUrl(api.baseUrl, raw);
  }

  String _pickPosterFromItem(Map item) {
    final raw = _s(
      item["video_thumbnail_image"] ??
          item["thumbnail_image"] ??
          item["thumb"] ??
          item["background_image"] ??
          item["video_thumbnail_image_homepage"] ??
          item["video_thumbnail_image_netflix"] ??
          item["video_thumbnail_image_homepage_netflix"] ??
          "",
    );
    return raw.isEmpty ? '' : _makeAbsoluteUrl(api.baseUrl, raw);
  }

  // ---------- share ----------
  String _currentShareUrl() {
    final yRaw = _pickYoutubeRawForLang();
    final yId = _extractYoutubeId(yRaw);
    if (yId.isNotEmpty) return "https://www.youtube.com/watch?v=$yId";

    final mp4 = _pickMp4Url();
    if (mp4.isNotEmpty) return mp4;

    final slug = _s(_video["slug"]);
    if (slug.isNotEmpty) return "https://www.jinntv.com/video/$slug";

    return "https://www.jinntv.com";
  }

  Future<void> _shareCurrent() async {
    final url = _currentShareUrl();
    final title = _s(_video["title"] ?? _video["video_title"] ?? widget.title);
    final text = title.isNotEmpty ? "$title\n$url" : url;
    await Share.share(text);
  }

  // ---------- MP4 overlay ----------
  void _showMp4Overlay({bool autoHide = true}) {
    _overlayTimer?.cancel();
    if (!mounted) return;
    if (!_mp4OverlayVisible) setState(() => _mp4OverlayVisible = true);

    if (autoHide) {
      _overlayTimer = Timer(const Duration(seconds: 3), () {
        if (!mounted) return;
        if (_mp4OverlayVisible) setState(() => _mp4OverlayVisible = false);
      });
    }
  }

  void _toggleMp4Overlay() {
    if (!mounted) return;
    final next = !_mp4OverlayVisible;
    setState(() => _mp4OverlayVisible = next);
    if (next) _showMp4Overlay(autoHide: true);
  }

  Future<void> _toggleMp4PlayPause() async {
    final c = _vp;
    if (c == null) return;

    if (c.value.isPlaying) {
      await c.pause();
      _showMp4Overlay(autoHide: false);
    } else {
      await c.play();
      _showMp4Overlay(autoHide: true);
    }
    if (mounted) setState(() {});
  }

  // ✅ MP4 fullscreen: separate route + same controller => resume OK
  Future<void> _openMp4FullScreen() async {
    if (_vp == null || !_vp!.value.isInitialized) return;

    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _Mp4FullScreenPage(
          controller: _vp!,
          accent: _accent,
        ),
      ),
    );

    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  Future<void> _openYoutubeFullScreen() async {
    if (_yt == null) return;

    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => _YoutubeFullScreenPage(controller: _yt!),
      ),
    );

    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    _load();
  }

  @override
  void dispose() {
    _overlayTimer?.cancel();
    _yt?.dispose();
    _vp?.dispose();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  // ---------- Related fallback ----------
  Future<void> _ensureRelatedNotEmpty() async {
    if (_relatedEnsured) return;
    _relatedEnsured = true;

    if (_relatedVideos.isNotEmpty) return;

    if (_moreEpisodes.isNotEmpty) {
      _relatedVideos = List<dynamic>.from(_moreEpisodes);
      return;
    }

    final fromSections = await _fetchFallbackFromHomeSections();
    if (fromSections.isNotEmpty) {
      _relatedVideos = fromSections;
      return;
    }

    final fromHome = await _fetchFallbackFromHomeSlider();
    if (fromHome.isNotEmpty) {
      _relatedVideos = fromHome;
      return;
    }

    _relatedVideos = [];
  }

  Future<List<dynamic>> _fetchFallbackFromHomeSections() async {
    try {
      final res = await api.getJson("/api_forApp/home_sections.php?limit=30");
      if (res is! Map) return const [];
      if (res["ok"] != true) return const [];

      final data = res["data"];
      if (data is! Map) return const [];

      final sections = data["sections"];
      if (sections is! List) return const [];

      final out = <Map<String, dynamic>>[];

      for (final sec in sections) {
        if (sec is! Map) continue;
        final items = sec["items"];
        if (items is! List) continue;

        for (final it in items) {
          if (it is! Map) continue;

          final id = _i(it["id"]);
          if (id <= 0) continue;

          final title = _s(it["title"]);
          final thumb = _s(it["thumb"]);
          final youtubeId = _s(it["youtube_id"]);
          final mp4 = _s(it["mp4_url"]);

          out.add({
            "id": id,
            "title": title,
            "video_title": title,
            "thumb": thumb,
            "thumbnail_image": thumb,
            "video_thumbnail_image": thumb,
            "youtube_id": youtubeId,
            "video_youtube_id": youtubeId,
            "mp4_url": mp4,
          });

          if (out.length >= 60) break;
        }
        if (out.length >= 60) break;
      }

      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<List<dynamic>> _fetchFallbackFromHomeSlider() async {
    try {
      final res = await api.getJson("/api_forApp/home.php");
      if (res is! Map) return const [];
      final slider = res["slider"];
      if (slider is! List) return const [];

      final out = <Map<String, dynamic>>[];

      for (final it in slider) {
        if (it is! Map) continue;

        final vid = _i(it["video_id"]);
        if (vid <= 0) continue;

        final title = _s(it["slider_title"]).isNotEmpty
            ? _s(it["slider_title"])
            : _s(it["page_title"]);

        final bg = _s(it["background_image"]);

        out.add({
          "id": vid,
          "title": title,
          "video_title": title,
          "background_image": bg,
          "thumb": bg,
          "thumbnail_image": bg,
          "video_thumbnail_image": bg,
          "youtube_id": "",
          "video_youtube_id": "",
          "mp4_url": "",
        });

        if (out.length >= 60) break;
      }

      return out;
    } catch (_) {
      return const [];
    }
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      err = null;
    });

    _relatedEnsured = false; 
    _ytErrorCode = 0;
    _lastYtError = 0;

    try {
      final passedYoutube = _s(widget.youtubeId);
      final passedMp4 = _makeAbsoluteUrl(api.baseUrl, _s(widget.mp4Url));
      final passedTitle = _s(widget.title);

      if (passedYoutube.isNotEmpty || passedMp4.isNotEmpty) {
        _video = {
          "title": passedTitle,
          "youtube_id": passedYoutube,
          "mp4_url": passedMp4,
          "video_description": "",
        };
        _languages = [];
        _moreEpisodes = [];
        _relatedVideos = [];
        _selectedLang = "";

        await _preparePlayer(reuseIfSame: true);
        await _ensureRelatedNotEmpty();

        if (!mounted) return;
        setState(() => loading = false);
        return;
      }

      final vid = widget.videoId;
      if (vid == null || vid <= 0) throw Exception("Missing videoId");

      final res = await api.getJson("/api_forApp/video_detail.php?vid=$vid");
      if (res is! Map) throw Exception("Unexpected API response type");
      if (res["ok"] != true) {
        throw Exception(res["message"]?.toString() ?? "API error");
      }

      final data = (res["data"] is Map) ? (res["data"] as Map) : {};
      final videoMap = (data["video"] is Map) ? (data["video"] as Map) : {};

      _video = videoMap.cast<String, dynamic>();
      _languages = (_video["languages"] is List) ? (_video["languages"] as List) : [];
      _moreEpisodes = (data["more_episodes"] is List) ? (data["more_episodes"] as List) : [];
      _relatedVideos = (data["related_videos"] is List) ? (data["related_videos"] as List) : [];

      final langs = _normalizedLanguages();
      _selectedLang = langs.isNotEmpty ? _s(langs.first["language"]) : "";

      await _preparePlayer(reuseIfSame: true);
      await _ensureRelatedNotEmpty();

      if (!mounted) return;
      setState(() => loading = false);
    } catch (e) {
      try {
        await _ensureRelatedNotEmpty();
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        loading = false;
        err = e.toString();
      });
    }
  }

  Future<void> _preparePlayer({required bool reuseIfSame}) async {
    final youtubeRaw = _pickYoutubeRawForLang();
    final youtubeId = _extractYoutubeId(youtubeRaw);
    final mp4 = _pickMp4Url();

    // reuse YouTube if same id
    if (reuseIfSame && youtubeId.isNotEmpty && _mode == _PlayerMode.youtube && _yt != null) {
      if (_yt!.initialVideoId == youtubeId) return;
    }

    // reuse MP4 if same url
    if (reuseIfSame && mp4.isNotEmpty && _mode == _PlayerMode.mp4 && _vp != null) {
      final cur = _vp!.dataSource;
      if (cur == mp4 && _vp!.value.isInitialized) return;
    }

    _ytErrorCode = 0;
    _lastYtError = 0;

    _yt?.dispose();
    _vp?.dispose();
    _yt = null;
    _vp = null;
    _mode = _PlayerMode.none;

    if (youtubeId.isNotEmpty) {
      final c = YoutubePlayerController(
        initialVideoId: youtubeId,
        flags: const YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          disableDragSeek: false,
          enableCaption: true,
          isLive: false,
        ),
      );

      c.addListener(() {
        final v = c.value;
        if (!v.hasError) return;
        final code = v.errorCode;
        if (code == 0 || code == _lastYtError) return;
        _lastYtError = code;
        if (mounted) setState(() => _ytErrorCode = code);
      });

      _yt = c;
      _mode = _PlayerMode.youtube;
      return;
    }

    if (mp4.isNotEmpty) {
      final c = VideoPlayerController.networkUrl(Uri.parse(mp4));
      _vp = c;
      await c.initialize();
      await c.setLooping(true);
      await c.play();
      _mode = _PlayerMode.mp4;

      _showMp4Overlay(autoHide: true);
      return;
    }

    throw Exception("No playable source (youtube/mp4 empty)");
  }

  Future<void> _changeLanguage(String newLang) async {
    if (newLang == _selectedLang) return;

    setState(() {
      _selectedLang = newLang;
      loading = true;
      err = null;
      _downloaded = false;
    });

    _relatedEnsured = false;

    try {
      await _preparePlayer(reuseIfSame: false); // language switch should force
      await _ensureRelatedNotEmpty();
      if (!mounted) return;
      setState(() => loading = false);
    } catch (e) {
      try {
        await _ensureRelatedNotEmpty();
      } catch (_) {}

      if (!mounted) return;
      setState(() {
        loading = false;
        err = e.toString();
      });
    }
  }

  Future<void> _playFromItem(Map item) async {
    setState(() {
      loading = true;
      err = null;
      _downloaded = false;
    });

    _relatedEnsured = false;

    try {
      final id = _i(item["id"]);
      if (id > 0) {
        final res = await api.getJson("/api_forApp/video_detail.php?vid=$id");
        if (res is! Map || res["ok"] != true) {
          throw Exception(res is Map ? (res["message"]?.toString() ?? "Load error") : "Load error");
        }

        final data = (res["data"] is Map) ? (res["data"] as Map) : {};
        final videoMap = (data["video"] is Map) ? (data["video"] as Map) : {};

        _video = videoMap.cast<String, dynamic>();
        _languages = (_video["languages"] is List) ? (_video["languages"] as List) : [];
        _moreEpisodes = (data["more_episodes"] is List) ? (data["more_episodes"] as List) : _moreEpisodes;
        _relatedVideos = (data["related_videos"] is List) ? (data["related_videos"] as List) : _relatedVideos;

        final langs = _normalizedLanguages();
        _selectedLang = langs.isNotEmpty ? _s(langs.first["language"]) : "";

        await _preparePlayer(reuseIfSame: false);
        await _ensureRelatedNotEmpty();
      } else {
        _video = item.cast<String, dynamic>();
        _languages = [];
        _moreEpisodes = [];
        _selectedLang = "";
        await _preparePlayer(reuseIfSame: false);
        await _ensureRelatedNotEmpty();
      }

      if (!mounted) return;
      setState(() => loading = false);
    } catch (e) {
      try {
        await _ensureRelatedNotEmpty();
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        loading = false;
        err = e.toString();
      });
    }
  }

  // ---------- UI ----------
  Widget _netImage(String url, {BoxFit fit = BoxFit.cover, int? memW}) {
    final u = url.trim();
    if (u.isEmpty) return Container(color: Colors.white10);
    return CachedNetworkImage(
      imageUrl: u,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 120),
      memCacheWidth: memW ?? 700,
      placeholder: (_, __) => Container(
        color: Colors.white10,
        alignment: Alignment.center,
        child: const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(strokeWidth: 2),
        ),
      ),
      errorWidget: (_, __, ___) => Container(
        color: Colors.white10,
        alignment: Alignment.center,
        child: const Icon(Icons.image_not_supported_outlined, color: Colors.white54),
      ),
    );
  }

  Widget _glassIcon({required IconData icon, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(22),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.black.withOpacity(0.35),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white.withOpacity(0.10)),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }

  Widget _titleRow(String title) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      child: Text(
        title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w900),
      ),
    );
  }

  Widget _descriptionBlock() {
    final desc = _s(_video["video_description"] ?? _video["description"] ?? "");
    if (desc.isEmpty) return const SizedBox.shrink();

    final maxLines = _descExpanded ? 20 : 3;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            desc,
            maxLines: maxLines,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white70, height: 1.35),
          ),
          const SizedBox(height: 6),
          InkWell(
            onTap: () => setState(() => _descExpanded = !_descExpanded),
            child: Text(
              _descExpanded ? "Less" : "More",
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _moreLikeThisTab() {
    final items = _relatedVideos.whereType<Map>().toList();

    if (items.isEmpty) {
      return const Center(child: Text("No related videos", style: TextStyle(color: Colors.white70)));
    }

    // ✅ smooth scrolling
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.68,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final m = items[i].cast<dynamic, dynamic>();
        final name = _s(m["video_title"] ?? m["title"]);
        final poster = _pickPosterFromItem(m.cast<String, dynamic>());

        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => _playFromItem(m),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Stack(
              fit: StackFit.expand,
              children: [
                _netImage(poster, fit: BoxFit.cover, memW: 500),
                Container(
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.bottomCenter,
                      end: Alignment.topCenter,
                      colors: [Colors.black87, Colors.transparent],
                    ),
                  ),
                ),
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 8,
                  child: Text(
                    name,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ✅ HERO PLAYER (custom fullscreen used)
  Widget _heroPlayer() {
    final thumb = _pickThumbUrl();

    if (_mode == _PlayerMode.youtube && _yt != null) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _netImage(thumb, fit: BoxFit.cover, memW: 900),
            YoutubePlayer(
              controller: _yt!,
              showVideoProgressIndicator: true,
              progressIndicatorColor: _accent,
              bottomActions: const [
                CurrentPosition(),
                ProgressBar(isExpanded: true),
                RemainingDuration(),
              ],
            ),
            Positioned(
              left: 6,
              right: 6,
              top: 6,
              child: SafeArea(
                bottom: false,
                child: Row(
                  children: [
                    _glassIcon(
                      icon: Icons.arrow_back,
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    const Spacer(),
                    _glassIcon(
                      icon: Icons.share_outlined,
                      onTap: _shareCurrent,
                    ),
                    const SizedBox(width: 8),
                    _glassIcon(
                      icon: Icons.fullscreen,
                      onTap: _openYoutubeFullScreen,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    if (_mode == _PlayerMode.mp4 && _vp != null && _vp!.value.isInitialized) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: GestureDetector(
          onTap: _toggleMp4Overlay,
          child: Stack(
            fit: StackFit.expand,
            children: [
              _netImage(thumb, fit: BoxFit.cover, memW: 900),
              FittedBox(
                fit: BoxFit.cover,
                child: SizedBox(
                  width: _vp!.value.size.width,
                  height: _vp!.value.size.height,
                  child: VideoPlayer(_vp!),
                ),
              ),
              AnimatedOpacity(
                opacity: _mp4OverlayVisible ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: IgnorePointer(
                  ignoring: !_mp4OverlayVisible,
                  child: Container(
                    color: Colors.black.withOpacity(0.20),
                    child: Stack(
                      children: [
                        Center(
                          child: IconButton(
                            iconSize: 66,
                            color: Colors.white,
                            icon: Icon(
                              _vp!.value.isPlaying ? Icons.pause_circle_outline : Icons.play_circle_outline,
                            ),
                            onPressed: _toggleMp4PlayPause,
                          ),
                        ),
                        Positioned(
                          left: 6,
                          right: 6,
                          top: 6,
                          child: SafeArea(
                            bottom: false,
                            child: Row(
                              children: [
                                _glassIcon(
                                  icon: Icons.arrow_back,
                                  onTap: () => Navigator.of(context).maybePop(),
                                ),
                                const Spacer(),
                                _glassIcon(
                                  icon: Icons.share_outlined,
                                  onTap: _shareCurrent,
                                ),
                                const SizedBox(width: 8),
                                _glassIcon(
                                  icon: Icons.fullscreen,
                                  onTap: _openMp4FullScreen,
                                ),
                              ],
                            ),
                          ),
                        ),
                        Positioned(
                          left: 10,
                          right: 10,
                          bottom: 6,
                          child: VideoProgressIndicator(
                            _vp!,
                            allowScrubbing: true,
                            colors: VideoProgressColors(
                              playedColor: _accent,
                              bufferedColor: Colors.white30,
                              backgroundColor: Colors.white12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _netImage(thumb, fit: BoxFit.cover, memW: 900),
          Container(color: Colors.black.withOpacity(0.72)),
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.error_outline, color: Colors.white70, size: 46),
                const SizedBox(height: 10),
                Text(
                  _ytHasError ? "This video is unavailable" : "Unable to play",
                  style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700),
                ),
                if (_ytHasError) ...[
                  const SizedBox(height: 6),
                  Text("Error code: $_ytErrorCode", style: const TextStyle(color: Colors.white60)),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = _s(_video["title"] ?? _video["video_title"] ?? widget.title);

    if (loading) {
      return Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: Stack(
            children: [
              Positioned.fill(child: Container(color: _bg)),
              Align(
                alignment: Alignment.topLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
              const Center(child: CircularProgressIndicator()),
            ],
          ),
        ),
      );
    }

    if (err != null) {
      return Scaffold(
        backgroundColor: _bg,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
                const SizedBox(height: 12),
                Text(title.isEmpty ? "Player" : title,
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w700)),
                const SizedBox(height: 12),
                Text(err!, style: const TextStyle(color: Colors.white70)),
                const SizedBox(height: 16),
                ElevatedButton(
                  onPressed: _load,
                  style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.black),
                  child: const Text("Retry"),
                ),
                const SizedBox(height: 14),
                const Divider(color: Colors.white24),
                const SizedBox(height: 8),
                const Text("More like this",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16)),
                const SizedBox(height: 10),
                Expanded(child: _moreLikeThisTab()),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _bg,
      resizeToAvoidBottomInset: false,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            _heroPlayer(),
            _titleRow(title.isEmpty ? "Video" : title),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.share_outlined, color: Colors.white),
                    onPressed: _shareCurrent,
                  ),
                  const SizedBox(width: 6),
                  IconButton(
                    icon: Icon(_inMyList ? Icons.check : Icons.add, color: Colors.white),
                    onPressed: () => setState(() => _inMyList = !_inMyList),
                  ),
                  const Spacer(),
                ],
              ),
            ),
            _descriptionBlock(),
            Expanded(child: _moreLikeThisTab()),
          ],
        ),
      ),
    );
  }
}

// =========================
// ✅ MP4 Fullscreen Page
// =========================
class _Mp4FullScreenPage extends StatefulWidget {
  final VideoPlayerController controller;
  final Color accent;

  const _Mp4FullScreenPage({
    required this.controller,
    required this.accent,
  });

  @override
  State<_Mp4FullScreenPage> createState() => _Mp4FullScreenPageState();
}

class _Mp4FullScreenPageState extends State<_Mp4FullScreenPage> {
  bool overlay = true;
  Timer? t;

  void showOverlay({bool autoHide = true}) {
    t?.cancel();
    if (!mounted) return;
    if (!overlay) setState(() => overlay = true);
    if (autoHide) {
      t = Timer(const Duration(seconds: 3), () {
        if (!mounted) return;
        if (overlay) setState(() => overlay = false);
      });
    }
  }

  @override
  void initState() {
    super.initState();
    showOverlay(autoHide: true);
  }

  @override
  void dispose() {
    t?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;

    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        top: false,
        bottom: false,
        child: GestureDetector(
          onTap: () {
            setState(() => overlay = !overlay);
            if (overlay) showOverlay(autoHide: true);
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              Center(
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: SizedBox(
                    width: c.value.size.width,
                    height: c.value.size.height,
                    child: VideoPlayer(c),
                  ),
                ),
              ),
              AnimatedOpacity(
                opacity: overlay ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: IgnorePointer(
                  ignoring: !overlay,
                  child: Container(
                    color: Colors.black.withOpacity(0.25),
                    child: Stack(
                      children: [
                        Center(
                          child: IconButton(
                            iconSize: 70,
                            color: Colors.white,
                            icon: Icon(
                              c.value.isPlaying ? Icons.pause_circle_outline : Icons.play_circle_outline,
                            ),
                            onPressed: () async {
                              if (c.value.isPlaying) {
                                await c.pause();
                                showOverlay(autoHide: false);
                              } else {
                                await c.play();
                                showOverlay(autoHide: true);
                              }
                              if (mounted) setState(() {});
                            },
                          ),
                        ),
                        Positioned(
                          left: 10,
                          top: 30,
                          child: IconButton(
                            icon: const Icon(Icons.arrow_back, color: Colors.white),
                            onPressed: () => Navigator.of(context).pop(),
                          ),
                        ),
                        Positioned(
                          left: 12,
                          right: 12,
                          bottom: 16,
                          child: VideoProgressIndicator(
                            c,
                            allowScrubbing: true,
                            colors: VideoProgressColors(
                              playedColor: widget.accent,
                              bufferedColor: Colors.white30,
                              backgroundColor: Colors.white12,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _YoutubeFullScreenPage extends StatelessWidget {
  final YoutubePlayerController controller;

  const _YoutubeFullScreenPage({required this.controller});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          children: [
            Center(
              child: YoutubePlayer(
                controller: controller,
                showVideoProgressIndicator: true,
              ),
            ),
            Positioned(
              top: 30,
              left: 10,
              child: IconButton(
                icon: const Icon(Icons.arrow_back, color: Colors.white),
                onPressed: () => Navigator.of(context).pop(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
