// lib/Screens/video_player_screen.dart
// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:screen_brightness/screen_brightness.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import 'SearchScreen.dart';
import 'video_hero_player.dart';

const String kYouTubeApiKey = "AIzaSyDbjc5NU_fXtSRevHe-1QIKBxyh765H8mc";

class EpisodeItem {
  final int? videoId;
  final String title;
  final String thumbUrl;
  final String? youtubeId;
  final String? mp4Url;
  final String? description;
  final List<String> tags;
  final Duration? duration;

  final int likeCount;
  final int dislikeCount;
  final int subscribeCount;
  final bool subscribeEnabled;
  final String subscribeLabel;
  final String subscribeUrl;
  final String myReaction;
  final bool isSubscribed;

  const EpisodeItem({
    this.videoId,
    required this.title,
    required this.thumbUrl,
    this.youtubeId,
    this.mp4Url,
    this.description,
    this.tags = const [],
    this.duration,
    this.likeCount = 0,
    this.dislikeCount = 0,
    this.subscribeCount = 0,
    this.subscribeEnabled = false,
    this.subscribeLabel = "Subscribe",
    this.subscribeUrl = "",
    this.myReaction = "none",
    this.isSubscribed = false,
  });

  static String _s(dynamic v) => (v ?? "").toString().trim();
  static int? _i(dynamic v) => int.tryParse((v ?? "").toString().trim());
  static int _int(dynamic v) => int.tryParse((v ?? "").toString().trim()) ?? 0;

  static bool _bool(dynamic v) {
    final s = (v ?? "").toString().trim().toLowerCase();
    return s == "1" || s == "true" || s == "yes";
  }

  factory EpisodeItem.fromApi(Map<String, dynamic> j) {
    final yt = _s(j["youtube_id"]).isEmpty ? _s(j["video_youtube_id"]) : _s(j["youtube_id"]);
    final mp4 = _s(j["mp4_url"]);

    final keywords = _s(j["page_meta_keywords"]);
    final parsedTags = keywords.isEmpty
        ? const <String>[]
        : keywords
            .split(",")
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .take(12)
            .toList();

    return EpisodeItem(
      videoId: _i(j["id"]),
      title: _s(j["video_title"]).isEmpty ? _s(j["title"]) : _s(j["video_title"]),
      thumbUrl: _s(j["thumbnail_image"]).isEmpty ? _s(j["video_thumbnail_image"]) : _s(j["thumbnail_image"]),
      youtubeId: yt.isEmpty ? null : yt,
      mp4Url: mp4.isEmpty ? null : mp4,
      description: _s(j["video_description"]).isEmpty ? _s(j["description"]) : _s(j["video_description"]),
      tags: parsedTags,
      likeCount: _int(j["like_count"]),
      dislikeCount: _int(j["dislike_count"]),
      subscribeCount: _int(j["subscribe_count"]),
      subscribeEnabled: _bool(j["subscribe_enabled"]),
      subscribeLabel: _s(j["subscribe_label"]).isEmpty ? "Subscribe" : _s(j["subscribe_label"]),
      subscribeUrl: _s(j["subscribe_url"]),
      myReaction: _s(j["my_reaction"]).isEmpty ? "none" : _s(j["my_reaction"]),
      isSubscribed: _bool(j["is_subscribed"]),
    );
  }

  bool get isPlayable {
    final yt = (youtubeId ?? "").trim();
    final mp4 = (mp4Url ?? "").trim();
    return yt.isNotEmpty || mp4.isNotEmpty;
  }
}

class VideoPlayerScreen extends StatefulWidget {
  final String? title;
  final String? youtubeId;
  final String? mp4Url;
  final int? videoId;

  final String? thumbUrl;
  final String? description;
  final List<String>? tags;

  final List<EpisodeItem>? moreEpisodes;
  final List<EpisodeItem>? moreLikeThis;

  const VideoPlayerScreen({
    super.key,
    this.title,
    this.youtubeId,
    this.mp4Url,
    this.videoId,
    this.thumbUrl,
    this.description,
    this.tags,
    this.moreEpisodes,
    this.moreLikeThis,
  });

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> with WidgetsBindingObserver {
  PlayerMode _mode = PlayerMode.none;
  YoutubePlayerController? _yt;
  VideoPlayerController? _vp;

  bool loading = true;
  String? err;

  int _loadGen = 0;
  bool _popping = false;
  bool _disposed = false;

  double _brightness = 0.5;
  bool _showBrightnessOverlay = false;
  Timer? _brightnessOverlayTimer;

  Timer? _debounceStats;
  int _views = 0;
  int _likes = 0;
  int _dislikes = 0;
  int _comments = 0;
  String? _channelId;

  bool _subscribeEnabled = false;
  String _subscribeLabel = "Subscribe";
  String? _subscribeUrl;
  int _subscribeCount = 0;

  DateTime? _publishedAt;
  int _matchPercent = 0;

  bool _liked = false;
  bool _disliked = false;
  bool _addedToList = false;
  bool _isSubscribed = false;

  final Color _accent = const Color(0xFFE53935);

  late EpisodeItem _current;

  List<EpisodeItem> _apiEpisodes = [];
  List<EpisodeItem> _apiRelated = [];

  List<EpisodeItem> get _episodes =>
      _apiEpisodes.isNotEmpty ? _apiEpisodes : (widget.moreEpisodes ?? const []);

  List<EpisodeItem> get _moreLike =>
      _apiRelated.isNotEmpty ? _apiRelated : (widget.moreLikeThis ?? const []);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _current = EpisodeItem(
      videoId: widget.videoId,
      title: (widget.title ?? "Video").trim(),
      thumbUrl: (widget.thumbUrl ?? "").trim(),
      youtubeId: (widget.youtubeId ?? "").trim().isEmpty ? null : widget.youtubeId,
      mp4Url: (widget.mp4Url ?? "").trim().isEmpty ? null : widget.mp4Url,
      description: (widget.description ?? "").trim(),
      tags: widget.tags ?? const ["Kids", "Education", "Islamic Studies"],
    );

    _likes = _current.likeCount;
    _dislikes = _current.dislikeCount;
    _subscribeCount = _current.subscribeCount;
    _subscribeEnabled = _current.subscribeEnabled;
    _subscribeLabel = _current.subscribeLabel;
    _subscribeUrl = _current.subscribeUrl.trim().isEmpty ? null : _current.subscribeUrl.trim();
    _liked = _current.myReaction == "like";
    _disliked = _current.myReaction == "dislike";
    _isSubscribed = _current.isSubscribed;

    _lockPortraitUi();
    _load();
  }

  Future<String> _getUserId() async {
    // yahan apna real logged-in user id lagao
    // example temporary fallback:
    return "1";
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);

    _debounceStats?.cancel();
    _brightnessOverlayTimer?.cancel();

    try {
      _yt?.pause();
    } catch (_) {}
    try {
      _vp?.pause();
    } catch (_) {}

    _yt?.dispose();
    _vp?.dispose();
    _yt = null;
    _vp = null;

    WakelockPlus.disable();

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    super.dispose();
  }

  @override
  void deactivate() {
    try {
      _yt?.pause();
    } catch (_) {}
    try {
      _vp?.pause();
    } catch (_) {}
    super.deactivate();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      try {
        _yt?.pause();
      } catch (_) {}
      try {
        _vp?.pause();
      } catch (_) {}
    }
  }

  void _lockPortraitUi() {
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  }

  Future<double> _safeGetBrightness() async {
    try {
      return await ScreenBrightness().current;
    } catch (_) {
      return 0.5;
    }
  }

  Future<void> _setBrightness(double v) async {
    _brightness = v.clamp(0.0, 1.0);
    try {
      await ScreenBrightness().setScreenBrightness(_brightness);
    } catch (_) {}

    if (!mounted) return;
    setState(() => _showBrightnessOverlay = true);

    _brightnessOverlayTimer?.cancel();
    _brightnessOverlayTimer = Timer(const Duration(milliseconds: 850), () {
      if (!mounted) return;
      setState(() => _showBrightnessOverlay = false);
    });
  }

  int _calcMatchPercent({required int views, required int likes, required int comments}) {
    if (views <= 0) return 0;

    final likeRate = likes / views;
    final commentRate = comments / views;

    double score = (likeRate * 9000) + (commentRate * 12000);
    int pct = score.round();

    if (pct < 0) pct = 0;
    if (pct > 99) pct = 99;

    if (views < 200) pct = min(pct, 75);
    if (views < 50) pct = min(pct, 65);

    return pct;
  }

  Future<void> _fetchVideoDetail(int gen) async {
    final vid = _current.videoId ?? widget.videoId;
    if (vid == null || vid <= 0) return;

    final userId = await _getUserId();
    final uri = Uri.parse("https://jinntv.com/api_forApp/video_detail.php?vid=$vid&user_id=$userId");
    final res = await http.get(uri).timeout(const Duration(seconds: 12));
    if (_disposed || gen != _loadGen) return;

    if (res.statusCode != 200) {
      throw Exception("Video detail API failed (${res.statusCode})");
    }

    final decoded = jsonDecode(res.body);
    if (decoded is! Map) throw Exception("Invalid API response");

    final ok = decoded["ok"] == true;
    if (!ok) throw Exception(decoded["message"]?.toString() ?? "API error");

    final data = decoded["data"];
    if (data is! Map) throw Exception("API data missing");

    final video = data["video"];
    if (video is! Map) throw Exception("Video not found");

    final related = (data["related_videos"] as List?) ?? [];
    final episodes = (data["more_episodes"] as List?) ?? [];

    final current = EpisodeItem.fromApi(Map<String, dynamic>.from(video));

    final mergedCurrent = EpisodeItem(
      videoId: current.videoId ?? vid,
      title: current.title,
      thumbUrl: current.thumbUrl,
      youtubeId: current.youtubeId,
      mp4Url: current.mp4Url,
      description: current.description,
      tags: current.tags.isNotEmpty ? current.tags : (_current.tags),
      likeCount: current.likeCount,
      dislikeCount: current.dislikeCount,
      subscribeCount: current.subscribeCount,
      subscribeEnabled: current.subscribeEnabled,
      subscribeLabel: current.subscribeLabel,
      subscribeUrl: current.subscribeUrl,
      myReaction: current.myReaction,
      isSubscribed: current.isSubscribed,
    );

    final relList = related
        .whereType<Map>()
        .map((e) => EpisodeItem.fromApi(Map<String, dynamic>.from(e)))
        .where((e) => e.isPlayable)
        .toList();

    final epList = episodes
        .whereType<Map>()
        .map((e) => EpisodeItem.fromApi(Map<String, dynamic>.from(e)))
        .where((e) => e.isPlayable)
        .toList();

    if (!mounted || gen != _loadGen) return;

    setState(() {
      _current = mergedCurrent;
      _apiRelated = relList;
      _apiEpisodes = epList;

      _likes = mergedCurrent.likeCount;
      _dislikes = mergedCurrent.dislikeCount;
      _subscribeCount = mergedCurrent.subscribeCount;
      _subscribeEnabled = mergedCurrent.subscribeEnabled;
      _subscribeLabel = mergedCurrent.subscribeLabel;
      _subscribeUrl = mergedCurrent.subscribeUrl.trim().isEmpty ? null : mergedCurrent.subscribeUrl.trim();

      _liked = mergedCurrent.myReaction == "like";
      _disliked = mergedCurrent.myReaction == "dislike";
      _isSubscribed = mergedCurrent.isSubscribed;
    });
  }

  Future<void> _load() async {
    final gen = ++_loadGen;

    if (!_disposed) {
      setState(() {
        loading = true;
        err = null;
      });
    }

    try {
      _brightness = await _safeGetBrightness();
      if (_disposed || gen != _loadGen) return;

      await _fetchVideoDetail(gen);
      if (_disposed || gen != _loadGen) return;

      await _preparePlayer(gen);
      if (_disposed || gen != _loadGen) return;

      _scheduleYoutubeStatsFetch(gen);

      if (!mounted || gen != _loadGen) return;
      setState(() => loading = false);
    } catch (e) {
      if (!mounted || gen != _loadGen) return;
      setState(() {
        loading = false;
        err = e.toString();
      });
    }
  }

  Future<void> _preparePlayer(int gen) async {
    if (_disposed || gen != _loadGen) return;

    try {
      _yt?.pause();
    } catch (_) {}
    try {
      _vp?.pause();
    } catch (_) {}
    _yt?.dispose();
    _vp?.dispose();
    _yt = null;
    _vp = null;
    _mode = PlayerMode.none;

    final youtubeId = (_current.youtubeId ?? "").trim();
    final mp4Url = (_current.mp4Url ?? "").trim();

    if (youtubeId.isNotEmpty) {
      _yt = YoutubePlayerController(
        initialVideoId: youtubeId,
        flags: const YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          enableCaption: true,
          forceHD: true,
        ),
      );
      _mode = PlayerMode.youtube;
      await WakelockPlus.enable();
      return;
    }

    if (mp4Url.isNotEmpty) {
      final c = VideoPlayerController.networkUrl(Uri.parse(mp4Url));
      _vp = c;

      await c.initialize();
      if (_disposed || gen != _loadGen) return;

      await c.setLooping(true);
      await WakelockPlus.enable();
      await c.play();
      _mode = PlayerMode.mp4;
      return;
    }

    throw Exception("No playable source (youtubeId/mp4Url empty)");
  }

  void _scheduleYoutubeStatsFetch(int gen) {
    final id = (_current.youtubeId ?? "").trim();
    if (id.isEmpty) return;

    _debounceStats?.cancel();
    _debounceStats = Timer(const Duration(milliseconds: 350), () {
      _fetchYoutubeStats(gen);
    });
  }

  Future<void> _fetchYoutubeStats(int gen) async {
    final id = (_current.youtubeId ?? "").trim();
    if (id.isEmpty) return;
    if (_disposed || gen != _loadGen) return;

    if (kYouTubeApiKey.trim().isEmpty || kYouTubeApiKey.contains("PASTE_YOUR")) return;

    try {
      final uri = Uri.https("www.googleapis.com", "/youtube/v3/videos", {
        "part": "statistics,snippet",
        "id": id,
        "key": kYouTubeApiKey,
      });

      final res = await http.get(uri).timeout(const Duration(seconds: 8));
      if (_disposed || gen != _loadGen) return;
      if (res.statusCode != 200) return;

      final decoded = jsonDecode(res.body);
      final items = decoded["items"];
      if (items is! List || items.isEmpty) return;

      final item = items.first as Map<String, dynamic>;
      final stats = (item["statistics"] ?? {}) as Map<String, dynamic>;
      final snip = (item["snippet"] ?? {}) as Map<String, dynamic>;

      int toInt(dynamic v) => int.tryParse("${v ?? 0}") ?? 0;
      DateTime? toDate(dynamic v) {
        final s = "${v ?? ""}".trim();
        if (s.isEmpty) return null;
        return DateTime.tryParse(s);
      }

      final views = toInt(stats["viewCount"]);
      final ytLikes = toInt(stats["likeCount"]);
      final comments = toInt(stats["commentCount"]);
      final chId = "${snip["channelId"] ?? ""}".trim();

      final publishedAt = toDate(snip["publishedAt"]);
      final matchPct = _calcMatchPercent(views: views, likes: ytLikes, comments: comments);

      if (!mounted || gen != _loadGen) return;
      setState(() {
        _views = views;
        _comments = comments;
        _channelId = chId.isEmpty ? null : chId;
        _publishedAt = publishedAt;
        _matchPercent = matchPct;
      });
    } catch (_) {}
  }

  Future<void> _handleBack() async {
    if (_popping) return;
    _popping = true;

    _loadGen++;
    _debounceStats?.cancel();
    _brightnessOverlayTimer?.cancel();

    try {
      _yt?.pause();
    } catch (_) {}
    try {
      _vp?.pause();
    } catch (_) {}

    _yt?.dispose();
    _vp?.dispose();
    _yt = null;
    _vp = null;

    WakelockPlus.disable();

    if (mounted) Navigator.of(context).pop();
  }

  void _share() {
    final id = (_current.youtubeId ?? "").trim();
    if (id.isNotEmpty) {
      Share.share("https://www.youtube.com/watch?v=$id");
      return;
    }
    final mp4 = (_current.mp4Url ?? "").trim();
    if (mp4.isNotEmpty) Share.share(mp4);
  }

  Future<void> _openYoutubeVideo() async {
    final id = (_current.youtubeId ?? "").trim();
    if (id.isEmpty) return;
    final uri = Uri.parse("https://www.youtube.com/watch?v=$id");
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openMp4FullScreen() async {
    final vp = _vp;
    if (vp == null || !vp.value.isInitialized) return;

    final beforeBrightness = _brightness;

    await Navigator.of(context).push(
      PageRouteBuilder(
        opaque: true,
        pageBuilder: (_, __, ___) => Mp4FullScreenPage(
          controller: vp,
          accent: _accent,
          initialBrightness: beforeBrightness,
          onBrightness: (v) async {
            await _setBrightness(v);
          },
        ),
      ),
    );
  }

  Future<void> _saveAction(String action) async {
    final vid = _current.videoId ?? widget.videoId;
    if (vid == null || vid <= 0) return;

    final userId = await _getUserId();

    try {
      final res = await http.post(
        Uri.parse("https://jinntv.com/api_forApp/video_action.php"),
        body: {
          "video_id": "$vid",
          "user_id": userId,
          "action": action,
        },
      ).timeout(const Duration(seconds: 10));

      if (!mounted || res.statusCode != 200) return;

      final decoded = jsonDecode(res.body);
      if (decoded is! Map || decoded["ok"] != true) return;

      final data = decoded["data"] ?? {};

      if (!mounted) return;
      setState(() {
        _likes = int.tryParse('${data["like_count"] ?? 0}') ?? 0;
        _dislikes = int.tryParse('${data["dislike_count"] ?? 0}') ?? 0;
        _subscribeCount = int.tryParse('${data["subscribe_count"] ?? 0}') ?? 0;

        final reaction = '${data["my_reaction"] ?? "none"}';
        _liked = reaction == "like";
        _disliked = reaction == "dislike";

        _isSubscribed = ('${data["is_subscribed"] ?? 0}' == '1');
      });
    } catch (_) {}
  }

  Future<void> _openItem(EpisodeItem item) async {
    final vid = item.videoId;
    if (vid != null && vid > 0) {
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => VideoPlayerScreen(videoId: vid),
        ),
      );
      return;
    }
    _selectEpisodeInPlace(item);
  }

  void _selectEpisodeInPlace(EpisodeItem ep) async {
    setState(() {
      _current = ep;
      loading = true;
      err = null;

      _views = 0;
      _likes = ep.likeCount;
      _dislikes = ep.dislikeCount;
      _subscribeCount = ep.subscribeCount;
      _comments = 0;
      _channelId = null;

      _subscribeEnabled = ep.subscribeEnabled;
      _subscribeLabel = ep.subscribeLabel;
      _subscribeUrl = ep.subscribeUrl.trim().isEmpty ? null : ep.subscribeUrl.trim();

      _publishedAt = null;
      _matchPercent = 0;

      _liked = ep.myReaction == "like";
      _disliked = ep.myReaction == "dislike";
      _isSubscribed = ep.isSubscribed;
      _addedToList = false;
    });

    await _load();
  }

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        await _handleBack();
        return false;
      },
      child: Scaffold(
        backgroundColor: const Color(0xFF0B0F14),
        appBar: AppBar(
          backgroundColor: const Color(0xFF0B0F14),
          elevation: 0,
          leadingWidth: 48,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: _handleBack,
          ),
          titleSpacing: 0,
          title: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: Image.asset('assets/images/jinn-tv-logo.png', height: 40),
              ),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.search, color: Colors.white),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SearchScreen()),
              ),
            ),
            const SizedBox(width: 6),
          ],
        ),
        body: Stack(
          children: [
            if (loading) const Center(child: CircularProgressIndicator()),
            if (!loading && err != null) _error(err!),
            if (!loading && err == null) _body(),
            _brightnessOverlay(),
          ],
        ),
      ),
    );
  }

  Widget _error(String e) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Text(
          e,
          style: const TextStyle(color: Colors.redAccent),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }

  Widget _body() {
    return ListView(
      physics: const ClampingScrollPhysics(),
      children: [
        _hero(),
        _infoSection(),
        const SizedBox(height: 10),
        _actionRow(),
        const SizedBox(height: 14),
        _descriptionAndTags(),
        const SizedBox(height: 18),
        _moreEpisodes(),
        const SizedBox(height: 18),
        _relatedVideos(),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _hero() {
    final radius = BorderRadius.circular(18);
    final thumb = _current.thumbUrl.trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            VideoHeroPlayer(
              mode: _mode,
              yt: _yt,
              vp: _vp,
              thumbUrl: thumb,
              accent: _accent,
              onMp4Fullscreen: _openMp4FullScreen,
            ),
            Positioned.fill(
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.35),
                        Colors.transparent,
                        Colors.black.withOpacity(0.35),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (_mode == PlayerMode.mp4)
              Positioned(
                right: 10,
                bottom: 10,
                child: InkWell(
                  onTap: _openMp4FullScreen,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(.55),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.white10),
                    ),
                    child: const Icon(Icons.fullscreen, color: Colors.white, size: 18),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _infoSection() {
    final year = _publishedAt?.year;
    final showMatch = _matchPercent > 0;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _current.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              if (showMatch)
                Text(
                  "${_matchPercent}% Match",
                  style: const TextStyle(
                    color: Color(0xFF38D26A),
                    fontWeight: FontWeight.w800,
                  ),
                ),
              Text("${_fmt(_views)} views", style: const TextStyle(color: Colors.white70)),
              if (year != null) Text("$year", style: const TextStyle(color: Colors.white54)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white24),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  "HD",
                  style: TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionRow() {
    final isYt = (_current.youtubeId ?? "").trim().isNotEmpty;

    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 14, 0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            _pill(
              icon: Icons.thumb_up_alt_outlined,
              label: _fmt(_likes),
              selected: _liked,
              onTap: () async {
                await _saveAction("like");
              },
            ),
            const SizedBox(width: 5),
            _pill(
              icon: Icons.thumb_down_alt_outlined,
              label: _fmt(_dislikes),
              selected: _disliked,
              onTap: () async {
                await _saveAction("dislike");
              },
            ),
            const SizedBox(width: 5),
            _pill(
              icon: _addedToList ? Icons.check : Icons.add,
              label: "My List",
              selected: _addedToList,
              onTap: () => setState(() => _addedToList = !_addedToList),
            ),
            const SizedBox(width: 5),
            _iconPill(icon: Icons.share, onTap: _share),
            const SizedBox(width: 5),
            _iconPill(
              icon: Icons.brightness_6_outlined,
              onTap: () async {
                final next = min(1.0, _brightness + 0.15);
                await _setBrightness(next);
              },
            ),
            if (_subscribeEnabled) ...[
              const SizedBox(width: 5),
              _pill(
                icon: Icons.subscriptions_outlined,
                label: _isSubscribed ? "Subscribed" : _subscribeLabel,
                selected: _isSubscribed,
                onTap: () async {
                  await _saveAction(_isSubscribed ? "unsubscribe" : "subscribe");
                },
              ),
            ],
            const SizedBox(width: 5),
            _pill(
              icon: Icons.comment_outlined,
              label: _fmt(_comments),
              onTap: isYt ? _openYoutubeVideo : null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill({
    required IconData icon,
    required String label,
    bool selected = false,
    required VoidCallback? onTap,
  }) {
    final bg = selected ? Colors.white : Colors.white10;
    final fg = selected ? Colors.black : Colors.white;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: fg, size: 15),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(color: fg, fontWeight: FontWeight.w400),
            ),
          ],
        ),
      ),
    );
  }

  Widget _iconPill({
    required IconData icon,
    bool selected = false,
    required VoidCallback? onTap,
  }) {
    final bg = selected ? Colors.white : Colors.white10;
    final fg = selected ? Colors.black : Colors.white;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: Colors.white10),
        ),
        child: Icon(icon, color: fg, size: 18),
      ),
    );
  }

  Widget _descriptionAndTags() {
    final desc = (_current.description ?? widget.description ?? "").trim();
    final tags = _current.tags.isNotEmpty
        ? _current.tags
        : (widget.tags ?? const ["Kids", "Education", "Islamic Studies"]);

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (desc.isNotEmpty)
            Text(
              desc,
              style: const TextStyle(color: Colors.white70, height: 1.5),
            ),
          if (desc.isNotEmpty) const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: tags.take(12).map((t) => _tag(t)).toList(),
          ),
        ],
      ),
    );
  }

  Widget _tag(String t) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white10),
      ),
      child: Text(
        t,
        style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w700),
      ),
    );
  }

  Widget _moreEpisodes() {
    final list = _episodes.where((e) => e.isPlayable).toList();
    if (list.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  "More Episodes",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: min(6, list.length),
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _ytEpisodeTile(list[i]),
          ),
        ],
      ),
    );
  }

  Widget _ytEpisodeTile(EpisodeItem ep) {
    return InkWell(
      onTap: () => _openItem(ep),
      borderRadius: BorderRadius.circular(12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 150,
              height: 84,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(color: Colors.white10),
                  if (ep.thumbUrl.trim().isNotEmpty)
                    Image.network(ep.thumbUrl, fit: BoxFit.cover)
                  else
                    const Icon(Icons.image, color: Colors.white24),
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.bottomCenter,
                        end: Alignment.topCenter,
                        colors: [
                          Colors.black.withOpacity(0.35),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  Positioned(
                    right: 6,
                    bottom: 6,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.75),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        _episodeDurationText(ep),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ep.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _episodeMetaText(ep),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.65),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      height: 1.2,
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

  String _episodeMetaText(EpisodeItem ep) {
    final desc = (ep.description ?? "").trim();
    if (desc.isEmpty) return "JinnTV • Episode";
    return desc;
  }

  String _episodeDurationText(EpisodeItem ep) {
    return "12:34";
  }

  void _openAllEpisodes(List<EpisodeItem> list) {}

  Widget _episodeTile(EpisodeItem ep) {
    return InkWell(
      onTap: () => _openItem(ep),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: Colors.white10,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white10),
        ),
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                width: 120,
                height: 70,
                color: Colors.white10,
                child: ep.thumbUrl.trim().isEmpty
                    ? const Icon(Icons.image, color: Colors.white24)
                    : Image.network(ep.thumbUrl, fit: BoxFit.cover),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ep.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    (ep.description ?? "").isEmpty ? " " : ep.description!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Text(" ", style: TextStyle(color: Colors.white54)),
          ],
        ),
      ),
    );
  }

  Widget _relatedVideos() {
    final list = _moreLike.where((e) => e.isPlayable).toList();
    if (list.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                "Up next",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
            ],
          ),
          const SizedBox(height: 10),
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: min(10, list.length),
            separatorBuilder: (_, __) => const SizedBox(height: 10),
            itemBuilder: (_, i) => _ytRelatedTile(list[i]),
          ),
        ],
      ),
    );
  }

  Widget _ytRelatedTile(EpisodeItem v) {
    return InkWell(
      onTap: () => _openItem(v),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                width: 140,
                height: 80,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(color: Colors.white10),
                    if (v.thumbUrl.trim().isNotEmpty)
                      Image.network(v.thumbUrl, fit: BoxFit.cover),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withOpacity(0.55),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                    Positioned(
                      right: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.75),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _fakeDurationText(v),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    v.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _metaText(v),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.65),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _metaText(EpisodeItem v) {
    return "JinnTV • Recommended";
  }

  String _fakeDurationText(EpisodeItem v) {
    return "10:12";
  }

  Widget _poster(EpisodeItem v) {
    return InkWell(
      onTap: () => _openItem(v),
      borderRadius: BorderRadius.circular(14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Container(color: Colors.white10),
            if (v.thumbUrl.trim().isNotEmpty) Image.network(v.thumbUrl, fit: BoxFit.cover),
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.55),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
            Positioned(
              left: 8,
              right: 8,
              bottom: 8,
              child: Text(
                v.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 12,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _brightnessOverlay() {
    if (!_showBrightnessOverlay) return const SizedBox.shrink();

    return Positioned(
      left: 0,
      right: 0,
      top: 90,
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(.65),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: Colors.white10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.brightness_6, color: Colors.white),
              const SizedBox(width: 10),
              SizedBox(
                width: 140,
                child: LinearProgressIndicator(
                  value: _brightness,
                  backgroundColor: Colors.white10,
                  valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                "${(_brightness * 100).round()}%",
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _fmt(int n) {
    if (n >= 1000000) return "${(n / 1000000).toStringAsFixed(1)}M";
    if (n >= 1000) return "${(n / 1000).toStringAsFixed(1)}K";
    return "$n";
  }
}