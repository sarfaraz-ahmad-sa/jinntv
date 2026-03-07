// lib/Screens/notifications_screen.dart
// ✅ MERGED: JinnTV branded notifications screen
// - YouTube/Facebook style inbox
// - unread badge
// - tap routing
// - auto-refresh on push
// - branded header with back arrow + logo

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../db/db_helper.dart';
import '../services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  static const _bg = Color(0xFF0B0F14);
  static const _card = Color(0xFF0F1625);
  static const _muted = Colors.white70;

  final _scroll = ScrollController();

  bool _loading = true;
  bool _loadingMore = false;
  bool _hasMore = true;

  int _unread = 0;
  final int _limit = 20;
  int _offset = 0;

  int? _userId;
  String? _error;

  final List<NotifItem> _items = [];

  bool _showUnreadOnly = false;

  late final VoidCallback _refreshCb;

  @override
  void initState() {
    super.initState();

    _refreshCb = () {
      if (!mounted) return;
      _fetchFirst();
    };
    NotifBus.instance.addRefreshListener(_refreshCb);

    _boot();

    _scroll.addListener(() {
      if (!_hasMore || _loadingMore || _loading) return;
      if (_scroll.position.pixels >= _scroll.position.maxScrollExtent - 280) {
        _loadMore();
      }
    });
  }

  @override
  void dispose() {
    NotifBus.instance.removeRefreshListener(_refreshCb);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _boot() async {
    final uid = await DBHelper.getUserIdInt();
    setState(() {
      _userId = uid;
      _loading = true;
      _error = null;
    });

    if (uid == null || uid <= 0) {
      setState(() {
        _loading = false;
        _error = "User not logged in";
      });
      return;
    }

    await _fetchFirst();
  }

  Uri _listUri({required int userId, required int limit, required int offset}) {
    return Uri.parse(
      "https://jinntv.com/api_forApp/getNotifications.php"
      "?user_id=$userId&limit=$limit&offset=$offset",
    );
  }

  Future<void> _fetchFirst() async {
    final uid = _userId;
    if (uid == null || uid <= 0) return;

    setState(() {
      _loading = true;
      _error = null;
      _offset = 0;
      _hasMore = true;
      _items.clear();
    });

    try {
      final res = await http.get(_listUri(userId: uid, limit: _limit, offset: 0));
      if (res.statusCode != 200) throw Exception("HTTP ${res.statusCode}");

      final json = jsonDecode(res.body);
      if (json is! Map || json["status"] != "success") {
        throw Exception("Bad response");
      }

      final unread = (json["unread"] ?? 0);
      final items = (json["items"] as List?) ?? const [];

      final parsed = items
          .whereType<Map>()
          .map((m) => NotifItem.fromJson(m.cast<String, dynamic>()))
          .toList();

      final unreadInt =
          (unread is int) ? unread : int.tryParse(unread.toString()) ?? 0;

      setState(() {
        _unread = unreadInt;
        _items.addAll(parsed);
        _offset = parsed.length;
        _hasMore = parsed.length == _limit;
        _loading = false;
      });

      NotifBus.instance.setUnread(_unread);
    } catch (_) {
      setState(() {
        _loading = false;
        _error = "Failed to load notifications";
      });
    }
  }

  Future<void> _loadMore() async {
    final uid = _userId;
    if (uid == null || uid <= 0) return;

    setState(() => _loadingMore = true);

    try {
      final res = await http.get(_listUri(userId: uid, limit: _limit, offset: _offset));
      if (res.statusCode != 200) throw Exception("HTTP ${res.statusCode}");

      final json = jsonDecode(res.body);
      if (json is! Map || json["status"] != "success") {
        throw Exception("Bad response");
      }

      final items = (json["items"] as List?) ?? const [];
      final parsed = items
          .whereType<Map>()
          .map((m) => NotifItem.fromJson(m.cast<String, dynamic>()))
          .toList();

      final unread = (json["unread"] ?? _unread);
      final unreadInt =
          (unread is int) ? unread : int.tryParse(unread.toString()) ?? _unread;

      setState(() {
        _items.addAll(parsed);
        _offset += parsed.length;
        _hasMore = parsed.length == _limit;
        _loadingMore = false;
        _unread = unreadInt;
      });

      NotifBus.instance.setUnread(_unread);
    } catch (_) {
      setState(() => _loadingMore = false);
    }
  }

  Future<void> _ackOpened(NotifItem item) async {
    final uid = _userId;
    if (uid == null || uid <= 0) return;
    if (item.isRead) return;

    try {
      await http.post(
        Uri.parse("https://jinntv.com/api_forApp/notificationAck.php"),
        body: {
          "notification_id": item.notificationId.toString(),
          "user_id": uid.toString(),
          "event": "opened",
        },
      );
    } catch (_) {}
  }

  Future<void> _onTap(NotifItem item) async {
    setState(() {
      final idx = _items.indexWhere((x) => x.notificationId == item.notificationId);
      if (idx >= 0) {
        _items[idx] = _items[idx].copyWith(isRead: true, status: "opened");
      }
      if (_unread > 0) _unread -= 1;
    });

    NotifBus.instance.setUnread(_unread);

    await _ackOpened(item);

    if (!mounted) return;
    NotificationService.instance.routeRedirect(context, item.redirect);
  }

  Widget _badge(int count) {
    final text = count <= 0 ? "0" : (count > 99 ? "99+" : "$count");

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: count > 0 ? Colors.redAccent : Colors.white12,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w800,
          color: Colors.white,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final visibleItems =
        _showUnreadOnly ? _items.where((n) => !n.isRead).toList() : _items;

    return Scaffold(
      backgroundColor: const Color(0xff070B1A),
      body: Stack(
        children: [
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Color(0xff070B1A),
                  Color(0xff120E2A),
                  Color(0xff1D1033),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
            ),
          ),

          Positioned(
            top: -80,
            left: -50,
            child: Container(
              width: 220,
              height: 220,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xff7C3AED).withOpacity(.22),
              ),
            ),
          ),

          Positioned(
            top: 120,
            right: -60,
            child: Container(
              width: 180,
              height: 180,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xffEC4899).withOpacity(.16),
              ),
            ),
          ),

          SafeArea(
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Row(
                    children: [
                      Container(
                      
                        child: IconButton(
                          onPressed: () {
                            if (Navigator.canPop(context)) {
                              Navigator.pop(context);
                            }
                          },
                          icon: const Icon(
                            Icons.arrow_back_ios_new_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                      
                        child: Image.asset(
                          'assets/images/jinn-tv-logo.png',
                          height: 40,
                          fit: BoxFit.contain,
                          errorBuilder: (context, error, stackTrace) {
                            return const Icon(
                              Icons.ondemand_video_rounded,
                              color: Colors.white,
                              size: 22,
                            );
                          },
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          "Notifications",
                          textAlign: TextAlign.start,
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 15,
                          ),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 8,
                        ),
                   
                        child: _badge(_unread),
                      ),
                    ],
                  ),
                ),

                Expanded(
                  child: _loading
                      ? const Center(
                          child: CircularProgressIndicator(
                            color: Color(0xffEC4899),
                          ),
                        )
                      : _error != null
                          ? _EmptyState(
                              title: _error!,
                              subtitle: "Pull to refresh",
                              onRetry: _fetchFirst,
                            )
                          : RefreshIndicator(
                              color: const Color(0xffEC4899),
                              onRefresh: _fetchFirst,
                              child: ListView.builder(
                                controller: _scroll,
                                physics: const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.fromLTRB(12, 6, 12, 20),
                                itemCount: visibleItems.length + 2,
                                itemBuilder: (context, i) {
                                  if (i == 0) {
                                    return _HeaderFilterBar(
                                      totalCount: _items.length,
                                      unreadCount: _unread,
                                      showUnreadOnly: _showUnreadOnly,
                                      onChanged: (showUnread) {
                                        setState(() => _showUnreadOnly = showUnread);
                                      },
                                    );
                                  }

                                  if (i == visibleItems.length + 1) {
                                    if (_loadingMore) {
                                      return const Padding(
                                        padding: EdgeInsets.symmetric(vertical: 18),
                                        child: Center(
                                          child: CircularProgressIndicator(
                                            color: Color(0xffEC4899),
                                          ),
                                        ),
                                      );
                                    }

                                    if (!_hasMore && _items.isNotEmpty) {
                                      return Padding(
                                        padding: const EdgeInsets.symmetric(vertical: 18),
                                        child: Column(
                                          children: [
                                            Text(
                                              visibleItems.isEmpty
                                                  ? "No more ${_showUnreadOnly ? "unread" : "notifications"}"
                                                  : "You're all caught up",
                                              style: const TextStyle(
                                                color: Colors.white70,
                                              ),
                                            ),
                                          ],
                                        ),
                                      );
                                    }

                                    return const SizedBox(height: 10);
                                  }

                                  if (visibleItems.isEmpty) {
                                    return Padding(
                                      padding: const EdgeInsets.only(top: 48),
                                      child: _EmptyState(
                                        title: _showUnreadOnly
                                            ? "No unread notifications"
                                            : "No notifications yet",
                                        subtitle: _showUnreadOnly
                                            ? "You're up to date."
                                            : "We'll let you know when there’s something new.",
                                        onRetry: _fetchFirst,
                                      ),
                                    );
                                  }

                                  final item = visibleItems[i - 1];
                                  return _NotifTile(
                                    item: item,
                                    card: const Color(0xFF111827),
                                    muted: Colors.white70,
                                    onTap: () => _onTap(item),
                                  );
                                },
                              ),
                            ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------- Models ----------------

class NotifItem {
  final int notificationId;
  final String title;
  final String body;
  final String redirect;
  final String createdAt;
  final String status;
  final bool isRead;

  NotifItem({
    required this.notificationId,
    required this.title,
    required this.body,
    required this.redirect,
    required this.createdAt,
    required this.status,
    required this.isRead,
  });

  factory NotifItem.fromJson(Map<String, dynamic> m) {
    final status = (m["status"] ?? "").toString();
    final isRead = (m["is_read"] == 1) || status == "opened";

    return NotifItem(
      notificationId: int.tryParse(m["notification_id"].toString()) ?? 0,
      title: (m["title"] ?? "").toString(),
      body: (m["body"] ?? "").toString(),
      redirect: (m["redirect"] ?? "").toString(),
      createdAt: (m["created_at"] ?? "").toString(),
      status: status,
      isRead: isRead,
    );
  }

  NotifItem copyWith({String? status, bool? isRead}) {
    return NotifItem(
      notificationId: notificationId,
      title: title,
      body: body,
      redirect: redirect,
      createdAt: createdAt,
      status: status ?? this.status,
      isRead: isRead ?? this.isRead,
    );
  }
}

// ---------------- UI ----------------

class _NotifTile extends StatelessWidget {
  final NotifItem item;
  final Color card;
  final Color muted;
  final VoidCallback onTap;

  const _NotifTile({
    required this.item,
    required this.card,
    required this.muted,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isUnread = !item.isRead;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOut,
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        gradient: isUnread
            ? const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF1E293B),
                  Color(0xFF0F172A),
                ],
              )
            : null,
        color: isUnread ? null : card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isUnread
              ? Colors.deepPurpleAccent.withOpacity(0.5)
              : Colors.white10,
          width: isUnread ? 1.2 : 1,
        ),
        boxShadow: isUnread
            ? [
                BoxShadow(
                  color: Colors.black.withOpacity(0.35),
                  blurRadius: 18,
                  offset: const Offset(0, 8),
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withOpacity(0.22),
                  blurRadius: 14,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _AvatarDot(unread: isUnread),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title.isEmpty ? "JINNTV" : item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight:
                                  isUnread ? FontWeight.w900 : FontWeight.w700,
                              fontSize: 15.5,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _timeAgo(item.createdAt),
                          style: TextStyle(
                            color: muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      item.body,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: muted,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _StatusPill(status: item.status),
                        const SizedBox(width: 8),
                        if (isUnread)
                          const Text(
                            "NEW",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        const Spacer(),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 20,
                          color: muted,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AvatarDot extends StatelessWidget {
  final bool unread;
  const _AvatarDot({required this.unread});

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white10,
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Icon(
            Icons.notifications_rounded,
            color: Colors.white70,
          ),
        ),
        if (unread)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              width: 12,
              height: 12,
              decoration: BoxDecoration(
                color: Colors.redAccent,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFF0B0F14), width: 2),
              ),
            ),
          ),
      ],
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String status;
  const _StatusPill({required this.status});

  @override
  Widget build(BuildContext context) {
    String text = status.trim().isEmpty ? "sent" : status;
    text = text.toLowerCase();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: Colors.white10,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.3,
        ),
      ),
    );
  }
}

class _HeaderFilterBar extends StatelessWidget {
  final int totalCount;
  final int unreadCount;
  final bool showUnreadOnly;
  final ValueChanged<bool> onChanged;

  const _HeaderFilterBar({
    required this.totalCount,
    required this.unreadCount,
    required this.showUnreadOnly,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final hasUnread = unreadCount > 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(.05),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withOpacity(.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  hasUnread
                      ? "You have $unreadCount unread"
                      : "You're all caught up",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              _FilterChipButton(
                label: "All",
                count: totalCount,
                isSelected: !showUnreadOnly,
                onTap: () => onChanged(false),
              ),
              const SizedBox(width: 8),
              _FilterChipButton(
                label: "Unread",
                count: unreadCount,
                isSelected: showUnreadOnly,
                onTap: hasUnread ? () => onChanged(true) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _FilterChipButton extends StatelessWidget {
  final String label;
  final int count;
  final bool isSelected;
  final VoidCallback? onTap;

  const _FilterChipButton({
    required this.label,
    required this.count,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final bg = isSelected ? Colors.white : const Color(0xFF111827);
    final txt = isSelected ? Colors.black : Colors.white;

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(999),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: enabled ? bg : const Color(0xFF050816),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: isSelected ? Colors.transparent : Colors.white12,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              label,
              style: TextStyle(
                color: enabled ? txt : Colors.white38,
                fontWeight: FontWeight.w800,
                fontSize: 12.5,
              ),
            ),
            const SizedBox(width: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: enabled
                    ? (isSelected ? Colors.black : Colors.white12)
                    : Colors.white10,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                count > 99 ? "99+" : "$count",
                style: TextStyle(
                  color: enabled
                      ? (isSelected ? Colors.white : Colors.white70)
                      : Colors.white38,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final Future<void> Function() onRetry;

  const _EmptyState({
    required this.title,
    required this.subtitle,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 70),
        const Icon(Icons.notifications_off, size: 48, color: Colors.white54),
        const SizedBox(height: 14),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        Text(
          subtitle,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white70),
        ),
        const SizedBox(height: 18),
        Center(
          child: OutlinedButton(
            onPressed: () => onRetry(),
            child: const Text("Retry"),
          ),
        ),
      ],
    );
  }
}

String _timeAgo(String createdAt) {
  DateTime? dt;
  try {
    dt = DateTime.tryParse(createdAt.replaceFirst(' ', 'T'));
  } catch (_) {}

  if (dt == null) return createdAt;

  final now = DateTime.now();
  final diff = now.difference(dt);

  if (diff.inSeconds < 60) return "${diff.inSeconds}s";
  if (diff.inMinutes < 60) return "${diff.inMinutes}m";
  if (diff.inHours < 24) return "${diff.inHours}h";
  if (diff.inDays < 7) return "${diff.inDays}d";

  final weeks = (diff.inDays / 7).floor();
  if (weeks < 5) return "${weeks}w";

  final months = (diff.inDays / 30).floor();
  if (months < 12) return "${months}mo";

  final years = (diff.inDays / 365).floor();
  return "${years}y";
}