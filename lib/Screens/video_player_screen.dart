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


import 'video_hero_player.dart'; // your hero player (PlayerMode, VideoHeroPlayer, Mp4FullScreenPage)

const String kYouTubeApiKey = "AIzaSyDbjc5NU_fXtSRevHe-1QIKBxyh765H8mc";

class EpisodeItem {
  final String title;
  final String thumbUrl;
  final String? youtubeId;
  final String? mp4Url;
  final String? description;
  final List<String> tags;
  final Duration? duration;

  const EpisodeItem({
    required this.title,
    required this.thumbUrl,
    this.youtubeId,
    this.mp4Url,
    this.description,
    this.tags = const [],
    this.duration,
  });
}

class VideoPlayerScreen extends StatefulWidget {
  final String? title;
  final String? youtubeId;
  final String? mp4Url;
  final int? videoId;

  final String? thumbUrl;
  final String? description;
  final List<String>? tags;

  // Optional lists for UI like screenshot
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
    with WidgetsBindingObserver {
  // Controllers
  PlayerMode _mode = PlayerMode.none;
  YoutubePlayerController? _yt;
  VideoPlayerController? _vp;

  bool loading = true;
  String? err;

  // Guards
  int _loadGen = 0;
  bool _popping = false;
  bool _disposed = false;

  // Brightness overlay
  double _brightness = 0.5;
  bool _showBrightnessOverlay = false;
  Timer? _brightnessOverlayTimer;

  // YT stats
  Timer? _debounceStats;
  int _views = 0;
  int _likes = 0;
  int _comments = 0;
  String? _channelId;

  // UI state for actions
  bool _liked = false;
  bool _disliked = false;
  bool _addedToList = false;

  // Theme
  final Color _accent = const Color(0xFFE53935);

  // Currently selected item (for episodes switching)
  late EpisodeItem _current;

  List<EpisodeItem> get _episodes =>
      widget.moreEpisodes ??
      const [
        EpisodeItem(
          title: "Episode 1 - Islamic Teachings",
          thumbUrl: "",
          youtubeId: null,
          mp4Url: null,
          description: "",
          tags: ["Kids", "Education", "Islamic Studies", "Animation"],
        ),
      ];

  List<EpisodeItem> get _moreLike =>
      widget.moreLikeThis ??
      const [
        EpisodeItem(
          title: "More Like This #1",
          thumbUrl: "",
          youtubeId: null,
          mp4Url: null,
          description: "",
          tags: ["Kids", "Education"],
        ),
      ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _current = EpisodeItem(
      title: (widget.title ?? "Video").trim(),
      thumbUrl: (widget.thumbUrl ?? "").trim(),
      youtubeId: (widget.youtubeId ?? "").trim().isEmpty ? null : widget.youtubeId,
      mp4Url: (widget.mp4Url ?? "").trim().isEmpty ? null : widget.mp4Url,
      description: (widget.description ?? "").trim(),
      tags: widget.tags ?? const ["Kids", "Education", "Islamic Studies"],
    );

    _lockPortraitUi();
    _load();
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

    // dispose old fast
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
          // NOTE: YouTube watermark/plugin internal branding cannot be fully removed (policy),
          // but we are not showing any extra "YouTube tag" in our UI.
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
        kYouTubeApiKey.contains("PASTE_YOUR")) return;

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

      final views = toInt(stats["viewCount"]);
      final likes = toInt(stats["likeCount"]);
      final comments = toInt(stats["commentCount"]);
      final chId = "${snip["channelId"] ?? ""}".trim();

      if (!mounted || gen != _loadGen) return;
      setState(() {
        _views = views;
        _likes = likes;
        _comments = comments;
        _channelId = chId.isEmpty ? null : chId;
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

  Future<void> _openYoutubeSubscribe() async {
    final ch = _channelId;
    if (ch == null || ch.isEmpty) return;
    final uri =
        Uri.parse("https://www.youtube.com/channel/$ch?sub_confirmation=1");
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

  void _selectEpisode(EpisodeItem ep) async {
    // Smooth episode switch
    setState(() {
      _current = ep;
      loading = true;
      err = null;
      _views = 0;
      _likes = 0;
      _comments = 0;
    });

    await _load();
  }

  @override
  Widget build(BuildContext context) {
    // PROOF: uncomment next line to verify new file loads
    // print("✅ NEW VideoPlayerScreen BUILD LOADED");

    final title = (_current.title).trim();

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
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.white),
            onPressed: _handleBack,
          ),
          
          // title: Text(
          //   title.isEmpty ? "Video" : title,
          //   maxLines: 1,
          //   overflow: TextOverflow.ellipsis,
          //   style: const TextStyle(fontWeight: FontWeight.w800),
          // ),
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
        _moreLikeThis(),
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
                    child: const Icon(Icons.fullscreen,
                        color: Colors.white, size: 18),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _infoSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _current.title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 22,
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
              const Text(
                "98% Match",
                style: TextStyle(
                  color: Color(0xFF38D26A),
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text("${_fmt(_views)} views",
                  style: const TextStyle(color: Colors.white70)),
              const Text("2026", style: TextStyle(color: Colors.white54)),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.white24),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  "HD",
                  style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w800),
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
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        child: Row(
          children: [
            _pill(
              icon: Icons.thumb_up_alt_outlined,
              label: _fmt(_likes == 0 ? 0 : _likes),
              selected: _liked,
              onTap: () {
                setState(() {
                  _liked = !_liked;
                  if (_liked) _disliked = false;
                });
                if (isYt) _openYoutubeVideo();
              },
            ),
            const SizedBox(width: 5),
            _iconPill(
              icon: Icons.thumb_down_alt_outlined,
              selected: _disliked,
              onTap: () {
                setState(() {
                  _disliked = !_disliked;
                  if (_disliked) _liked = false;
                });
                if (isYt) _openYoutubeVideo();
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
            if (isYt) ...[
              const SizedBox(width: 5),
              _pill(
                icon: Icons.subscriptions_outlined,
                label: "Subscribe",
                onTap: _openYoutubeSubscribe,
              ),
            ],
            const SizedBox(width: 5),
            // comments count (simple)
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
            Icon(icon, color: fg, size: 18),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(color: fg, fontWeight: FontWeight.w800),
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
        : (widget.tags ?? const ["Kids", "Education", "Islamic Studies", "Animation"]);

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
          if (desc.isNotEmpty) const SizedBox(height: 12),
          Wrap(
            spacing: 10,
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
    final list = _episodes;
    if (list.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      child: Column(
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  "More Episodes",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              TextButton(
                onPressed: () {},
                child: const Text("See All"),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ...list.take(3).map((ep) => _episodeTile(ep)).toList(),
        ],
      ),
    );
  }

  Widget _episodeTile(EpisodeItem ep) {
    return InkWell(
      onTap: () => _selectEpisode(ep),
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
            const Text("45m", style: TextStyle(color: Colors.white54)),
          ],
        ),
      ),
    );
  }

  Widget _moreLikeThis() {
    final list = _moreLike;
    if (list.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "More Like This",
            style: TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 10),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: min(9, list.length),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2 / 3,
            ),
            itemBuilder: (_, i) => _poster(list[i]),
          ),
        ],
      ),
    );
  }

  Widget _poster(EpisodeItem v) {
    return InkWell(
      onTap: () => _selectEpisode(v),
      borderRadius: BorderRadius.circular(14),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(14),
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
                style: const TextStyle(
                    color: Colors.white, fontWeight: FontWeight.w900),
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
