import 'package:first_test_app/l10n/app_localizations.dart';
import 'package:first_test_app/screens/home_view.dart';
import 'package:first_test_app/services/notification_service.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _policy = 'https://sites.google.com/view/retrotodo-privacy/ana-sayfa';
const _privacy = MethodChannel('retro_todo/privacy');
const _notifications = MethodChannel(
  'dexterous.com/flutter/local_notifications',
);

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  final calls = <MethodCall>[];

  setUp(() async {
    calls.clear();
    messenger.setMockMethodCallHandler(_notifications, (call) async {
      calls.add(call);
      return call.method == 'zonedSchedule' ? null : true;
    });
    await NotificationService().init();
    calls.clear();
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(_privacy, null);
    messenger.setMockMethodCallHandler(_notifications, null);
  });

  Future<void> start(
    WidgetTester tester, {
    String language = 'en',
    ValueChanged<int>? onXp,
    Size size = const Size(768, 1024),
  }) async {
    tester.view
      ..physicalSize = size
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: HomeView(
            tasks: const [],
            userName: 'Test',
            userAvatar: 'Icon1',
            userXp: 0,
            allAvatarXps: const {},
            streakCount: 0,
            isStreakActive: false,
            onLanguageChanged: (_) async => true,
            onUserPrefsChanged: (_, _) {},
            onUserXpGained: onXp ?? (_) {},
            onTaskToggled: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> tapIcon(WidgetTester tester, IconData icon) async {
    await tester.ensureVisible(find.byIcon(icon));
    await tester.tap(find.byIcon(icon));
    await tester.pumpAndSettle();
  }

  for (final language in ['tr', 'en']) {
    testWidgets('$language privacy link opens exact URL from iPad settings', (
      tester,
    ) async {
      MethodCall? opened;
      messenger.setMockMethodCallHandler(_privacy, (call) async {
        opened = call;
        return true;
      });
      await start(
        tester,
        language: language,
        size: language == 'tr' ? const Size(768, 1024) : const Size(1024, 768),
      );
      await tapIcon(tester, Icons.settings);
      final link = find.text(
        language == 'tr' ? 'Gizlilik Politikası' : 'Privacy Policy',
      );
      await tester.ensureVisible(link);
      await tester.tap(link);
      await tester.pumpAndSettle();
      expect(opened?.method, 'openPolicy');
      expect(opened?.arguments, _policy);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }

  testWidgets('privacy failure leaves a selectable policy URL', (tester) async {
    messenger.setMockMethodCallHandler(
      _privacy,
      (_) async => throw PlatformException(code: 'browser_unavailable'),
    );
    await start(tester);
    await tapIcon(tester, Icons.settings);
    await tester.tap(find.text('Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(SelectableText, _policy), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('start, pause, resume and reset retain notification behavior', (
    tester,
  ) async {
    final rewards = <int>[];
    await start(tester, onXp: rewards.add);
    await tapIcon(tester, Icons.play_arrow);
    expect(calls.where((c) => c.method == 'zonedSchedule'), hasLength(1));
    await tapIcon(tester, Icons.pause);
    expect(calls.where((c) => c.method == 'cancel'), hasLength(1));
    await tapIcon(tester, Icons.play_arrow);
    expect(calls.where((c) => c.method == 'zonedSchedule'), hasLength(2));
    await tapIcon(tester, Icons.stop);
    expect(calls.where((c) => c.method == 'cancel'), hasLength(2));
    expect(find.text('10:00'), findsOneWidget);
    expect(rewards, isEmpty);
    await tester.pumpWidget(const SizedBox.shrink());
  });

  testWidgets('expired background session emits completion once on resume', (
    tester,
  ) async {
    final rewards = <int>[];
    await start(tester, onXp: rewards.add);
    await tapIcon(tester, Icons.timer);
    tester
        .widget<CupertinoTimerPicker>(find.byType(CupertinoTimerPicker))
        .onTimerDurationChanged(const Duration(seconds: 10));
    await tester.tap(find.text('Set'));
    await tester.pumpAndSettle();
    // Schedule in real time too: the notification plugin validates with clock.now,
    // whereas timezone and the app use DateTime.now.
    await tester.ensureVisible(find.byIcon(Icons.play_arrow));
    await tester.runAsync(() => tester.tap(find.byIcon(Icons.play_arrow)));
    await tester.pump();
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    // DateTime.now is wall time, so advance real time without pumping timer ticks.
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 10200)),
    );
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    expect(find.text('00:00'), findsOneWidget);
    // A sub-minute session awards zero XP, but completion must still fire once.
    expect(rewards, [0]);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump(const Duration(seconds: 2));
    await tapIcon(tester, Icons.play_arrow);
    expect(rewards, [0]);
    expect(calls.where((c) => c.method == 'zonedSchedule'), hasLength(1));
    await tester.pumpWidget(const SizedBox.shrink());
  });
}
