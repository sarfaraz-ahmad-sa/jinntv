// lib/Screens/video_player_screen.dart
// ignore_for_file: use_build_context_synchronously

import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'package:wakelock_plus/wakelock_plus.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

import 'SearchScreen.dart';
import '../db/db_helper.dart';
import 'login.dart';

import 'video_hero_player.dart';

const String kYouTubeApiKey = "AIzaSyDbjc5NU_fXtSRevHe-1QIKBxyh765H8mc";

class SubtitleTrack {
  final String code;
  final String label;
  final String url;
  final bool isDefault;

  const SubtitleTrack({
    required this.code,
    required this.label,
    required this.url,
    this.isDefault = false,
  });

  factory SubtitleTrack.fromApi(Map<String, dynamic> j) {
    String s(dynamic v) => (v ?? '').toString().trim();
    bool b(dynamic v) {
      final x = s(v).toLowerCase();
      return x == '1' || x == 'true' || x == 'yes';
    }

    final code = s(j['code']);
    final label = s(j['label']).isEmpty ? code.toUpperCase() : s(j['label']);

    return SubtitleTrack(
      code: code,
      label: label,
      url: s(j['url']),
      isDefault: b(j['is_default']),
    );
  }

  bool get isValid => code.isNotEmpty && url.isNotEmpty;
}

class AudioTrack {
  final String code;
  final String label;
  final String url;
  final bool isDefault;

  const AudioTrack({
    required this.code,
    required this.label,
    required this.url,
    this.isDefault = false,
  });

  factory AudioTrack.fromApi(Map<String, dynamic> j) {
    String s(dynamic v) => (v ?? '').toString().trim();
    bool b(dynamic v) {
      final x = s(v).toLowerCase();
      return x == '1' || x == 'true' || x == 'yes';
    }

    final code = s(j['code']);
    final label = s(j['label']).isEmpty ? code.toUpperCase() : s(j['label']);

    return AudioTrack(
      code: code,
      label: label,
      url: s(j['url']),
      isDefault: b(j['is_default']),
    );
  }

  bool get isValid => code.isNotEmpty && url.isNotEmpty;
}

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

  final String defaultLanguage;
  final List<SubtitleTrack> subtitleTracks;
  final List<AudioTrack> audioTracks;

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
    this.defaultLanguage = "en",
    this.subtitleTracks = const [],
    this.audioTracks = const [],
  });

  static String _s(dynamic v) => (v ?? "").toString().trim();
  static int? _i(dynamic v) => int.tryParse((v ?? "").toString().trim());
  static int _int(dynamic v) => int.tryParse((v ?? "").toString().trim()) ?? 0;

  static bool _bool(dynamic v) {
    final s = (v ?? "").toString().trim().toLowerCase();
    return s == "1" || s == "true" || s == "yes";
  }

  factory EpisodeItem.fromApi(Map<String, dynamic> j) {
    final yt = _s(j["youtube_id"]).isEmpty
        ? _s(j["video_youtube_id"])
        : _s(j["youtube_id"]);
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

    final subtitleRaw = (j["subtitle_tracks"] as List?) ?? const [];
    final audioRaw = (j["audio_tracks"] as List?) ?? const [];

    final subtitles = subtitleRaw
        .whereType<Map>()
        .map((e) => SubtitleTrack.fromApi(Map<String, dynamic>.from(e)))
        .where((e) => e.isValid)
        .toList();

    final audios = audioRaw
        .whereType<Map>()
        .map((e) => AudioTrack.fromApi(Map<String, dynamic>.from(e)))
        .where((e) => e.isValid)
        .toList();

    return EpisodeItem(
      videoId: _i(j["id"]),
      title: _s(j["video_title"]).isEmpty
          ? _s(j["title"])
          : _s(j["video_title"]),
      thumbUrl: _s(j["thumbnail_image"]).isEmpty
          ? _s(j["video_thumbnail_image"])
          : _s(j["thumbnail_image"]),
      youtubeId: yt.isEmpty ? null : yt,
      mp4Url: mp4.isEmpty ? null : mp4,
      description: _s(j["video_description"]).isEmpty
          ? _s(j["description"])
          : _s(j["video_description"]),
      tags: parsedTags,
      likeCount: _int(j["like_count"]),
      dislikeCount: _int(j["dislike_count"]),
      subscribeCount: _int(j["subscribe_count"]),
      subscribeEnabled: _bool(j["subscribe_enabled"]),
      subscribeLabel: _s(j["subscribe_label"]).isEmpty
          ? "Subscribe"
          : _s(j["subscribe_label"]),
      subscribeUrl: _s(j["subscribe_url"]),
      myReaction: _s(j["my_reaction"]).isEmpty
          ? "none"
          : _s(j["my_reaction"]).toLowerCase(),
      isSubscribed: _bool(j["is_subscribed"]),
      defaultLanguage:
          _s(j["default_language"]).isEmpty ? "en" : _s(j["default_language"]),
      subtitleTracks: subtitles,
      audioTracks: audios,
    );
  }

  bool get isPlayable {
    final yt = (youtubeId ?? "").trim();
    final mp4 = (mp4Url ?? "").trim();
    return yt.isNotEmpty || mp4.isNotEmpty;
  }

  bool get hasLanguageOptions =>
      subtitleTracks.isNotEmpty || audioTracks.isNotEmpty;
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

class _VideoPlayerScreenState extends State<VideoPlayerScreen>
    with WidgetsBindingObserver, TickerProviderStateMixin {
  PlayerMode _mode = PlayerMode.none;
  YoutubePlayerController? _yt;
  VideoPlayerController? _vp;

  bool loading = true;
  String? err;

  int _loadGen = 0;
  bool _popping = false;
  bool _disposed = false;
  bool _navigatingAway = false;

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

  bool _likeBurst = false;
  bool _dislikeBurst = false;
  bool _savingReaction = false;
  bool _savingSubscribe = false;

  late final AnimationController _likeAnimController;
  late final AnimationController _dislikeAnimController;
  late final AnimationController _subscribeAnimController;

  final Color _accent = const Color(0xFFE53935);

  late EpisodeItem _current;

  List<EpisodeItem> _apiEpisodes = [];
  List<EpisodeItem> _apiRelated = [];

  String _selectedSubtitleCode = "en";
  String _selectedAudioCode = "en";
  bool _captionsEnabled = true;

  List<EpisodeItem> get _episodes =>
      _apiEpisodes.isNotEmpty ? _apiEpisodes : (widget.moreEpisodes ?? const []);

  List<EpisodeItem> get _moreLike =>
      _apiRelated.isNotEmpty ? _apiRelated : (widget.moreLikeThis ?? const []);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _likeAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      lowerBound: 0.0,
      upperBound: 1.0,
    );

    _dislikeAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 240),
      lowerBound: 0.0,
      upperBound: 1.0,
    );

    _subscribeAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
      lowerBound: 0.0,
      upperBound: 1.0,
    );

    _current = EpisodeItem(
      videoId: widget.videoId,
      title: (widget.title ?? "Video").trim(),
      thumbUrl: (widget.thumbUrl ?? "").trim(),
      youtubeId: (widget.youtubeId ?? "").trim().isEmpty ? null : widget.youtubeId,
      mp4Url: (widget.mp4Url ?? "").trim().isEmpty ? null : widget.mp4Url,
      description: (widget.description ?? "").trim(),
      tags: widget.tags ?? const ["Kids", "Education", "Islamic Studies"],
      defaultLanguage: "en",
      subtitleTracks: const [],
      audioTracks: const [],
    );

    _likes = _current.likeCount;
    _dislikes = _current.dislikeCount;
    _subscribeCount = _current.subscribeCount;
    _subscribeEnabled = _current.subscribeEnabled;
    _subscribeLabel = _current.subscribeLabel;
    _subscribeUrl = _current.subscribeUrl.trim().isEmpty
        ? null
        : _current.subscribeUrl.trim();
    _liked = _current.myReaction == "like";
    _disliked = _current.myReaction == "dislike";
    _isSubscribed = _current.isSubscribed;

    _selectedSubtitleCode = _current.defaultLanguage;
    _selectedAudioCode = _current.defaultLanguage;

    _lockPortraitUi();
    _load();
  }

  Future<String?> _getUserId() async {
    final userId = await DBHelper.getActiveUserId();
    if (userId == null || userId.trim().isEmpty) {
      return null;
    }
    return userId.trim();
  }

  void _goToLogin() {
    if (!mounted) return;
    _navigatingAway = true;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const LoginScreen()),
      (route) => false,
    );
  }

  @override
  void dispose() {
    _disposed = true;
    WidgetsBinding.instance.removeObserver(this);

    _debounceStats?.cancel();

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

    _likeAnimController.dispose();
    _dislikeAnimController.dispose();
    _subscribeAnimController.dispose();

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
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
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

  void _playLikeAnimation() {
    if (!mounted) return;
    setState(() => _likeBurst = true);
    _likeAnimController
      ..reset()
      ..forward();
    Future.delayed(const Duration(milliseconds: 260), () {
      if (!mounted) return;
      setState(() => _likeBurst = false);
    });
  }

  void _playDislikeAnimation() {
    if (!mounted) return;
    setState(() => _dislikeBurst = true);
    _dislikeAnimController
      ..reset()
      ..forward();
    Future.delayed(const Duration(milliseconds: 260), () {
      if (!mounted) return;
      setState(() => _dislikeBurst = false);
    });
  }

  void _playSubscribeAnimation() {
    _subscribeAnimController
      ..reset()
      ..forward();
  }

  int _calcMatchPercent({
    required int views,
    required int likes,
    required int comments,
  }) {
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
    if (_disposed || gen != _loadGen) return;

    if (userId == null) {
      _goToLogin();
      return;
    }

    final uri = Uri.parse(
      "https://jinntv.com/api_forApp/video_detail.php?vid=$vid&user_id=$userId",
    );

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
      defaultLanguage: current.defaultLanguage,
      subtitleTracks: current.subtitleTracks,
      audioTracks: current.audioTracks,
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

    final SubtitleTrack? defaultSubtitle = mergedCurrent.subtitleTracks
        .cast<SubtitleTrack?>()
        .firstWhere(
          (e) => e?.isDefault == true,
          orElse: () => mergedCurrent.subtitleTracks.isNotEmpty
              ? mergedCurrent.subtitleTracks.first
              : null,
        );

    final AudioTrack? defaultAudio = mergedCurrent.audioTracks
        .cast<AudioTrack?>()
        .firstWhere(
          (e) => e?.isDefault == true,
          orElse: () => mergedCurrent.audioTracks.isNotEmpty
              ? mergedCurrent.audioTracks.first
              : null,
        );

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
      _subscribeUrl = mergedCurrent.subscribeUrl.trim().isEmpty
          ? null
          : mergedCurrent.subscribeUrl.trim();

      _liked = mergedCurrent.myReaction == "like";
      _disliked = mergedCurrent.myReaction == "dislike";
      _isSubscribed = mergedCurrent.isSubscribed;

      _selectedSubtitleCode =
          defaultSubtitle?.code ?? mergedCurrent.defaultLanguage;
      _selectedAudioCode =
          defaultAudio?.code ?? mergedCurrent.defaultLanguage;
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
      await _fetchVideoDetail(gen);
      if (_disposed || gen != _loadGen || _navigatingAway) return;

      await _preparePlayer(gen);
      if (_disposed || gen != _loadGen || _navigatingAway) return;

      if (_mode == PlayerMode.youtube) {
        _scheduleYoutubeStatsFetch(gen);
      }

      if (!mounted || gen != _loadGen || _navigatingAway) return;
      setState(() => loading = false);
    } catch (e) {
      if (!mounted || gen != _loadGen || _navigatingAway) return;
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
        flags: YoutubePlayerFlags(
          autoPlay: true,
          mute: false,
          enableCaption: _captionsEnabled,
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

    if (kYouTubeApiKey.trim().isEmpty ||
        kYouTubeApiKey.contains("PASTE_YOUR")) {
      return;
    }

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
      final comments = toInt(stats["commentCount"]);
      final chId = "${snip["channelId"] ?? ""}".trim();
      final publishedAt = toDate(snip["publishedAt"]);
      final matchPct = _calcMatchPercent(
        views: views,
        likes: _likes,
        comments: comments,
      );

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
    _navigatingAway = true;

    _loadGen++;
    _debounceStats?.cancel();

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

  Future<void> _openYoutubeFullScreen() async {
    final yt = _yt;
    final youtubeId = (_current.youtubeId ?? "").trim();

    if (yt == null || youtubeId.isEmpty) return;

    try {
      yt.pause();
    } catch (_) {}

    await Navigator.of(context).push(
      PageRouteBuilder(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, __, ___) => YoutubeFullScreenPage(
          youtubeId: youtubeId,
          accent: _accent,
        ),
      ),
    );
  }

  Future<void> _openMp4FullScreen() async {
    final vp = _vp;
    if (vp == null || !vp.value.isInitialized) return;

    final wasPlaying = vp.value.isPlaying;

    if (wasPlaying) {
      try {
        await vp.pause();
      } catch (_) {}
    }

    await Navigator.of(context).push(
      PageRouteBuilder(
        opaque: true,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (_, __, ___) => Mp4FullScreenPage(
          controller: vp,
          accent: _accent,
        ),
      ),
    );

    if (!_disposed && mounted) {
      try {
        await vp.play();
      } catch (_) {}
    }
  }

  void _openLanguageSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF121821),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (_) {
        return SafeArea(
          child: StatefulBuilder(
            builder: (context, setModalState) {
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 18, 16, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      "Audio & Subtitles",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 18),

                    if (_current.subtitleTracks.isNotEmpty) ...[
                      SwitchListTile(
                        value: _captionsEnabled,
                        activeColor: _accent,
                        onChanged: (v) async {
                          setState(() => _captionsEnabled = v);
                          setModalState(() {});
                          if (_mode == PlayerMode.youtube) {
                            Navigator.pop(context);
                            await _load();
                          }
                        },
                        title: const Text(
                          "Show Subtitles",
                          style: TextStyle(color: Colors.white),
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        "Subtitles",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: _current.subtitleTracks.map((track) {
                          final selected = _selectedSubtitleCode == track.code;
                          return InkWell(
                            onTap: () {
                              setState(() => _selectedSubtitleCode = track.code);
                              setModalState(() {});
                            },
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: selected ? _accent : Colors.white10,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: selected ? _accent : Colors.white24,
                                ),
                              ),
                              child: Text(
                                track.label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                      const SizedBox(height: 18),
                    ],

                    if (_current.audioTracks.isNotEmpty) ...[
                      const Text(
                        "Audio",
                        style: TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: _current.audioTracks.map((track) {
                          final selected = _selectedAudioCode == track.code;
                          return InkWell(
                            onTap: () async {
                              setState(() => _selectedAudioCode = track.code);
                              setModalState(() {});
                              await _switchAudioTrack(track);
                            },
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: selected ? _accent : Colors.white10,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: selected ? _accent : Colors.white24,
                                ),
                              ),
                              child: Text(
                                track.label,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ],
                  ],
                ),
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _switchAudioTrack(AudioTrack track) async {
    if (_mode == PlayerMode.youtube) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Audio track switching will work with MP4/HLS sources."),
        ),
      );
      return;
    }

    if (_mode != PlayerMode.mp4) return;

    final currentPos = _vp?.value.position ?? Duration.zero;
    final wasPlaying = _vp?.value.isPlaying ?? false;

    try {
      await _vp?.pause();
    } catch (_) {}

    try {
      await _vp?.dispose();
    } catch (_) {}

    final c = VideoPlayerController.networkUrl(Uri.parse(track.url));
    _vp = c;

    await c.initialize();
    await c.seekTo(currentPos);

    if (wasPlaying) {
      await c.play();
    }

    if (!mounted) return;
    setState(() {});
  }

  Future<void> _saveAction(String action) async {
    final vid = _current.videoId ?? widget.videoId;
    if (vid == null || vid <= 0) return;

    if ((action == "like" || action == "dislike") && _savingReaction) return;
    if ((action == "subscribe" || action == "unsubscribe") &&
        _savingSubscribe) {
      return;
    }

    final userId = await _getUserId();
    if (userId == null) {
      if (!mounted) return;
      _goToLogin();
      return;
    }

    if (action == "like") _playLikeAnimation();
    if (action == "dislike") _playDislikeAnimation();
    if (action == "subscribe" || action == "unsubscribe") {
      _playSubscribeAnimation();
    }

    setState(() {
      if (action == "like" || action == "dislike") {
        _savingReaction = true;
      }
      if (action == "subscribe" || action == "unsubscribe") {
        _savingSubscribe = true;
      }
    });

    try {
      final uri = Uri.parse("https://jinntv.com/api_forApp/video_action.php");

      debugPrint("SAVE ACTION URL: $uri");
      debugPrint("SAVE ACTION DATA: video_id=$vid user_id=$userId action=$action");

      final res = await http
          .post(
            uri,
            headers: {
              "Accept": "application/json",
              "Content-Type": "application/x-www-form-urlencoded",
            },
            body: {
              "video_id": vid.toString(),
              "user_id": userId.toString(),
              "action": action.toString(),
            },
          )
          .timeout(const Duration(seconds: 20));

      if (!mounted) return;

      debugPrint("SAVE ACTION STATUS: ${res.statusCode}");
      debugPrint("SAVE ACTION BODY: ${res.body}");

      if (res.statusCode != 200) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Server error: ${res.statusCode}")),
        );
        return;
      }

      dynamic decoded;
      try {
        decoded = jsonDecode(res.body);
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Invalid server response: ${res.body}")),
        );
        return;
      }

      if (decoded is! Map || decoded["ok"] != true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(decoded is Map
                ? (decoded["message"]?.toString() ?? "Action failed")
                : "Action failed"),
          ),
        );
        return;
      }

      final data = decoded["data"] ?? {};

      setState(() {
        _likes = int.tryParse('${data["like_count"] ?? 0}') ?? 0;
        _dislikes = int.tryParse('${data["dislike_count"] ?? 0}') ?? 0;
        _subscribeCount = int.tryParse('${data["subscribe_count"] ?? 0}') ?? 0;

        final reaction =
            '${data["my_reaction"] ?? "none"}'.trim().toLowerCase();
        _liked = reaction == "like";
        _disliked = reaction == "dislike";
        _isSubscribed = ('${data["is_subscribed"] ?? 0}' == '1');

        _current = EpisodeItem(
          videoId: _current.videoId,
          title: _current.title,
          thumbUrl: _current.thumbUrl,
          youtubeId: _current.youtubeId,
          mp4Url: _current.mp4Url,
          description: _current.description,
          tags: _current.tags,
          duration: _current.duration,
          likeCount: _likes,
          dislikeCount: _dislikes,
          subscribeCount: _subscribeCount,
          subscribeEnabled: _subscribeEnabled,
          subscribeLabel: _subscribeLabel,
          subscribeUrl: _subscribeUrl ?? "",
          myReaction: reaction,
          isSubscribed: _isSubscribed,
          defaultLanguage: _current.defaultLanguage,
          subtitleTracks: _current.subtitleTracks,
          audioTracks: _current.audioTracks,
        );
      });
    } on TimeoutException catch (e) {
      debugPrint("SAVE ACTION TIMEOUT: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Request timeout. Please try again.")),
      );
    } on FormatException catch (e) {
      debugPrint("SAVE ACTION FORMAT ERROR: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Invalid response format: $e")),
      );
    } catch (e) {
      debugPrint("SAVE ACTION ERROR: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Network error: $e")),
      );
    } finally {
      if (!mounted) return;
      setState(() {
        _savingReaction = false;
        _savingSubscribe = false;
      });
    }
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
      _subscribeUrl =
          ep.subscribeUrl.trim().isEmpty ? null : ep.subscribeUrl.trim();

      _publishedAt = null;
      _matchPercent = 0;

      _liked = ep.myReaction == "like";
      _disliked = ep.myReaction == "dislike";
      _isSubscribed = ep.isSubscribed;
      _addedToList = false;

      _selectedSubtitleCode = ep.defaultLanguage;
      _selectedAudioCode = ep.defaultLanguage;
      _captionsEnabled = true;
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
                child: Image.asset(
                  'assets/images/jinn-tv-logo.png',
                  height: 40,
                ),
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
        const SizedBox(height: 8),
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
    final thumb = _current.thumbUrl.trim();

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: VideoHeroPlayer(
          mode: _mode,
          yt: _yt,
          vp: _vp,
          thumbUrl: thumb,
          accent: _accent,
          onMp4Fullscreen: _openMp4FullScreen,
          onYoutubeFullscreen: _openYoutubeFullScreen,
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
              Text(
                "${_fmt(_views)} views",
                style: const TextStyle(color: Colors.white70),
              ),
              if (year != null)
                Text("$year", style: const TextStyle(color: Colors.white54)),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white24),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  "HD",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 0, 5, 0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            _animatedReactionPill(
              icon: Icons.thumb_up_alt_outlined,
              label: _fmt(_likes),
              selected: _liked,
              onTap: () async => _saveAction("like"),
              controller: _likeAnimController,
              burst: _likeBurst,
            ),
            const SizedBox(width: 5),
            _animatedReactionPill(
              icon: Icons.thumb_down_alt_outlined,
              label: _fmt(_dislikes),
              selected: _disliked,
              onTap: () async => _saveAction("dislike"),
              controller: _dislikeAnimController,
              burst: _dislikeBurst,
            ),
            if (_subscribeEnabled) ...[
              const SizedBox(width: 8),
              _youtubeSubscribeButton(),
            ],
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
            _pill(
              icon: Icons.language,
              label: "Language",
              onTap: _current.hasLanguageOptions ? _openLanguageSheet : null,
            ),
            const SizedBox(width: 5),
            _pill(
              icon: Icons.comment_outlined,
              label: _fmt(_comments),
              onTap: null,
            ),
          ],
        ),
      ),
    );
  }

  Widget _animatedReactionPill({
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback? onTap,
    required AnimationController controller,
    required bool burst,
  }) {
    return AnimatedBuilder(
      animation: controller,
      builder: (_, __) {
        final t = controller.value;
        final scale = 1 + (sin(t * pi) * 0.14);

        return Transform.scale(
          scale: scale,
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              _pill(
                icon: icon,
                label: label,
                selected: selected,
                onTap: onTap,
              ),
              if (burst)
                Positioned(
                  top: -10,
                  right: -4,
                  child: IgnorePointer(
                    child: AnimatedOpacity(
                      opacity: burst ? 1 : 0,
                      duration: const Duration(milliseconds: 120),
                      child: Icon(
                        Icons.favorite,
                        color: selected ? Colors.white : Colors.white70,
                        size: 12,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _youtubeSubscribeButton() {
    return AnimatedBuilder(
      animation: _subscribeAnimController,
      builder: (_, __) {
        final t = _subscribeAnimController.value;
        final scale = 1 + (sin(t * pi) * 0.08);

        return Transform.scale(
          scale: scale,
          child: InkWell(
            onTap: _savingSubscribe
                ? null
                : () async {
                    await _saveAction(_isSubscribed ? "unsubscribe" : "subscribe");
                  },
            borderRadius: BorderRadius.circular(999),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: _isSubscribed ? Colors.white10 : _accent,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: _isSubscribed ? Colors.white24 : _accent,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _isSubscribed
                        ? Icons.notifications_active_outlined
                        : Icons.subscriptions_outlined,
                    color: Colors.white,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _isSubscribed ? "Subscribed" : _subscribeLabel,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(.18),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _fmt(_subscribeCount),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _pill({
    required IconData icon,
    required String label,
    bool selected = false,
    required VoidCallback? onTap,
  }) {
    final isDisabled = onTap == null;
    final bg = selected ? Colors.white : Colors.white10;
    final fg = selected ? Colors.black : (isDisabled ? Colors.white54 : Colors.white);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isDisabled ? Colors.white10.withOpacity(.65) : bg,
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
              style: TextStyle(color: fg, fontWeight: FontWeight.w500),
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
        style: const TextStyle(
          color: Colors.white70,
          fontWeight: FontWeight.w700,
        ),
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
          const Row(
            children: [
              Expanded(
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
                    CachedNetworkImage(
                      imageUrl: ep.thumbUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: 420,
                      fadeInDuration: const Duration(milliseconds: 100),
                      placeholder: (_, __) => Container(
                        color: Colors.white10,
                        alignment: Alignment.center,
                        child: const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      ),
                      errorWidget: (_, __, ___) =>
                          const Icon(Icons.image, color: Colors.white24),
                    )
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
                      padding:
                          const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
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

  Widget _relatedVideos() {
    final list = _moreLike.where((e) => e.isPlayable).toList();
    if (list.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text(
                "Up next",
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 15,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Spacer(),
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
                      CachedNetworkImage(
                        imageUrl: v.thumbUrl,
                        fit: BoxFit.cover,
                        memCacheWidth: 400,
                        fadeInDuration: const Duration(milliseconds: 100),
                        placeholder: (_, __) => Container(
                          color: Colors.white10,
                          alignment: Alignment.center,
                          child: const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),
                        ),
                        errorWidget: (_, __, ___) =>
                            const Icon(Icons.image, color: Colors.white24),
                      )
                    else
                      const Icon(Icons.image, color: Colors.white24),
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
                        padding:
                            const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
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

  String _fmt(int n) {
    if (n >= 1000000) return "${(n / 1000000).toStringAsFixed(1)}M";
    if (n >= 1000) return "${(n / 1000).toStringAsFixed(1)}K";
    return "$n";
  }
}