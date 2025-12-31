import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';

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

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  final api = ApiClient(baseUrl: "https://www.jinntv.com");

  bool loading = true;
  String? err;

  Map<String, dynamic> _video = {};
  List<dynamic> _languages = [];
  List<dynamic> _moreEpisodes = [];
  String _selectedLang = "";

  YoutubePlayerController? _yt;

  // -------------------- Helpers --------------------
  String _asStr(dynamic v) => (v ?? '').toString().trim();
  int _asInt(dynamic v) => int.tryParse((v ?? 0).toString()) ?? 0;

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
            final y = _asStr(item["youtubeId"] ?? item["youtube_id"]);
            if (y.isNotEmpty) return y;
          }
        }
      }
    }

    // 2) fallback
    return _asStr(_video["youtube_id"] ?? _video["video_youtube_id"] ?? _video["youtubeId"]);
  }

  String _pickMp4Url() {
    final raw = _asStr(
      _video["mp4_url"] ??
          _video["video_url"] ??
          _video["video_thumbnail_video"] ??
          _video["video_thumbnail_video_netflix"] ??
          '',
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
          '',
    );

    if (t.isEmpty) return '';
    return _makeAbsoluteUrl(api.baseUrl, t);
  }

  // -------------------- Load & Play --------------------
  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    try {
      _yt?.close();
    } catch (_) {}
    _yt = null;
    super.dispose();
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
      if (res["ok"] != true) {
        throw Exception(res["message"]?.toString() ?? "API error");
      }

      final data = (res["data"] is Map) ? (res["data"] as Map) : <String, dynamic>{};
      final videoMap = (data["video"] is Map) ? (data["video"] as Map) : <String, dynamic>{};

      _video = videoMap.cast<String, dynamic>();
      _languages = (videoMap["languages"] is List) ? (videoMap["languages"] as List) : [];
      _moreEpisodes = (data["more_episodes"] is List) ? (data["more_episodes"] as List) : [];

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
    try {
      _yt?.close();
    } catch (_) {}
    _yt = null;

    final youtubeRaw = _pickYoutubeRawForLang();
    final youtubeId = _extractYoutubeId(youtubeRaw);
    final mp4 = _pickMp4Url();

    debugPrint("PLAYER => youtubeRaw=$youtubeRaw youtubeId=$youtubeId mp4=$mp4");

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
      return;
    }

    if (mp4.isNotEmpty) {
      throw Exception("MP4 available but MP4 player is not enabled in this screen.");
    }

    throw Exception("No playable source (youtube/mp4 empty)");
  }

  Future<void> _openOnYoutube(String youtubeRaw) async {
    final id = _extractYoutubeId(youtubeRaw);
    final url = id.isNotEmpty
        ? Uri.parse("https://www.youtube.com/watch?v=$id")
        : Uri.parse(youtubeRaw);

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
      final yRaw = _asStr(ep["youtube_id"] ?? ep["video_youtube_id"] ?? ep["youtubeId"] ?? "");
      final yid = _extractYoutubeId(yRaw);

      if (yid.isEmpty) {
        final epId = _asInt(ep["id"]);
        if (epId > 0) {
          final res = await api.getJson("/api_forApp/video_detail.php?vid=$epId");
          if (res is Map<String, dynamic> && res["ok"] == true) {
            final data = (res["data"] is Map) ? (res["data"] as Map) : <String, dynamic>{};
            final videoMap = (data["video"] is Map) ? (data["video"] as Map) : <String, dynamic>{};

            _video = videoMap.cast<String, dynamic>();
            _languages = (videoMap["languages"] is List) ? (videoMap["languages"] as List) : [];
            _moreEpisodes = (data["more_episodes"] is List) ? (data["more_episodes"] as List) : [];

            if (_languages.isNotEmpty) {
              final first = _languages.first;
              if (first is Map) _selectedLang = _asStr(first["language"]);
            }
          }
        }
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

  // -------------------- UI --------------------
  @override
  Widget build(BuildContext context) {
    final title = _asStr(_video["title"] ?? _video["video_title"]);
    final epHeading = _asStr(_video["episode_heading"] ?? _video["video_episode_heading"]);
    final seasonHeading = _asStr(_video["season_heading"] ?? _video["video_season_heading"]);
    final thumb = _pickThumbUrl();

    if (loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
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

    final youtubeRaw = _pickYoutubeRawForLang();
    final youtubeId = _extractYoutubeId(youtubeRaw);

    return Scaffold(
      appBar: AppBar(
        title: Text(title.isEmpty ? "Player" : title),
      ),
      body: ListView(
        children: [
          AspectRatio(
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

                // ✅ Cross-platform YouTube player (iframe)
                if (_yt != null && youtubeId.isNotEmpty)
                  YoutubePlayer(
                    controller: _yt!,
                    aspectRatio: 16 / 9,
                  )
                else
                  const Center(child: Text("No player")),
              ],
            ),
          ),

          // Fallback button
          if (youtubeRaw.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: ElevatedButton(
                onPressed: () => _openOnYoutube(youtubeRaw),
                child: const Text("Watch on YouTube"),
              ),
            ),

          const SizedBox(height: 12),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.isEmpty ? "Untitled" : title,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                if (epHeading.isNotEmpty) Text(epHeading, style: Theme.of(context).textTheme.bodyMedium),
                if (seasonHeading.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(seasonHeading, style: Theme.of(context).textTheme.bodySmall),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          if (_languages.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Row(
                children: [
                  const Text("Language:  "),
                  const SizedBox(width: 8),
                  DropdownButton<String>(
                    value: _selectedLang.isEmpty ? null : _selectedLang,
                    hint: const Text("Select"),
                    items: _languages
                        .whereType<Map>()
                        .map((m) => _asStr(m["language"]))
                        .where((s) => s.isNotEmpty)
                        .toSet()
                        .map((lang) => DropdownMenuItem(value: lang, child: Text(lang)))
                        .toList(),
                    onChanged: (v) {
                      if (v != null) _changeLanguage(v);
                    },
                  ),
                ],
              ),
            ),

          const SizedBox(height: 18),

          if (_moreEpisodes.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              child: Text(
                "More Episodes",
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ),

          if (_moreEpisodes.isNotEmpty)
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 18),
              itemCount: _moreEpisodes.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, i) {
                final ep = _moreEpisodes[i];
                if (ep is! Map) return const SizedBox.shrink();

                final epTitle = _asStr(ep["video_title"] ?? ep["title"]);
                final epHead = _asStr(ep["video_episode_heading"] ?? ep["episode_heading"]);
                final epThumbRaw = _asStr(ep["video_thumbnail_image"] ?? ep["thumbnail_image"] ?? "");
                final epThumb = epThumbRaw.isEmpty ? "" : _makeAbsoluteUrl(api.baseUrl, epThumbRaw);

                return InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _playEpisodeFromList(ep),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(12),
                      color: Colors.white10,
                    ),
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            width: 110,
                            height: 66,
                            color: Colors.black26,
                            child: epThumb.isEmpty
                                ? const Icon(Icons.play_circle_outline, size: 28)
                                : Image.network(
                                    epThumb,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, __, ___) =>
                                        const Icon(Icons.play_circle_outline, size: 28),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                epTitle.isEmpty ? "Episode" : epTitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontWeight: FontWeight.w600),
                              ),
                              if (epHead.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  epHead,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, color: Colors.white70),
                                ),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
