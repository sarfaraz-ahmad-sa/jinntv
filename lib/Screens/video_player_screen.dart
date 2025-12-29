import 'package:flutter/material.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'api_client.dart';

class VideoPlayerScreen extends StatefulWidget {
  const VideoPlayerScreen({super.key, required this.videoId});
  final int videoId;

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  final api = ApiClient(baseUrl: "https://www.jinntv.com");

  bool loading = true;
  String? err;

  YoutubePlayerController? yt;
  VideoPlayerController? vp;
  ChewieController? chewie;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await api.getJson("/api_forApp/video_detail.php?id=${widget.videoId}");

      final youtubeId = (data["youtube_id"] ?? "") as String;
      final mp4 = (data["mp4_url"] ?? "") as String;

      if (youtubeId.isNotEmpty) {
        yt = YoutubePlayerController.fromVideoId(
          videoId: youtubeId,
          autoPlay: true,
          params: const YoutubePlayerParams(
            showFullscreenButton: true,
            playsInline: false,
          ),
        );
      } else if (mp4.isNotEmpty) {
        vp = VideoPlayerController.networkUrl(Uri.parse(mp4));
        await vp!.initialize();
        chewie = ChewieController(
          videoPlayerController: vp!,
          autoPlay: true,
          allowFullScreen: true,
        );
      } else {
        throw Exception("No playable source");
      }

      setState(() => loading = false);
    } catch (e) {
      setState(() {
        loading = false;
        err = e.toString();
      });
    }
  }

  @override
  void dispose() {
    yt?.close();
    chewie?.dispose();
    vp?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (err != null) return Scaffold(appBar: AppBar(), body: Center(child: Text(err!)));

    if (yt != null) {
      return Scaffold(
        appBar: AppBar(title: const Text("Player")),
        body: YoutubePlayerScaffold(
          controller: yt!,
          builder: (context, player) => Center(child: player),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: const Text("Player")),
      body: Center(child: Chewie(controller: chewie!)),
    );
  }
}
