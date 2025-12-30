import 'dart:async';

import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'api_client.dart';

/// ✅ Merged version (NO UI over-change)
/// - Supports: passed youtubeId/mp4Url/title OR load by videoId via API
/// - Uses WebView (WKWebView params on iOS/macOS) for YouTube embed
/// - Provides fallback button: "Watch on YouTube" (fix for Error 153 / embed blocked)
/// - Keeps a simple player area + same style list layout

class VideoPlayerScreen extends StatefulWidget {
  // Optional values from Home / Sections
  final String? title;
  final String? youtubeId;
  final String? mp4Url;

  // Optional: if you want to load by id (detail API)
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

  // Video meta (merged)
  Map<String, dynamic> _video = {};
  List<dynamic> _languages = [];
  List<dynamic> _moreEpisodes = [];
  String _selectedLang = "";

  // WebView for YouTube
  WebViewController? _web;

  // -------------------- Helpers --------------------
  String _asStr(dynamic v) => (v ?? '').toString().trim();

  String _extractYoutubeId(String input) {
    final s = input.trim();
    if (s.isEmpty) return '';

    // if already 11 chars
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

  String _pickYoutubeIdForLang() {
    // 1) language list match
    if (_languages.isNotEmpty && _selectedLang.isNotEmpty) {
      for (final item in _languages) {
        if (item is Map) {
          final lang = _asStr(item["language"]);
          if (lang.toLowerCase() == _selectedLang.toLowerCase()) {
            final y = _asStr(item["youtubeId"] ?? item["youtube_id"]);
            final id = _extractYoutubeId(y);
            if (id.isNotEmpty) return id;
          }
        }
      }
    }

    // 2) fallback
    final raw = _asStr(_video["youtube_id"] ?? _video["video_youtube_id"] ?? _video["youtubeId"]);
    return _extractYoutubeId(raw);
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
    final uri = Uri.tryParse(t);
    if (uri != null && uri.hasScheme) return t;
    return _makeAbsoluteUrl(api.baseUrl, t);
  }

  // -------------------- Load & Play --------------------
  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      loading = true;
      err = null;
    });

    try {
      // ✅ 1) If passed values exist (from Home sections)
      final passedYoutube = _extractYoutubeId(_asStr(widget.youtubeId));
      final passedMp4 = _makeAbsoluteUrl(api.baseUrl, _asStr(widget.mp4Url));
      final passedTitle = _asStr(widget.title);

      if (passedYoutube.isNotEmpty || passedMp4.isNotEmpty) {
        _video = {
          "title": passedTitle,
          "youtube_id": passedYoutube,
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

      // ✅ 2) Else load by videoId (recommended)
      final vid = widget.videoId;
      if (vid == null || vid <= 0) {
        throw Exception("Missing playable source: pass youtubeId/mp4Url OR videoId");
      }

      // IMPORTANT: your PHP expects: /api/video_detail.php?vid=ID
      final res = await api.getJson("/api/video_detail.php?vid=$vid");
      debugPrint("video_detail response: $res");

      if (res is! Map<String, dynamic>) {
        throw Exception("Unexpected API response type: ${res.runtimeType}");
      }

      // your PHP returns: { ok, message, data: { video:{...}, more_episodes:[...] } }
      final ok = res["ok"] == true;
      if (!ok) {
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
    _web = null;

    final youtubeId = _pickYoutubeIdForLang();
    final mp4 = _pickMp4Url();

    debugPrint("VIDEO => youtubeId=$youtubeId mp4=$mp4");

    if (youtubeId.isNotEmpty) {
      _web = _buildYouTubeWebView(youtubeId);
      return;
    }

    // NOTE: mp4 player not added here intentionally (you asked: like YouTube)
    // If you want MP4 too, tell me: we can add video_player/chewie back.
    if (mp4.isNotEmpty) {
      // fallback open external for now
      throw Exception("MP4 provided but custom mp4 player is not enabled. Provide youtube_id OR enable mp4 player.");
    }

    throw Exception("No playable source (youtube/mp4 empty)");
  }

  WebViewController _buildYouTubeWebView(String youtubeId) {
    // ✅ Best config for iOS/macOS (WKWebView)
    final params = WebKitWebViewControllerCreationParams(
      allowsInlineMediaPlayback: true,
      mediaTypesRequiringUserAction: const <PlaybackMediaTypes>{},
    );

    final c = WebViewController.fromPlatformCreationParams(params)
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF000000))
      ..setUserAgent(
        "Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/17.0 Safari/605.1.15",
      );

    final embedUrl = Uri.parse(
      "https://www.youtube-nocookie.com/embed/$youtubeId"
      "?autoplay=1&playsinline=1&rel=0&modestbranding=1"
      "&origin=https://www.jinntv.com",
    );

    c.loadRequest(embedUrl);
    return c;
  }

  Future<void> _openOnYoutube(String youtubeId) async {
    final url = Uri.parse("https://www.youtube.com/watch?v=$youtubeId");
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
    // your episode list may not include youtube_id always
    final y = _asStr(ep["youtube_id"] ?? ep["video_youtube_id"] ?? "");
    final yid = _extractYoutubeId(y);

    setState(() {
      _video = ep.cast<String, dynamic>();
      _languages = [];
      _selectedLang = "";
      loading = true;
      err = null;
    });

    try {
      if (yid.isEmpty) {
        // fallback: call detail API using episode id
        final epId = int.tryParse(_asStr(ep["id"])) ?? 0;
        if (epId > 0) {
          final res = await api.getJson("/api/video_detail.php?vid=$epId");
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
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(err!, textAlign: TextAlign.center),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: _load,
                  child: const Text("Retry"),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final youtubeId = _pickYoutubeIdForLang();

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
                      colors: [
                        Colors.black87,
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),

                // ✅ Player
                if (_web != null)
                  WebViewWidget(controller: _web!)
                else
                  const Center(child: Text("No player")),
              ],
            ),
          ),

          // ✅ Always show fallback button (Error 153 fix)
          if (youtubeId.isNotEmpty)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 0),
              child: ElevatedButton(
                onPressed: () => _openOnYoutube(youtubeId),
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
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 6),
                if (epHeading.isNotEmpty)
                  Text(epHeading, style: Theme.of(context).textTheme.bodyMedium),
                if (seasonHeading.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 2),
                    child: Text(
                      seasonHeading,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ),

                // Debug line (remove later)
                const SizedBox(height: 10),
                Text(
                  "VideoId=${widget.videoId ?? (_video['id'] ?? '')}   Youtube=$youtubeId   Mp4=${_pickMp4Url()}",
                  style: const TextStyle(fontSize: 12, color: Colors.white60),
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
                        .map(
                          (lang) => DropdownMenuItem(
                            value: lang,
                            child: Text(lang),
                          ),
                        )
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
              child: Row(
                children: [
                  Text(
                    "More Episodes",
                    style: Theme.of(context)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                ],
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
                final epThumbRaw = _asStr(
                  ep["video_thumbnail_image"] ?? ep["thumbnail_image"] ?? "",
                );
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
