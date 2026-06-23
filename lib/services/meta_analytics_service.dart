// lib/services/meta_analytics_service.dart
//
// Meta (Facebook) App Events — central service for JinnTV.
//
// ⚠️  Before going live:
//   1. Replace YOUR_APP_ID in android/app/src/main/res/values/strings.xml
//   2. Replace YOUR_APP_ID in ios/Runner/Info.plist
//   Then run: flutter pub get
//
// Events tracked:
//   • Login          — user logs in (email / Google / Apple)
//   • CompleteRegistration — new signup
//   • ViewContent    — video opened
//   • Search         — search query submitted
//   • Share          — content shared
//   • Contact        — Support / Contact Us page opened

import 'dart:io';
import 'package:facebook_app_events/facebook_app_events.dart';
import 'package:flutter/foundation.dart';

class MetaAnalytics {
  MetaAnalytics._();

  static final FacebookAppEvents _fb = FacebookAppEvents();

  // Mobile-only guard — Facebook SDK only works on Android & iOS
  static bool get _isMobile =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  // ── Initialise (call once from main()) ────────────────────────────────────
  static Future<void> init() async {
    if (!_isMobile) return;
    debugPrint('[Meta] init() started on ${Platform.isIOS ? "iOS" : "Android"}');
    try {
      await _fb.setAdvertiserTracking(enabled: true);
      debugPrint('[Meta] setAdvertiserTracking done');
    } catch (e) {
      debugPrint('[Meta] setAdvertiserTracking error: $e');
    }
    try {
      await _fb.logEvent(name: 'app_open');
      debugPrint('[Meta] app_open event logged');
    } catch (e) {
      debugPrint('[Meta] logEvent error: $e');
    }
    try {
      await _fb.flush();
      debugPrint('[Meta] flush done ✅');
    } catch (e) {
      debugPrint('[Meta] flush error: $e');
    }
  }

  // ── Auth events ───────────────────────────────────────────────────────────

  /// Call after any successful login (email / Google / Apple).
  /// [method] = 'email' | 'google' | 'apple'
  static Future<void> logLogin({String method = 'email'}) async {
    if (!_isMobile) return;
    try {
      await _fb.logEvent(
        name: 'fb_mobile_login',
        parameters: {'login_method': method},
      );
    } catch (e) {
      debugPrint('[Meta] logLogin error: $e');
    }
  }

  /// Call after successful signup / registration.
  /// [method] = 'email' | 'google' | 'apple'
  static Future<void> logSignUp({String method = 'email'}) async {
    if (!_isMobile) return;
    try {
      await _fb.logEvent(
        name: 'fb_mobile_complete_registration',
        parameters: {'registration_method': method},
      );
    } catch (e) {
      debugPrint('[Meta] logSignUp error: $e');
    }
  }

  // ── Content events ────────────────────────────────────────────────────────

  /// Call when a video starts playing.
  /// [videoId]    — numeric video ID
  /// [videoTitle] — human-readable title
  /// [contentType]— 'video' (default), 'show', 'episode', etc.
  static Future<void> logVideoView({
    required int videoId,
    required String videoTitle,
    String contentType = 'video',
  }) async {
    if (!_isMobile) return;
    try {
      await _fb.logViewContent(
        id: videoId.toString(),
        type: contentType,
        currency: 'USD',
        price: 0,
      );
      // Also log custom event with title for richer reporting
      await _fb.logEvent(
        name: 'video_play',
        parameters: {
          'video_id': videoId.toString(),
          'video_title': videoTitle,
          'content_type': contentType,
        },
      );
    } catch (e) {
      debugPrint('[Meta] logVideoView error: $e');
    }
  }

  /// Call when a search query is submitted.
  static Future<void> logSearch({required String query}) async {
    if (!_isMobile) return;
    try {
      await _fb.logEvent(
        name: 'fb_mobile_search',
        parameters: {'search_string': query},
      );
    } catch (e) {
      debugPrint('[Meta] logSearch error: $e');
    }
  }

  /// Call when the share button is tapped.
  /// [contentId]   — video ID or URL being shared
  /// [contentType] — 'video' | 'link'
  static Future<void> logShare({
    required String contentId,
    String contentType = 'video',
  }) async {
    if (!_isMobile) return;
    try {
      await _fb.logEvent(
        name: 'fb_mobile_share',
        parameters: {
          'content_id': contentId,
          'content_type': contentType,
        },
      );
    } catch (e) {
      debugPrint('[Meta] logShare error: $e');
    }
  }

  /// Call when Support Us / Contact Us page is opened.
  static Future<void> logContact() async {
    if (!_isMobile) return;
    try {
      await _fb.logEvent(name: 'Contact');
    } catch (e) {
      debugPrint('[Meta] logContact error: $e');
    }
  }

  /// Call when a video is saved to playlist (Add to Wishlist).
  static Future<void> logAddToWishlist({
    required String contentId,
    String contentName = '',
  }) async {
    if (!_isMobile) return;
    try {
      await _fb.logAddToWishlist(
        id: contentId,
        type: 'video',
        currency: 'USD',
        price: 0,
      );
    } catch (e) {
      debugPrint('[Meta] logAddToWishlist error: $e');
    }
  }

  /// Generic custom event — use for anything not covered above.
  static Future<void> logCustom(
    String eventName, {
    Map<String, dynamic>? parameters,
  }) async {
    if (!_isMobile) return;
    try {
      await _fb.logEvent(name: eventName, parameters: parameters);
    } catch (e) {
      debugPrint('[Meta] logCustom($eventName) error: $e');
    }
  }
}
