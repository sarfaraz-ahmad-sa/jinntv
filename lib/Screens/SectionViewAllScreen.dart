import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'video_player_screen.dart';
import 'home_models.dart';
import 'SectionViewAllScreen.dart';
import 'api_client.dart';
import 'home_repo.dart';
import '../db/db_helper.dart';

class SectionViewAllScreen extends StatefulWidget {
  final String title;
  final List<HomeVideoItem> items;
  final String Function(String) thumbToBg;
  final String? activeUserId;
  final Future<bool> Function(int videoId) getLiked;
  final Future<void> Function(int videoId) toggleLike;

  const SectionViewAllScreen({
    super.key,
    required this.title,
    required this.items,
    required this.thumbToBg,
    required this.activeUserId,
    required this.getLiked,
    required this.toggleLike,
  });

  @override
  State<SectionViewAllScreen> createState() => _SectionViewAllScreenState();
}

class _SectionViewAllScreenState extends State<SectionViewAllScreen> {
  static const Color _bg = Color(0xFF0B0F14);
  static const Color _appBar = Color(0xFF0F1723);

  final _searchCtrl = TextEditingController();
  String _q = "";

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  List<HomeVideoItem> get _filtered {
    final q = _q.trim().toLowerCase();
    if (q.isEmpty) return widget.items;

    return widget.items.where((v) {
      final t = (v.title).toLowerCase();
      final slug = (v.slug).toLowerCase();
      return t.contains(q) || slug.contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final items = _filtered;

    return Scaffold(
      backgroundColor: _bg,
      body: CustomScrollView(
        physics: const AlwaysScrollableScrollPhysics(
          parent: ClampingScrollPhysics(),
        ),
        slivers: [
          SliverAppBar(
            backgroundColor: _appBar,
            elevation: 0,
            pinned: true,
            foregroundColor: Colors.white,
            titleSpacing: 12,
            title: Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        style: const TextStyle(
                            color: Colors.white, fontWeight: FontWeight.w600),
                        cursorColor: Colors.white,
                        decoration: InputDecoration(
                          hintText: "Search in ${widget.title}",
                          hintStyle:
                              TextStyle(color: Colors.white.withOpacity(0.55)),
                          border: InputBorder.none,
                        ),
                        onChanged: (v) => setState(() => _q = v),
                      ),
                    ),
                    if (_q.trim().isNotEmpty)
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _q = "");
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Text(
                _q.trim().isEmpty
                    ? "${widget.items.length} items"
                    : "${items.length} results for \"${_q.trim()}\"",
                style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontWeight: FontWeight.w600),
              ),
            ),
          ),

          if (items.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 40),
                child: Center(
                  child: Text(
                    "No results found",
                    style: TextStyle(
                        color: Colors.white.withOpacity(0.7),
                        fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 18),
              sliver: SliverGrid(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 16 / 12,
                ),
                delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final v = items[index];
                    final bg = widget.thumbToBg(v.thumb);

                    return _ViewAllPosterCard(
                      videoId: v.id,
                      title: v.title,
                      backgroundUrl: bg,
                      activeUserId: widget.activeUserId,
                      getLiked: widget.getLiked,
                      toggleLike: widget.toggleLike,
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => VideoPlayerScreen(
                              title: v.title,
                              youtubeId: v.youtubeId,
                              mp4Url: v.mp4Url,
                              videoId: v.id,
                            ),
                          ),
                        );
                      },
                      onLikeChanged: () => setState(() {}),
                    );
                  },
                  childCount: items.length,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _ViewAllPosterCard extends StatelessWidget {
  final int videoId;
  final String title;
  final String backgroundUrl;
  final String? activeUserId;
  final VoidCallback onTap;
  final VoidCallback onLikeChanged;

  final Future<bool> Function(int videoId) getLiked;
  final Future<void> Function(int videoId) toggleLike;

  const _ViewAllPosterCard({
    required this.videoId,
    required this.title,
    required this.backgroundUrl,
    required this.activeUserId,
    required this.onTap,
    required this.onLikeChanged,
    required this.getLiked,
    required this.toggleLike,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: RepaintBoundary(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CachedNetworkImage(
                      imageUrl: backgroundUrl,
                      fit: BoxFit.cover,
                      memCacheWidth: 900,
                      fadeInDuration: const Duration(milliseconds: 120),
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
                        child: const Icon(
                          Icons.image_not_supported_outlined,
                          color: Colors.white54,
                        ),
                      ),
                    ),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [Colors.transparent, Colors.transparent],
                        ),
                      ),
                    ),
                    if (activeUserId != null)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: FutureBuilder<bool>(
                          future: getLiked(videoId),
                          builder: (_, snap) {
                            final liked = snap.data == true;

                            return InkWell(
                              onTap: () async {
                                await toggleLike(videoId);
                                onLikeChanged();
                              },
                              borderRadius: BorderRadius.circular(22),
                              child: Container(
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.35),
                                  borderRadius: BorderRadius.circular(22),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.12),
                                  ),
                                ),
                                child: Icon(
                                  liked
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  size: 18,
                                  color:
                                      liked ? Colors.redAccent : Colors.white,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 14,
              height: 1.15,
            ),
          ),
        ],
      ),
    );
  }
}