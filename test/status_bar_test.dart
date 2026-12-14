// The status bar sits on the app's cream surface, so its icons must stay dark.
//
// Flutter picks the icon brightness from the app bar's background colour. An
// app bar theme with a transparent background makes it guess "dark bar" and draw
// white icons on cream, which then nearly disappear. These checks cover the
// derivation once and then every screen that owns an app bar.
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:islamicquiz/core/strings.dart';
import 'package:islamicquiz/features/settings/settings_page.dart';
import 'package:islamicquiz/main.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUpAll(() => SharedPreferences.setMockInitialValues({'arabic_notice_seen': true}));

  testWidgets('home keeps dark status bar icons on the cream surface', (
    t,
  ) async {
    final calls = <MethodCall>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        calls.add(call);
        return null;
      },
    );
    addTearDown(
      () => t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    await t.pumpWidget(const App());
    await t.pumpAndSettle();
    final styles = calls
        .where((c) => c.method == 'SystemChrome.setSystemUIOverlayStyle')
        .map((c) => c.arguments as Map<Object?, Object?>)
        .where((style) => style['statusBarIconBrightness'] != null)
        .toList();
    expect(styles, isNotEmpty, reason: 'no overlay style was set');
    final style = styles.last;
    // Over the platform channel a brightness arrives as its string form.
    expect('${style['statusBarIconBrightness']}', 'Brightness.dark');
    // iOS reads the opposite value for the same meaning.
    expect('${style['statusBarBrightness']}', 'Brightness.light');
  });

  // Pages the hub pushes get their app bar from the hub, so each is wrapped the
  // same way the app wraps it.
  Widget hosted(Widget page) => Scaffold(
    appBar: AppBar(title: Text(S('ar').t('app_name'))),
    body: page,
  );

  final screens = <String, Widget>{
    'settings': const RoidnetSettingsPage(),
    'play': hosted(PlayPage(s: S('ar'))),
    'guide': hosted(GuidePage(s: S('ar'))),
    'daily': hosted(DailyPage(s: S('ar'))),
    'duel': hosted(DuelPage(s: S('ar'))),
  };

  for (final entry in screens.entries) {
    testWidgets('${entry.key} app bar keeps a light surface behind the icons', (
      t,
    ) async {
      await t.pumpWidget(
        MaterialApp(
          theme: quizTheme(arabic: true),
          home: Directionality(
            textDirection: TextDirection.rtl,
            child: entry.value,
          ),
        ),
      );
      await t.pumpAndSettle();
      final theme = Theme.of(t.element(find.byType(Scaffold).first));
      final appBar = t.widget<AppBar>(find.byType(AppBar).first);
      final background =
          appBar.backgroundColor ??
          theme.appBarTheme.backgroundColor ??
          theme.colorScheme.surface;
      expect(
        background.computeLuminance(),
        greaterThan(0.6),
        reason:
            '${entry.key} app bar must stay light so Flutter draws dark '
            'status icons',
      );
      expect(
        appBar.systemOverlayStyle,
        isNull,
        reason: '${entry.key} must not force its own overlay style',
      );
    });
  }

  test('no app bar theme hides the bar colour from Flutter', () {
    final theme = quizTheme(arabic: true);
    expect(
      theme.appBarTheme.backgroundColor,
      isNull,
      reason:
          'a set background makes the icon brightness guess instead of '
          'following the real surface',
    );
    expect(theme.appBarTheme.systemOverlayStyle, isNull);
    expect(theme.colorScheme.surface.computeLuminance(), greaterThan(0.6));
  });
}
