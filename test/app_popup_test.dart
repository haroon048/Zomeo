import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/widgets/app_popup.dart';

void main() {
  test('detectType classifies error, warning, success and info', () {
    expect(
      AppPopup.detectType('Transfer failed. Please try again.'),
      AppPopupType.error,
    );
    expect(
      AppPopup.detectType(
        'Daily free limit is finished for today. Please try again after '
        'the limit resets.',
      ),
      AppPopupType.error,
    );
    expect(
      AppPopup.detectType('Please write your feedback first.'),
      AppPopupType.warning,
    );
    expect(AppPopup.detectType('Profile updated'), AppPopupType.success);
    expect(AppPopup.detectType('Room link copied'), AppPopupType.success);
    expect(AppPopup.detectType('Muted'), AppPopupType.info);
  });

  testWidgets('popup shows title, message and close button, then queues',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Column(
              children: [
                ElevatedButton(
                  onPressed: () =>
                      AppPopup.success(context, 'Profile updated'),
                  child: const Text('one'),
                ),
                ElevatedButton(
                  onPressed: () =>
                      AppPopup.error(context, 'Gift could not be sent.'),
                  child: const Text('two'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('one'));
    await tester.tap(find.text('two'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Success'), findsOneWidget);
    expect(find.text('Profile updated'), findsOneWidget);
    expect(find.byTooltip('Close'), findsOneWidget);
    // Second popup waits in the queue instead of stacking.
    expect(find.text('Gift could not be sent.'), findsNothing);

    await tester.tap(find.byTooltip('Close'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('Gift could not be sent.'), findsOneWidget);

    // Auto-dismiss after its duration.
    await tester.pump(const Duration(seconds: 6));
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.text('Gift could not be sent.'), findsNothing);
  });

  testWidgets('confirm popup returns the tapped choice', (tester) async {
    bool? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                result = await AppPopup.confirm(
                  context,
                  title: 'Log out?',
                  message: 'You can sign in again any time.',
                  confirmLabel: 'Log out',
                );
              },
              child: const Text('ask'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('ask'));
    await tester.pumpAndSettle();
    expect(find.text('Log out?'), findsOneWidget);
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });
}
