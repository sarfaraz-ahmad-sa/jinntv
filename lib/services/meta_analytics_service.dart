// lib/services/meta_analytics_service.dart
//
// Meta (Facebook) App Events — temporarily disabled due to iOS build errors.
// Will be re-enabled after Facebook SDK compatibility is resolved.
//
// This is a stub implementation that logs to console but does nothing.

import 'dart:io';
import 'package:flutter/foundation.dart';

class MetaAnalytics {
  MetaAnalytics._();

  // Mobile-only guard — Facebook SDK only works on Android & iOS
  static bool get _isMobile =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  // ── Initialise (call once from main()) ────────────────────────────────────
  static Future<void> init() async {
    debugPrint('[Meta] init disabled (Facebook SDK build issues)');
    return;
  }

  // ── Auth events ───────────────────────────────────────────────────────────

  /// Call after any successful login (email / Google / Apple).
  /// [method] = 'email' | 'google' | 'apple'
  static Future<void> logLogin({String method = 'email'}) async {
    debugPrint('[Meta] logLogin (disabled)');
  }

  /// Call after successful signup / registration.
  /// [method] = 'email' | 'google' | 'apple'
  static Future<void> logSignUp({String method = 'email'}) async {
    debugPrint('[Meta] logSignUp (disabled)');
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
    debugPrint('[Meta] logVideoView (disabled)');
  }

  /// Call when a search query is submitted.
  static Future<void> logSearch({required String query}) async {
    debugPrint('[Meta] logSearch (disabled)');
  }

  /// Call when the share button is tapped.
  /// [contentId]   — video ID or URL being shared
  /// [contentType] — 'video' | 'link'
  static Future<void> logShare({
    required String contentId,
    String contentType = 'video',
  }) async {
    debugPrint('[Meta] logShare (disabled)');
  }

  /// Call when Support Us / Contact Us page is opened.
  static Future<void> logContact() async {
    debugPrint('[Meta] logContact (disabled)');
  }

  /// Call when a video is saved to playlist (Add to Wishlist).
  static Future<void> logAddToWishlist({
    required String contentId,
    String contentName = '',
  }) async {
    debugPrint('[Meta] logAddToWishlist (disabled)');
  }

  /// Generic custom event — use for anything not covered above.
  static Future<void> logCustom(
    String eventName, {
    Map<String, dynamic>? parameters,
  }) async {
    debugPrint('[Meta] logCustom (disabled)');
  }
}