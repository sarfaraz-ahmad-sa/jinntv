import 'package:flutter/material.dart';
import 'api_client.dart';
import 'video_player_screen.dart';

class VideoDetailLoaderScreen extends StatefulWidget {
  final int videoId;
  final String title;

  const VideoDetailLoaderScreen({
    super.key,
    required this.videoId,
    required this.title,
  });

  @override
  State<VideoDetailLoaderScreen> createState() => _VideoDetailLoaderScreenState();
}

class _VideoDetailLoaderScreenState extends State<VideoDetailLoaderScreen> {
  final api = ApiClient(baseUrl: "https://www.jinntv.com");
  String? err;

  @override
  void initState() {
    super.initState();
    _go();
  }

  Future<void> _go() async {
    try {
      final res = await api.getJson("/api_forApp/video_detail.php?video_id=${widget.videoId}");
      final data = (res is Map && res["data"] is Map) ? res["data"] as Map : {};
      final video = (data["video"] is Map) ? data["video"] as Map : {};

      final mp4 = (video["mp4_url"] ?? video["video_url"] ?? "").toString().trim();
      if (mp4.isEmpty) throw Exception("mp4_url not found for video_id=${widget.videoId}");

      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => VideoPlayerScreen(
            title: widget.title,
            videoUrl: mp4.startsWith("http") ? mp4 : "https://www.jinntv.com/$mp4",
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => err = e.toString());
    }
  }

  @override
  Widget build(BuildContext context) {
    if (err != null) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: Center(child: Text(err!, textAlign: TextAlign.center)),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: const Center(child: CircularProgressIndicator()),
    );
  }
}
