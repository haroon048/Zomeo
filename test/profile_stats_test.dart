import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:zomeo/providers/app_state.dart';
import 'package:zomeo/services/profile_stats_service.dart';
import 'package:zomeo/views/profile/follows_screen.dart';

void main() {
  group('gift aggregate', () {
    final docs = <Map<String, dynamic>>[
      {
        'senderUid': 'me',
        'senderName': 'Haroon',
        'recipientUid': 'a',
        'recipientName': 'Ali',
        'totalCoins': 500,
        'createdAt': DateTime(2026, 12, 1),
      },
      {
        'senderUid': 'me',
        'senderName': 'Haroon',
        'recipientUid': 'a',
        'recipientName': 'Ali',
        'totalCoins': 300,
        'createdAt': DateTime(2026, 12, 10),
      },
      {
        'senderUid': 'me',
        'senderName': 'Haroon',
        'recipientUid': 'b',
        'recipientName': 'Bilal',
        'totalCoins': 1000,
        'createdAt': DateTime(2026, 12, 5),
      },
      {
        'senderUid': 'c',
        'senderName': 'Chand',
        'recipientUid': 'me',
        'recipientName': 'Haroon',
        'totalCoins': 200,
        'createdAt': DateTime(2026, 12, 3),
      },
      {
        'senderUid': 'x',
        'senderName': 'X',
        'recipientUid': 'y',
        'recipientName': 'Y',
        'totalCoins': 9999,
      },
    ];

    test('sent aggregates per recipient sorted by coins', () {
      final sent = ProfileStatsService.aggregateGiftTransactions(
        docs,
        myUid: 'me',
        sent: true,
      );
      expect(sent.length, 2);
      expect(sent.first.uid, 'b');
      expect(sent.first.totalCoins, 1000);
      expect(sent.last.uid, 'a');
      expect(sent.last.totalCoins, 800);
      expect(sent.last.giftCount, 2);
      expect(sent.last.lastAt, DateTime(2026, 12, 10));
    });

    test('received aggregates per sender', () {
      final received = ProfileStatsService.aggregateGiftTransactions(
        docs,
        myUid: 'me',
        sent: false,
      );
      expect(received.length, 1);
      expect(received.single.uid, 'c');
      expect(received.single.totalCoins, 200);
    });
  });

  testWidgets('stats screen tabs and search render', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AppState(),
        child: const MaterialApp(home: ProfileStatsScreen(initialTab: 'Sent')),
      ),
    );
    await tester.pump();
    expect(find.text('Sent'), findsWidgets);
    expect(find.text('Follow'), findsOneWidget);
    expect(find.text('Fans'), findsOneWidget);
    expect(find.text('Received'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'ali');
    await tester.pump();
    expect(find.text('ali'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('fans rows use profile tags with LV heart and gender', () {
    final source = File(
      'lib/views/profile/follows_screen.dart',
    ).readAsStringSync();
    expect(source, contains('ProfileTags('));
    // Live wallet levels, placeholder until both are ready:
    // never a guessed LV 0 / heart 0 row.
    expect(source, contains('LiveWalletLevels('));
    expect(source, contains('level: senderLevel ?? 0'));
    expect(source, contains('charm: receiverLevel ?? 0'));
    expect(source, contains('levelsReady: levelsReady'));
    expect(source, contains('label: profile.gender.trim()'));
    expect(source, isNot(contains('else if ((profile?.gender')));
    expect(source, contains('earnedMedals: !levelsReady'));
    expect(source, contains('state.earnedMedalsForWallet('));
    expect(source, contains('tags: ['));
  });
}
