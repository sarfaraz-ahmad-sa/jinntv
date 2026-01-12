import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import 'package:video_player/video_player.dart';

import 'api_client.dart';

class VideoPlayerScreen extends StatefulWidget {
  // Optional values from Home / Sections
  final String? title;
  final String? youtubeId; // can be ID or full URL
  final String? mp4Url;

  // Optional: load by id (detail API)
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

enum _PlayerMode { none, youtube, mp4 }

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  final api = ApiClient(baseUrl: "https://www.jinntv.com");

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

  // -------------------- Helpers --------------------
  String _asStr(dynamic v) => (v ?? '').toString().trim();
  int _asInt(dynamic v) => int.tryParse((v ?? 0).toString()) ?? 0;

  String _extractYoutubeId(String input) {
    final s = input.trim();
    if (s.isEmpty) return '';

    // direct 11-char id
    final idLike = RegExp(r'^[a-zA-Z0-9_-]{11}$');
    if (idLike.hasMatch(s)) return s;

    final uri = Uri.tryParse(s);
    if (uri == null) return '';

    // youtu.be/<id>
    if (uri.host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
      return uri.pathSegments.first;
    }

    // youtube.com/watch?v=<id>
    final v = uri.queryParameters['v'];
    if (v != null && v.isNotEmpty) return v;

    // youtube.com/shorts/<id> or /embed/<id>
    if (uri.pathSegments.length >= 2) {
      final a = uri.pathSegments[0];
      final b = uri.pathSegments[1];
      if (a == 'shorts' || a == 'embed') return b;
    }

    return '';
  }

  String _makeAbsoluteUrl(String baseUrl, String url) {
    final s = url.trim();
    if (s.isEmpty) return '';
    final uri = Uri.tryParse(s);
    if (uri != null && uri.hasScheme) return s;
    return Uri.parse(baseUrl).resolve(s).toString();
  }

  String _pickYoutubeRawForLang() {
    // 1) language list match
    if (_languages.isNotEmpty && _selectedLang.isNotEmpty) {
      for (final item in _languages) {
        if (item is Map) {
          final lang = _asStr(item["language"]);
          if (lang.toLowerCase() == _selectedLang.toLowerCase()) {
            final y = _asStr(item["youtubeId"] ?? item["youtube_id"] ?? item["video_youtube_id"]);
            if (y.isNotEmpty) return y;
          }
        }
      }
    }

    // 2) fallback (support multiple server keys)
    return _asStr(
      _video["youtube_id"] ??
          _video["video_youtube_id"] ??
          _video["youtubeId"] ??
          _video["video_thumbnail_video_youtube"] ??
          "",
    );
  }

  String _pickMp4Url() {
    final raw = _asStr(
      _video["mp4_url"] ??
          _video["video_url"] ??
          _video["video_mp4"] ??
          _video["video_file"] ??
          _video["video_thumbnail_video"] ??
          _video["video_thumbnail_video_netflix"] ??
          "",
    );
    return _makeAbsoluteUrl(api.baseUrl, raw);
  }

  String _pickThumbUrl() {
    final t = _asStr(
      _video["thumbnail_image"] ??
          _video["video_thumbnail_image_homepage"] ??
          _video["video_thumbnail_image"] ??
          _video["video_thumbnail_image_netflix"] ??
          _video["video_thumbnail_image_homepage_netflix"] ??
          "",
    );

    if (t.isEmpty) return '';
    return _makeAbsoluteUrl(api.baseUrl, t);
  }

  String _pickPosterFromItem(Map item) {
    final raw = _asStr(
      item["thumbnail_image"] ??
          item["video_thumbnail_image_homepage"] ??
          item["video_thumbnail_image"] ??
          item["video_thumbnail_image_netflix"] ??
          item["video_thumbnail_image_homepage_netflix"] ??
          "",
    );
    return raw.isEmpty ? '' : _makeAbsoluteUrl(api.baseUrl, raw);
  }

  // -------------------- Load & Play --------------------
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _disposePlayers();
    super.dispose();
  }

  Future<void> _disposePlayers() async {
    try {
      _yt?.close();
    } catch (_) {}
    _yt = null;

    try {
      await _vp?.dispose();
    } catch (_) {}
    _vp = null;

    _mode = _PlayerMode.none;
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      err = null;
    });

    try {
      // 1) Passed values exist
      final passedYoutubeRaw = _asStr(widget.youtubeId);
      final passedMp4 = _makeAbsoluteUrl(api.baseUrl, _asStr(widget.mp4Url));
      final passedTitle = _asStr(widget.title);

      if (passedYoutubeRaw.isNotEmpty || passedMp4.isNotEmpty) {
        _video = {
          "title": passedTitle,
          "youtube_id": passedYoutubeRaw, // keep raw (url/id)
          "mp4_url": passedMp4,
        };
        _languages = [];
        _moreEpisodes = [];
        _relatedVideos = [];
        _selectedLang = "";

        await _preparePlayer();
        if (!mounted) return;
        setState(() => loading = false);
        return;
      }

      // 2) load by videoId
      final vid = widget.videoId;
      if (vid == null || vid <= 0) {
        throw Exception("Missing playable source: pass youtubeId/mp4Url OR videoId");
      }

      final res = await api.getJson("/api_forApp/video_detail.php?vid=$vid");

      if (res is! Map<String, dynamic>) {
        throw Exception("Unexpected API response type: ${res.runtimeType}");
      }

      // IMPORTANT: API should return ok=true/false
      if (res["ok"] != true) {
        throw Exception(res["message"]?.toString() ?? "API error");
      }

      final data = (res["data"] is Map) ? (res["data"] as Map) : <String, dynamic>{};
      final videoMap = (data["video"] is Map) ? (data["video"] as Map) : <String, dynamic>{};

      _video = videoMap.cast<String, dynamic>();
      _languages = (videoMap["languages"] is List) ? (videoMap["languages"] as List) : [];
      _moreEpisodes = (data["more_episodes"] is List) ? (data["more_episodes"] as List) : [];

      _relatedVideos = (data["related_videos"] is List)
          ? (data["related_videos"] as List)
          : (data["related"] is List)
              ? (data["related"] as List)
              : (data["relatedVideos"] is List)
                  ? (data["relatedVideos"] as List)
                  : [];

      if (_languages.isNotEmpty) {
        final first = _languages.first;
        if (first is Map) _selectedLang = _asStr(first["language"]);
      }

      await _preparePlayer();

      if (!mounted) return;
      setState(() => loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        err = e.toString();
      });
    }
  }

  Future<void> _preparePlayer() async {
    await _disposePlayers();

    final youtubeRaw = _pickYoutubeRawForLang();
    final youtubeId = _extractYoutubeId(youtubeRaw);
    final mp4 = _pickMp4Url();

    debugPrint("PLAYER => youtubeRaw=$youtubeRaw youtubeId=$youtubeId mp4=$mp4");

    // Prefer YouTube if available
    if (youtubeId.isNotEmpty) {
      _yt = YoutubePlayerController.fromVideoId(
        videoId: youtubeId,
        autoPlay: true,
        params: const YoutubePlayerParams(
          playsInline: true,
          showControls: true,
          showFullscreenButton: true,
          strictRelatedVideos: true,
          mute: false,
        ),
      );
      _mode = _PlayerMode.youtube;
      return;
    }

    // Fallback to MP4
    if (mp4.isNotEmpty) {
      final c = VideoPlayerController.networkUrl(Uri.parse(mp4));
      _vp = c;
      await c.initialize();
      await c.setLooping(true);
      await c.play();
      _mode = _PlayerMode.mp4;
      return;
    }

    _mode = _PlayerMode.none;
    throw Exception("No playable source (youtube/mp4 empty)");
  }

  Future<void> _openOnYoutube(String youtubeRaw) async {
    final id = _extractYoutubeId(youtubeRaw);
    final url = id.isNotEmpty ? Uri.parse("https://www.youtube.com/watch?v=$id") : Uri.parse(youtubeRaw);
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  Future<void> _changeLanguage(String newLang) async {
    if (newLang == _selectedLang) return;

    setState(() {
      _selectedLang = newLang;
      loading = true;
      err = null;
    });

    try {
      await _preparePlayer();
      if (!mounted) return;
      setState(() => loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        err = e.toString();
      });
    }
  }

  Future<void> _playEpisodeFromList(Map ep) async {
    setState(() {
      _video = ep.cast<String, dynamic>();
      _languages = [];
      _selectedLang = "";
      loading = true;
      err = null;
    });

    try {
      // If episode has youtube/mp4 directly, play it. Otherwise fetch detail by id.
      final yRaw = _asStr(ep["youtube_id"] ?? ep["video_youtube_id"] ?? ep["youtubeId"] ?? "");
      final yid = _extractYoutubeId(yRaw);
      final mp4Raw = _asStr(ep["mp4_url"] ?? ep["video_url"] ?? "");
      final mp4 = _makeAbsoluteUrl(api.baseUrl, mp4Raw);

      if (yid.isEmpty && mp4.isEmpty) {
        final epId = _asInt(ep["id"]);
        if (epId > 0) {
          final res = await api.getJson("/api_forApp/video_detail.php?vid=$epId");
          if (res is Map<String, dynamic> && res["ok"] == true) {
            final data = (res["data"] is Map) ? (res["data"] as Map) : <String, dynamic>{};
            final videoMap = (data["video"] is Map) ? (data["video"] as Map) : <String, dynamic>{};

            _video = videoMap.cast<String, dynamic>();
            _languages = (videoMap["languages"] is List) ? (videoMap["languages"] as List) : [];
            _moreEpisodes = (data["more_episodes"] is List) ? (data["more_episodes"] as List) : [];

            _relatedVideos = (data["related_videos"] is List)
                ? (data["related_videos"] as List)
                : (data["related"] is List)
                    ? (data["related"] as List)
                    : (data["relatedVideos"] is List)
                        ? (data["relatedVideos"] as List)
                        : [];

            if (_languages.isNotEmpty) {
              final first = _languages.first;
              if (first is Map) _selectedLang = _asStr(first["language"]);
            }
          }
        }
      } else {
        // Ensure current episode has canonical keys
        _video["youtube_id"] = yRaw;
        _video["mp4_url"] = mp4;
      }

      await _preparePlayer();
      if (!mounted) return;
      setState(() => loading = false);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        loading = false;
        err = e.toString();
      });
    }
  }

  // -------------------- Netflix UI blocks --------------------
  Widget _buildHeroPlayer(BuildContext context, String thumb, String title) {
    final youtubeRaw = _pickYoutubeRawForLang();
    final youtubeId = _extractYoutubeId(youtubeRaw);

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (thumb.isNotEmpty)
            Image.network(
              thumb,
              fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.bottomCenter,
                end: Alignment.topCenter,
                colors: [Colors.black87, Colors.transparent],
              ),
            ),
          ),

          // Player
          if (_mode == _PlayerMode.youtube && _yt != null && youtubeId.isNotEmpty)
            YoutubePlayer(controller: _yt!, aspectRatio: 16 / 9)
          else if (_mode == _PlayerMode.mp4 && _vp != null && _vp!.value.isInitialized)
            Stack(
              fit: StackFit.expand,
              children: [
                FittedBox(
                  fit: BoxFit.cover,
                  child: SizedBox(
                    width: _vp!.value.size.width,
                    height: _vp!.value.size.height,
                    child: VideoPlayer(_vp!),
                  ),
                ),
                Align(
                  alignment: Alignment.center,
                  child: IconButton(
                    iconSize: 54,
                    color: Colors.white,
                    icon: Icon(_vp!.value.isPlaying ? Icons.pause_circle_outline : Icons.play_circle_outline),
                    onPressed: () {
                      if (_vp == null) return;
                      setState(() {
                        if (_vp!.value.isPlaying) {
                          _vp!.pause();
                        } else {
                          _vp!.play();
                        }
                      });
                    },
                  ),
                ),
              ],
            )
          else
            const Center(child: Text("No player", style: TextStyle(color: Colors.white70))),

          // Top overlay controls (like Netflix)
          Positioned(
            left: 8,
            right: 8,
            top: 8,
            child: SafeArea(
              bottom: false,
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                  const Spacer(),
                  IconButton(
                    icon: const Icon(Icons.open_in_new, color: Colors.white),
                    onPressed: () {
                      if (youtubeRaw.isNotEmpty) _openOnYoutube(youtubeRaw);
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeasonDropdown() {
    // If you have seasons list from API, replace with dynamic list.
    final seasons = ["Season 1"];
    final current = seasons.first;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white12,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.white12),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          dropdownColor: Colors.black87,
          value: current,
          icon: const Icon(Icons.arrow_drop_down, color: Colors.white),
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
          items: seasons.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
          onChanged: (v) {},
        ),
      ),
    );
  }

  Widget _buildEpisodeRow(BuildContext context, {required int index, required Map ep}) {
    final m = ep.cast<dynamic, dynamic>();

    final epTitle = _asStr(m["video_title"] ?? m["title"]);
    final desc = _asStr(m["description"] ?? m["video_description"] ?? m["video_short_description"]);

    final epThumb = _pickPosterFromItem(m.cast<String, dynamic>());
    final duration = _asStr(m["duration"] ?? m["runtime"] ?? m["minutes"]);

    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              InkWell(
                borderRadius: BorderRadius.circular(8),
                onTap: () => _playEpisodeFromList(m),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    width: 150,
                    height: 84,
                    color: Colors.white10,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (epThumb.isNotEmpty)
                          Image.network(
                            epThumb,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                          ),
                        const Center(
                          child: Icon(Icons.play_circle_outline, size: 38, color: Colors.white),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "$index. ${epTitle.isEmpty ? "Episode" : epTitle}",
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                    ),
                    const SizedBox(height: 6),
                    if (duration.isNotEmpty)
                      Text(
                        duration,
                        style: const TextStyle(color: Colors.white60, fontSize: 12),
                      ),
                  ],
                ),
              ),
              IconButton(
                onPressed: () {},
                icon: const Icon(Icons.download_outlined, color: Colors.white70),
              ),
            ],
          ),
          if (desc.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              desc,
              style: const TextStyle(color: Colors.white60, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildEpisodesTab(BuildContext context) {
    final episodes = _moreEpisodes.whereType<Map>().toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      children: [
        Row(
          children: [
            _buildSeasonDropdown(),
            const Spacer(),
            IconButton(
              onPressed: () {},
              icon: const Icon(Icons.info_outline, color: Colors.white70),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (episodes.isEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 30),
            child: Center(child: Text("No episodes", style: TextStyle(color: Colors.white70))),
          )
        else
          ...List.generate(episodes.length, (i) => _buildEpisodeRow(context, index: i + 1, ep: episodes[i])),
      ],
    );
  }

  Widget _buildTrailersTab(BuildContext context) {
    // Bind trailers here if you have API keys
    final trailers = <Map<String, dynamic>>[];

    if (trailers.isEmpty) {
      return const Center(child: Text("No trailers", style: TextStyle(color: Colors.white70)));
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      itemCount: trailers.length,
      itemBuilder: (_, i) => _buildEpisodeRow(context, index: i + 1, ep: trailers[i]),
    );
  }

  Widget _buildMoreLikeThisTab(BuildContext context) {
    final items = _relatedVideos.whereType<Map>().toList();

    if (items.isEmpty) {
      return const Center(child: Text("No related videos", style: TextStyle(color: Colors.white70)));
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 0.68,
      ),
      itemCount: items.length,
      itemBuilder: (_, i) {
        final raw = items[i];
        final m = raw.cast<dynamic, dynamic>();
        final name = _asStr(m["video_title"] ?? m["title"]);
        final poster = _pickPosterFromItem(m.cast<String, dynamic>());

        return InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: () => _playEpisodeFromList(m),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: Container(
              color: Colors.white10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (poster.isNotEmpty)
                    Image.network(
                      poster,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                    ),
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
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600),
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

  // -------------------- UI --------------------
  @override
  Widget build(BuildContext context) {
    final title = _asStr(_video["title"] ?? _video["video_title"]);
    final epHeading = _asStr(_video["episode_heading"] ?? _video["video_episode_heading"]);
    final seasonHeading = _asStr(_video["season_heading"] ?? _video["video_season_heading"]);
    final thumb = _pickThumbUrl();

    if (loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (err != null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Player")),
        body: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(err!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                ElevatedButton(onPressed: _load, child: const Text("Retry")),
              ],
            ),
          ),
        ),
      );
    }

    return DefaultTabController(
      length: 3,
      child: Scaffold(
        backgroundColor: Colors.black,
        appBar: AppBar(
          backgroundColor: Colors.black,
          elevation: 0,
          title: Text(title.isEmpty ? "Player" : title),
        ),
        body: Column(
          children: [
            _buildHeroPlayer(context, thumb, title),

            // Optional meta text under hero
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (epHeading.isNotEmpty) Text(epHeading, style: const TextStyle(color: Colors.white70)),
                  if (seasonHeading.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(seasonHeading, style: const TextStyle(color: Colors.white54)),
                    ),
                  if (_languages.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        const Text("Language:  ", style: TextStyle(color: Colors.white70)),
                        DropdownButton<String>(
                          dropdownColor: Colors.black87,
                          value: _selectedLang.isEmpty ? null : _selectedLang,
                          hint: const Text("Select", style: TextStyle(color: Colors.white70)),
                          items: _languages
                              .whereType<Map>()
                              .map((m) => _asStr(m["language"]))
                              .where((s) => s.isNotEmpty)
                              .toSet()
                              .map((lang) => DropdownMenuItem(
                                    value: lang,
                                    child: Text(lang, style: const TextStyle(color: Colors.white)),
                                  ))
                              .toList(),
                          onChanged: (v) {
                            if (v != null) _changeLanguage(v);
                          },
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            const TabBar(
              isScrollable: true,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              indicatorColor: Colors.red,
              tabs: [
                Tab(text: "Episodes"),
                Tab(text: "Trailers & More"),
                Tab(text: "More like this"),
              ],
            ),

            Expanded(
              child: TabBarView(
                children: [
                  _buildEpisodesTab(context),
                  _buildTrailersTab(context),
                  _buildMoreLikeThisTab(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
