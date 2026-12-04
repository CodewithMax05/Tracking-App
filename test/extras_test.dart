import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/data/aggregator.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/usage/insights.dart';
import 'package:tracking_app/usage/session_builder.dart';
import 'package:tracking_app/util/categories.dart';
import 'package:usage_collector/usage_collector.dart';

DateTime t(int h, [int m = 0, int s = 0]) => DateTime(2026, 12, 4, h, m, s);

UsageEvent ev(String pkg, int type, DateTime time) =>
    UsageEvent(package: pkg, className: 'Main', type: type, time: time);

Session active(String pkg, DateTime from, DateTime to) =>
    Session(pkg, from, to, SessionType.active);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('Reaktionszeit: erste Nachricht bis zum Öffnen, offen = keine Reaktion', () {
    final opens = [TimeSpan(t(10, 5), t(10, 10)), TimeSpan(t(12), t(12, 1))];
    final (total, count) = reactionsOf([
      t(10), // 5 min bis zum Öffnen um 10:05
      t(10, 2), // vor demselben Öffnen: zählt nicht extra
      t(10, 7), // App war gerade offen
      t(10, 30), // erst 12:00 geöffnet: > 60 min, keine Reaktion
    ], opens);
    expect(count, 1);
    expect(total, const Duration(minutes: 5));
  });

  test('Scroll-Marathons: ab 20 min am Stück, kurze Lücken verbinden', () {
    bool scroll(String p) => p == 'insta' || p == 'tiktok';
    final r = scrollMarathons([
      // 15 min + 10 s Lücke + 10 min = ein Marathon von 25 min 10 s
      active('insta', t(9), t(9, 15)),
      active('insta', t(9, 15, 10), t(9, 25, 10)),
      // 19 min: knapp kein Marathon
      active('tiktok', t(13), t(13, 19)),
      // 40 min am Stück
      active('tiktok', t(20), t(20, 40)),
      // keine Scroll-App
      active('chrome', t(15), t(16)),
    ], scroll);
    expect(r.count, 2);
    expect(r.longest, const Duration(minutes: 40));
    expect(r.longestPkg, 'tiktok');
    expect(r.perApp, {'insta': 1, 'tiktok': 1});

    expect(isScrollApp('com.instagram.android', AppCategory.social), isTrue);
    expect(isScrollApp('com.zhiliaoapp.musically', AppCategory.video), isTrue, reason: 'TikTok');
    expect(isScrollApp('com.google.android.youtube', AppCategory.video), isFalse);
  });

  test('Aggregator speichert Wiedergaben, Reaktionszeit und Scroll-Marathons pro Tag', () async {
    final db = AppDatabase(NativeDatabase.memory());
    addTearDown(db.close);
    await db.upsertApps({
      'com.instagram.android': const AppInfo(label: 'Instagram'),
      'com.whatsapp': const AppInfo(label: 'WhatsApp'),
      'com.spotify.music': const AppInfo(label: 'Spotify'),
    });
    await db.insertEvents([
      // Instagram 30 min am Stück
      ev('com.instagram.android', UsageEventType.activityResumed, t(9)),
      ev('com.instagram.android', UsageEventType.activityPaused, t(9, 30)),
      // WhatsApp: Nachricht 10:00, geöffnet 10:03
      ev('com.whatsapp', UsageEventType.notificationPosted, t(10)),
      ev('com.whatsapp', UsageEventType.activityResumed, t(10, 3)),
      ev('com.whatsapp', UsageEventType.activityPaused, t(10, 5)),
      // Spotify: zwei Wiedergaben
      ev('com.spotify.music', UsageEventType.mediaPlaying, t(11)),
      ev('com.spotify.music', UsageEventType.mediaStopped, t(11, 10)),
      ev('com.spotify.music', UsageEventType.mediaPlaying, t(12)),
      ev('com.spotify.music', UsageEventType.mediaStopped, t(12, 20)),
    ]);
    await DailyAggregator(db).update(now: t(23));

    final apps = {for (final a in await db.dailyAppStatsOf(20261204)) a.packageName: a};
    expect(apps['com.spotify.music']!.mediaPlays, 2);
    expect(apps['com.whatsapp']!.reactions, 1);
    expect(apps['com.whatsapp']!.reactionMs, const Duration(minutes: 3).inMilliseconds);
    expect(apps['com.instagram.android']!.scrollMarathons, 1);
    final day = (await db.dailyStat(20261204))!;
    expect(day.scrollMarathons, 1);
    expect(day.longestScrollMs, const Duration(minutes: 30).inMilliseconds);
    expect(day.longestScrollPkg, 'com.instagram.android');
  });
}
