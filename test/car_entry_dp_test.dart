import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/widgets/car_entry_effect.dart';
import 'package:zomeo/widgets/entry_effect.dart';

void main() {
  test('equipped car is a real vehicle, stale entry ids are not video', () {
    expect(CarEntryEffect.hasVehicle('cp-swan'), isTrue);
    expect(EntryEffectOverlay.isVideoEntry('old-entry-id'), isFalse);
    expect(EntryEffectOverlay.isVideoEntry(''), isFalse);
  });

  test('room overlay checks car before video/VIP entry', () {
    final room = File('lib/views/room/room_screen.dart').readAsStringSync();
    final carAt = room.indexOf('if (CarEntryEffect.hasVehicle');
    final videoAt = room.indexOf('else if (EntryEffectOverlay.isVideoEntry');
    expect(carAt, greaterThan(0));
    expect(videoAt, greaterThan(carAt));
    // No duplicate tier badge by seat/chat/profile names: the
    // frame banner already reads VIP/SVIP.
    expect(room, isNot(contains('VipBadge(')));
    expect(room, isNot(contains('SvipBadge(')));
  });

  testWidgets('car entry overlay shows moving car and name', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CarEntryEffect(
            vehicleId: 'cp-swan',
            name: 'Haroon',
            onDone: () {},
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 1600));
    expect(find.text('Haroon arrived in Platinum Swan'), findsOneWidget);
    expect(find.byType(Image), findsWidgets);
  });
}
