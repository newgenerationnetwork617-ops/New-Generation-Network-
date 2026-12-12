import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class InAppNotificationService {
  InAppNotificationService._();

  static final InAppNotificationService instance = InAppNotificationService._();
  static const String soundEnabledKey = 'ngn_notification_sound_enabled';

  final client = Supabase.instance.client;
  final ValueNotifier<int> communityUnread = ValueNotifier<int>(0);
  final ValueNotifier<int> announcementsUnread = ValueNotifier<int>(0);
  bool _started = false;
  DateTime? _lastAlertAt;

  String _now() => DateTime.now().toUtc().toIso8601String();

  Future<void> initialize() async {
    if (_started) return;
    _started = true;
    final prefs = await SharedPreferences.getInstance();
    if (!prefs.containsKey('ngn_community_last_read')) {
      await prefs.setString('ngn_community_last_read', _now());
    }
    if (!prefs.containsKey('ngn_announcements_last_read')) {
      await prefs.setString('ngn_announcements_last_read', _now());
    }

    // A guest session enables safe chat identity without asking for email,
    // password, or a separate registration process.
    if (client.auth.currentUser == null) {
      try {
        await client.auth.signInAnonymously();
      } catch (_) {
        // Keep the rest of the app available if guest sign-in is not enabled.
      }
    }

    await refreshCounts();
    client
        .channel('ngn-in-app-notification-counts')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'community_messages',
          callback: (_) => refreshCommunityCount(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'community_messages',
          callback: (payload) {
            final authorId = payload.newRecord['author_id']?.toString();
            if (authorId != client.auth.currentUser?.id) {
              unawaited(playAlert());
            }
          },
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'announcements',
          callback: (_) => refreshAnnouncementCount(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'announcements',
          callback: (payload) {
            final publishedAt = DateTime.tryParse(
              payload.newRecord['published_at']?.toString() ?? '',
            );
            if (publishedAt == null ||
                !publishedAt.isAfter(DateTime.now())) {
              unawaited(playAlert());
            }
          },
        )
        .subscribe();
  }

  Future<bool> soundEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(soundEnabledKey) ?? true;
  }

  Future<void> setSoundEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(soundEnabledKey, enabled);
  }

  /// Debounces realtime and FCM events so the same update only beeps once.
  Future<void> playAlert() async {
    if (!await soundEnabled()) return;
    final now = DateTime.now();
    final previous = _lastAlertAt;
    if (previous != null &&
        now.difference(previous) < const Duration(seconds: 2)) {
      return;
    }
    _lastAlertAt = now;
    try {
      await SystemSound.play(SystemSoundType.alert);
    } catch (_) {
      // Notification sound is optional and must not affect app use.
    }
  }

  Future<void> refreshCounts() async {
    await Future.wait([refreshCommunityCount(), refreshAnnouncementCount()]);
  }

  Future<void> refreshCommunityCount() async {
    final user = client.auth.currentUser;
    if (user == null) {
      communityUnread.value = 0;
      return;
    }
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastRead = prefs.getString('ngn_community_last_read') ?? _now();
      final rows = await client
          .from('community_messages')
          .select('id')
          .gt('created_at', lastRead)
          .neq('author_id', user.id)
          .limit(501);
      communityUnread.value = rows.length;
    } catch (_) {}
  }

  Future<void> refreshAnnouncementCount() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastRead = prefs.getString('ngn_announcements_last_read') ?? _now();
      final rows = await client
          .from('announcements')
          .select('id')
          .eq('is_archived', false)
          .gt('published_at', lastRead)
          .lte('published_at', _now())
          .limit(501);
      announcementsUnread.value = rows.length;
    } catch (_) {}
  }

  Future<void> markCommunityRead() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ngn_community_last_read', _now());
    communityUnread.value = 0;
  }

  Future<void> markAnnouncementsRead() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('ngn_announcements_last_read', _now());
    announcementsUnread.value = 0;
  }
}
