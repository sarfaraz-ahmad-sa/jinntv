import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:video_player/video_player.dart';
import 'package:youtube_player_flutter/youtube_player_flutter.dart';

enum PlayerMode { none, youtube, mp4 }

class VideoHeroPlayer extends StatefulWidget {
  final PlayerMode mode;

  final YoutubePlayerController? yt;
  final VideoPlayerController? vp;

  final String thumbUrl;
  final Color accent;

  final VoidCallback? onYoutubeFullscreen;
  final Future<void> Function()? onMp4Fullscreen;

  const VideoHeroPlayer({
    super.key,
    required this.mode,
    required this.thumbUrl,
    required this.accent,
    this.yt,
    this.vp,
    this.onYoutubeFullscreen,
    this.onMp4Fullscreen,
  });

  @override
  State<VideoHeroPlayer> createState() => _VideoHeroPlayerState();
}

class _VideoHeroPlayerState extends State<VideoHeroPlayer> {
  bool _mp4OverlayVisible = true;
  Timer? _overlayTimer;

  bool _showSeekToast = false;
  String _seekToastText = "";
  Timer? _seekToastTimer;

  @override
  void dispose() {
    _overlayTimer?.cancel();
    _seekToastTimer?.cancel();
    super.dispose();
  }

  Widget _netImage(String url, {BoxFit fit = BoxFit.cover, int? memW}) {
    final u = url.trim();
    if (u.isEmpty) return Container(color: Colors.white10);

    return CachedNetworkImage(
      imageUrl: u,
      fit: fit,
      fadeInDuration: const Duration(milliseconds: 120),
      memCacheWidth: memW ?? 900,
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

  void _showSeekToastNow(String text) {
    _seekToastTimer?.cancel();
    if (!mounted) return;
    setState(() {
      _seekToastText = text;
      _showSeekToast = true;
    });
    _seekToastTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() => _showSeekToast = false);
    });
  }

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
    final c = widget.vp;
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

  Future<void> _seekBy(Duration d) async {
    final c = widget.vp;
    if (c == null || !c.value.isInitialized) return;

    final pos = c.value.position;
    final dur = c.value.duration;

    var next = pos + d;
    if (next < Duration.zero) next = Duration.zero;
    if (next > dur) next = dur;

    await c.seekTo(next);
    _showMp4Overlay(autoHide: true);

    final sec = d.inSeconds;
    _showSeekToastNow(sec >= 0 ? "+${sec}s" : "${sec}s");

    if (mounted) setState(() {});
  }

  void _handleMp4DoubleTap(TapDownDetails details, BoxConstraints bc) {
    final x = details.localPosition.dx;
    if (x < bc.maxWidth / 2) {
      _seekBy(const Duration(seconds: -10));
    } else {
      _seekBy(const Duration(seconds: 10));
    }
  }

  Widget _seekToast() {
    return AnimatedOpacity(
      opacity: _showSeekToast ? 1.0 : 0.0,
      duration: const Duration(milliseconds: 150),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.55),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Colors.white.withOpacity(0.10)),
          ),
          child: Text(
            _seekToastText,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final thumb = widget.thumbUrl;

    if (widget.mode == PlayerMode.youtube && widget.yt != null) {
      return AspectRatio(
        aspectRatio: 16 / 9,
        child: Stack(
          fit: StackFit.expand,
          children: [
            _netImage(thumb, fit: BoxFit.cover, memW: 900),
            YoutubePlayerBuilder(
              player: YoutubePlayer(
                controller: widget.yt!,
                showVideoProgressIndicator: true,
                progressIndicatorColor: widget.accent,
                progressColors: ProgressBarColors(
                  playedColor: widget.accent,
                  handleColor: widget.accent,
                  bufferedColor: Colors.white30,
                  backgroundColor: Colors.white10,
                ),
                bottomActions: [
                  const SizedBox(width: 8),
                  const CurrentPosition(),
                  const SizedBox(width: 8),
                  const ProgressBar(isExpanded: true),
                  const SizedBox(width: 8),
                  const RemainingDuration(),
                  const SizedBox(width: 8),
                  IconButton(
                    onPressed: widget.onYoutubeFullscreen,
                    icon: const Icon(Icons.fullscreen, color: Colors.white),
                  ),
                ],
              ),
              builder: (context, player) => player,
            ),
          ],
        ),
      );
    }

    if (widget.mode == PlayerMode.mp4 && widget.vp != null && widget.vp!.value.isInitialized) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        if (_mp4OverlayVisible) return;
        _showMp4Overlay(autoHide: true);
      });

      return LayoutBuilder(
        builder: (context, bc) {
          return AspectRatio(
            aspectRatio: 16 / 9,
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _toggleMp4Overlay,
              onDoubleTapDown: (d) => _handleMp4DoubleTap(d, bc),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  _netImage(thumb, fit: BoxFit.cover, memW: 900),
                  ClipRect(
                    child: FittedBox(
                      fit: BoxFit.cover,
                      alignment: Alignment.center,
                      child: SizedBox(
                        width: widget.vp!.value.size.width,
                        height: widget.vp!.value.size.height,
                        child: VideoPlayer(widget.vp!),
                      ),
                    ),
                  ),
                  _seekToast(),
                  AnimatedOpacity(
                    opacity: _mp4OverlayVisible ? 1.0 : 0.0,
                    duration: const Duration(milliseconds: 180),
                    child: IgnorePointer(
                      ignoring: !_mp4OverlayVisible,
                      child: Container(
                        color: Colors.black.withOpacity(0.20),
                        child: Stack(
                          children: [
                            Center(
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  IconButton(
                                    iconSize: 54,
                                    color: Colors.white,
                                    icon: const Icon(Icons.replay_10),
                                    onPressed: () => _seekBy(const Duration(seconds: -10)),
                                  ),
                                  IconButton(
                                    iconSize: 74,
                                    color: Colors.white,
                                    icon: Icon(
                                      widget.vp!.value.isPlaying
                                          ? Icons.pause_circle_outline
                                          : Icons.play_circle_outline,
                                    ),
                                    onPressed: _toggleMp4PlayPause,
                                  ),
                                  IconButton(
                                    iconSize: 54,
                                    color: Colors.white,
                                    icon: const Icon(Icons.forward_10),
                                    onPressed: () => _seekBy(const Duration(seconds: 10)),
                                  ),
                                ],
                              ),
                            ),
                            Positioned(
                              left: 10,
                              right: 10,
                              bottom: 6,
                              child: VideoProgressIndicator(
                                widget.vp!,
                                allowScrubbing: true,
                                colors: VideoProgressColors(
                                  playedColor: widget.accent,
                                  bufferedColor: Colors.white30,
                                  backgroundColor: Colors.white12,
                                ),
                              ),
                            ),
                            Positioned(
                              right: 6,
                              top: 6,
                              child: IconButton(
                                icon: const Icon(Icons.fullscreen, color: Colors.white),
                                onPressed: () async {
                                  _showMp4Overlay(autoHide: false);
                                  await widget.onMp4Fullscreen?.call();
                                },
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
        },
      );
    }

    return AspectRatio(
      aspectRatio: 16 / 9,
      child: Stack(
        fit: StackFit.expand,
        children: [
          _netImage(thumb, fit: BoxFit.cover, memW: 900),
          Container(color: Colors.black.withOpacity(0.72)),
          const Center(
            child: Icon(Icons.error_outline, color: Colors.white70, size: 46),
          ),
        ],
      ),
    );
  }
}

class Mp4FullScreenPage extends StatefulWidget {
  final VideoPlayerController controller;
  final Color accent;

  const Mp4FullScreenPage({
    super.key,
    required this.controller,
    required this.accent,
  });

  @override
  State<Mp4FullScreenPage> createState() => _Mp4FullScreenPageState();
}

class _Mp4FullScreenPageState extends State<Mp4FullScreenPage> {
  bool overlay = true;
  Timer? _overlayTimer;

  String toastText = "";
  bool showToast = false;
  Timer? toastTimer;

  @override
  void initState() {
    super.initState();
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    _showOverlay(autoHide: true);
    widget.controller.play();
  }

  @override
  void dispose() {
    _overlayTimer?.cancel();
    toastTimer?.cancel();

    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    super.dispose();
  }

  void _showOverlay({bool autoHide = true}) {
    _overlayTimer?.cancel();
    if (!mounted) return;
    if (!overlay) setState(() => overlay = true);

    if (autoHide) {
      _overlayTimer = Timer(const Duration(seconds: 3), () {
        if (!mounted) return;
        if (overlay) setState(() => overlay = false);
      });
    }
  }

  void _showSeekToast(String text) {
    toastTimer?.cancel();
    if (!mounted) return;
    setState(() {
      toastText = text;
      showToast = true;
    });
    toastTimer = Timer(const Duration(milliseconds: 700), () {
      if (!mounted) return;
      setState(() => showToast = false);
    });
  }

  Future<void> _seekBy(Duration d) async {
    final c = widget.controller;
    if (!c.value.isInitialized) return;

    final pos = c.value.position;
    final dur = c.value.duration;

    var next = pos + d;
    if (next < Duration.zero) next = Duration.zero;
    if (next > dur) next = dur;

    await c.seekTo(next);

    final sec = d.inSeconds;
    _showSeekToast(sec >= 0 ? "+${sec}s" : "${sec}s");
    _showOverlay(autoHide: true);

    if (mounted) setState(() {});
  }

  void _handleDoubleTap(TapDownDetails d, BoxConstraints bc) {
    final x = d.localPosition.dx;
    if (x < bc.maxWidth / 2) {
      _seekBy(const Duration(seconds: -10));
    } else {
      _seekBy(const Duration(seconds: 10));
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: Colors.black,
      body: LayoutBuilder(
        builder: (context, bc) {
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {
              setState(() => overlay = !overlay);
              if (overlay) _showOverlay(autoHide: true);
            },
            onDoubleTapDown: (d) => _handleDoubleTap(d, bc),
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned.fill(
                  child: ClipRect(
                    child: FittedBox(
                      fit: BoxFit.contain,
                      alignment: Alignment.center,
                      child: SizedBox(
                        width: c.value.size.width,
                        height: c.value.size.height,
                        child: VideoPlayer(c),
                      ),
                    ),
                  ),
                ),
                AnimatedOpacity(
                  opacity: showToast ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 150),
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.55),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withOpacity(0.10)),
                      ),
                      child: Text(
                        toastText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w900,
                          fontSize: 14,
                        ),
                      ),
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
                          Positioned(
                            top: 18,
                            left: 10,
                            child: SafeArea(
                              child: IconButton(
                                icon: const Icon(Icons.arrow_back, color: Colors.white),
                                onPressed: () => Navigator.of(context).pop(),
                              ),
                            ),
                          ),
                          Center(
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  iconSize: 54,
                                  color: Colors.white,
                                  icon: const Icon(Icons.replay_10),
                                  onPressed: () => _seekBy(const Duration(seconds: -10)),
                                ),
                                IconButton(
                                  iconSize: 74,
                                  color: Colors.white,
                                  icon: Icon(
                                    c.value.isPlaying
                                        ? Icons.pause_circle_outline
                                        : Icons.play_circle_outline,
                                  ),
                                  onPressed: () async {
                                    if (c.value.isPlaying) {
                                      await c.pause();
                                      _showOverlay(autoHide: false);
                                    } else {
                                      await c.play();
                                      _showOverlay(autoHide: true);
                                    }
                                    if (mounted) setState(() {});
                                  },
                                ),
                                IconButton(
                                  iconSize: 54,
                                  color: Colors.white,
                                  icon: const Icon(Icons.forward_10),
                                  onPressed: () => _seekBy(const Duration(seconds: 10)),
                                ),
                              ],
                            ),
                          ),
                          Positioned(
                            left: 14,
                            right: 14,
                            bottom: 14 + bottomInset,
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
          );
        },
      ),
    );
  }
}

class YoutubeFullScreenPage extends StatefulWidget {
  final String youtubeId;
  final Color accent;

  const YoutubeFullScreenPage({
    super.key,
    required this.youtubeId,
    required this.accent,
  });

  @override
  State<YoutubeFullScreenPage> createState() => _YoutubeFullScreenPageState();
}

class _YoutubeFullScreenPageState extends State<YoutubeFullScreenPage> {
  late YoutubePlayerController _controller;
  bool _showBack = true;

  @override
  void initState() {
    super.initState();
    _controller = YoutubePlayerController(
      initialVideoId: widget.youtubeId,
      flags: const YoutubePlayerFlags(
        autoPlay: true,
        mute: false,
        enableCaption: true,
        forceHD: true,
      ),
    );
    _enterFullScreen();
  }

  @override
  void dispose() {
    _controller.dispose();
    _exitFullScreen();
    super.dispose();
  }

  Future<void> _enterFullScreen() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
  }

  Future<void> _exitFullScreen() async {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    await SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
    ]);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: () => setState(() => _showBack = !_showBack),
        child: Stack(
          fit: StackFit.expand,
          children: [
            Center(
              child: YoutubePlayer(
                controller: _controller,
                showVideoProgressIndicator: true,
                progressIndicatorColor: widget.accent,
                progressColors: ProgressBarColors(
                  playedColor: widget.accent,
                  handleColor: widget.accent,
                  bufferedColor: Colors.white30,
                  backgroundColor: Colors.white10,
                ),
                bottomActions: const [
                  SizedBox(width: 8),
                  CurrentPosition(),
                  SizedBox(width: 8),
                  ProgressBar(isExpanded: true),
                  SizedBox(width: 8),
                  RemainingDuration(),
                  SizedBox(width: 8),
                ],
              ),
            ),
            if (_showBack)
              Positioned(
                top: 20,
                left: 12,
                child: SafeArea(
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}