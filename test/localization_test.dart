import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:zomeo/core/app_localization.dart';
import 'package:zomeo/widgets/bottom_nav.dart';

void main() {
  tearDown(() => AppStrings.setLanguage('English'));

  test('urdu arabic turkish english translate core labels', () {
    AppStrings.setLanguage('English');
    expect('Home'.tr, 'Home');
    expect(AppStrings.locale, const Locale('en'));
    expect(AppStrings.isRtl, isFalse);

    AppStrings.setLanguage('Urdu');
    expect('Home'.tr, 'ہوم');
    expect('Settings'.tr, 'سیٹنگز');
    expect('Language'.tr, 'زبان');
    expect(AppStrings.locale, const Locale('ur'));
    expect(AppStrings.textDirection, TextDirection.rtl);

    AppStrings.setLanguage('Arabic');
    expect('Home'.tr, 'الرئيسية');
    expect('Log out'.tr, 'تسجيل الخروج');
    expect(AppStrings.locale, const Locale('ar'));
    expect(AppStrings.isRtl, isTrue);

    AppStrings.setLanguage('Turkish');
    expect('Home'.tr, 'Ana Sayfa');
    expect('Create room'.tr, 'Oda oluştur');
    expect(AppStrings.locale, const Locale('tr'));
    expect(AppStrings.isRtl, isFalse);
  });

  test('unknown language and untranslated string fall back safely', () {
    AppStrings.setLanguage('Urdu');
    expect('Some untranslated label'.tr, 'Some untranslated label');
    AppStrings.setLanguage('Klingon');
    expect(AppStrings.language, 'English');
    expect(AppStrings.nativeName('Urdu'), 'اردو');
    expect(AppStrings.nativeName('Arabic'), 'العربية');
    expect(AppStrings.nativeName('Turkish'), 'Türkçe');
  });

  testWidgets('bottom nav shows urdu labels', (tester) async {
    AppStrings.setLanguage('Urdu');
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          bottomNavigationBar: BottomNav(
            index: 0,
            onTap: (_) {},
            onCreate: () {},
          ),
        ),
      ),
    );
    expect(find.text('ہوم'), findsOneWidget);
    expect(find.text('گیم'), findsOneWidget);
    expect(find.text('پیغام'), findsOneWidget);
    expect(find.text('Home'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
