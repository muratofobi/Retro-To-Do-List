import 'dart:convert';

import 'package:first_test_app/l10n/app_localizations.dart';
import 'package:first_test_app/l10n/default_content.dart';
import 'package:first_test_app/main.dart';
import 'package:first_test_app/models/task_item.dart';
import 'package:first_test_app/services/notification_service.dart';
import 'package:first_test_app/widgets/retro_onboarding.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _notifications = MethodChannel(
  'dexterous.com/flutter/local_notifications',
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  setUp(() {
    messenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (_) async => null,
    );
    messenger.setMockMethodCallHandler(_notifications, (_) async => true);
  });

  tearDown(() {
    messenger.setMockMethodCallHandler(SystemChannels.platform, null);
    messenger.setMockMethodCallHandler(_notifications, null);
  });

  for (final size in [const Size(320, 568), const Size(414, 896)]) {
    testWidgets('language precedes profile setup at ${size.width} pt', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      _setViewport(tester, size);
      await _start(tester);

      expect(find.byType(RetroOnboarding), findsOneWidget);
      expect(find.text('Dil Seçimi'), findsOneWidget);
      expect(find.text('🇹🇷'), findsOneWidget);
      expect(find.text('🇬🇧'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);
      expect(
        tester.widget<ElevatedButton>(find.byType(ElevatedButton)).onPressed,
        isNull,
      );

      final english = size.width > 320;
      final onboardingTitle = english
          ? 'A New Beginning'
          : 'Yeni Bir Başlangıç';
      await _tapText(tester, english ? 'English' : 'Türkçe');
      await _tapText(tester, english ? 'Continue' : 'Devam Et');
      expect(find.byType(RetroOnboarding), findsOneWidget);
      expect(find.text(onboardingTitle), findsOneWidget);
      expect(tester.takeException(), isNull);
      expect(
        (await SharedPreferences.getInstance()).getString('app_language'),
        english ? 'en' : 'tr',
      );

      await _restart(tester);
      expect(find.text(onboardingTitle), findsOneWidget);
      expect(find.byType(ChoiceChip), findsNothing);
    });
  }

  testWidgets('existing profile, live language changes, and saved data', (
    tester,
  ) async {
    final now = DateTime.now();
    final dateKey = DateFormat('yyyy-MM-dd').format(now);
    final tasks = jsonEncode([
      TaskItem(id: '1', title: defaultTaskTitles['1']!, date: now).toJson(),
      TaskItem(id: '2', title: 'Düzenlediğim görev', date: now).toJson(),
      TaskItem(
        id: '1700000000000',
        title: defaultTaskTitles['3']!,
        date: now,
      ).toJson(),
    ]);
    final habits = jsonEncode([
      {'id': '1', 'title': defaultHabitTitles['1']},
      {'id': '2', 'title': 'Kendi rutinim'},
    ]);
    final journal = jsonEncode({
      dateKey: {
        'mood': 4,
        'journal': 'Kendi günlüğüm',
        'habitStatus': {'1': true},
        'savedJournalXp': 0,
      },
    });
    final profile = {
      'user_name': 'Deneme',
      'user_avatar': 'Icon2',
      'xp_Icon2': 42,
      'global_tasks': tasks,
      'global_habits': habits,
      'daily_database': journal,
    };
    SharedPreferences.setMockInitialValues(profile);
    _setViewport(tester, const Size(414, 896));
    await _start(tester);
    expect(find.text('Selam, Deneme!'), findsOneWidget);
    expect(find.byType(RetroOnboarding), findsNothing);
    await tester.tap(find.byIcon(Icons.settings));
    await tester.pumpAndSettle();

    await _tapText(tester, 'English');
    expect(find.text('⚙️ Settings'), findsOneWidget);
    expect(find.text('Hi, Deneme!'), findsOneWidget);
    await _tapText(tester, 'Türkçe');
    expect(find.text('⚙️ Ayarlar'), findsOneWidget);
    expect(find.text('Selam, Deneme!'), findsOneWidget);
    await _tapText(tester, 'English');
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    await _tapNav(tester, 'Tasks');
    expect(find.text('Rate us on Google Play'), findsOneWidget);
    expect(find.text('Düzenlediğim görev'), findsOneWidget);
    expect(find.text(defaultTaskTitles['3']!), findsOneWidget);

    await _tapNav(tester, 'Journal');
    expect(find.text('I worked toward my goals'), findsOneWidget);
    expect(find.text('Kendi rutinim'), findsOneWidget);
    expect(find.text('Kendi günlüğüm'), findsOneWidget);
    expect(tester.widget<Checkbox>(find.byType(Checkbox).first).value, isTrue);
    expect(find.text('Calm'), findsOneWidget);

    final prefs = await SharedPreferences.getInstance();
    for (final entry in profile.entries) {
      expect(prefs.get(entry.key), entry.value, reason: entry.key);
    }
    expect(prefs.getString('app_language'), 'en');

    await _restart(tester);
    expect(find.text('Hi, Deneme!'), findsOneWidget);
    await _tapNav(tester, 'Tasks');
    expect(find.text('Düzenlediğim görev'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final locale in [const Locale('tr'), const Locale('en')]) {
    testWidgets(
      'localized date picker and narrow layout in ${locale.languageCode}',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'user_name': 'Deneme',
          'app_language': locale.languageCode,
        });
        _setViewport(tester, const Size(360, 700), textScale: 1.4);
        await _start(tester);
        final l10n = lookupAppLocalizations(locale);
        await tester.tap(find.byIcon(Icons.settings));
        await tester.pumpAndSettle();
        await tester.showKeyboard(find.byType(TextField));
        tester.view.viewInsets = const FakeViewPadding(bottom: 300);
        await tester.pumpAndSettle();
        expect(find.text(l10n.language), findsOneWidget);
        expect(tester.takeException(), isNull);
        // Dismiss the sheet even when its header is scrolled above the keyboard.
        await tester.binding.handlePopRoute();
        tester.view.resetViewInsets();
        await tester.pumpAndSettle();
        await _tapNav(tester, l10n.tasks);
        final taskView = tester.element(find.text(l10n.allTasks));
        expect(Localizations.localeOf(taskView), locale);
        expect(CupertinoLocalizations.of(taskView), isNotNull);
        await tester.tap(find.byIcon(Icons.add_circle));
        await tester.pumpAndSettle();
        await _tapText(tester, l10n.selectDate);
        final picker = find.byType(DatePickerDialog);
        expect(picker, findsOneWidget);
        final material = MaterialLocalizations.of(tester.element(picker));
        expect(find.text(material.cancelButtonLabel), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }

  testWidgets('default task dates can change without replacing its title', (
    tester,
  ) async {
    final defaultTitle = defaultTaskTitles['2']!;
    final task = TaskItem(id: '2', title: defaultTitle, date: DateTime.now());
    SharedPreferences.setMockInitialValues({
      'user_name': 'Deneme',
      'app_language': 'en',
      'global_tasks': jsonEncode([task.toJson()]),
    });
    _setViewport(tester, const Size(414, 896));
    await _start(tester);
    await _tapNav(tester, 'Tasks');

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(find.byType(TextField)).controller!.text,
      'Focus using our timer',
    );
    await _tapText(tester, 'Select Date');
    final picker = find.byType(DatePickerDialog);
    final material = MaterialLocalizations.of(tester.element(picker));
    await tester.tap(find.byTooltip(material.nextMonthTooltip));
    await tester.pumpAndSettle();
    await _tapText(tester, '15');
    await _tapText(tester, material.okButtonLabel);
    await _tapText(tester, 'Save');
    final prefs = await SharedPreferences.getInstance();
    final original =
        (jsonDecode(prefs.getString('global_tasks')!) as List).single
            as Map<String, dynamic>;
    expect(original['title'], defaultTitle);
    expect(original['date'], isNot(task.date.toIso8601String()));
    expect(original['hasCustomTitle'], isNull);

    await tester.tap(find.byIcon(Icons.edit));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), defaultTitle);
    await _tapText(tester, 'Save');
    expect(find.text(defaultTitle), findsOneWidget);
    await _restart(tester);
    await _tapNav(tester, 'Tasks');
    expect(find.text(defaultTitle), findsOneWidget);
  });

  test(
    'timer schedules its message and channel in the selected language',
    () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final scheduled = <Map<dynamic, dynamic>>[];
      messenger.setMockMethodCallHandler(_notifications, (call) async {
        if (call.method == 'zonedSchedule') {
          scheduled.add(call.arguments as Map<dynamic, dynamic>);
          return null;
        }
        return true;
      });
      final service = NotificationService();
      await service.init();
      await service.scheduleTimerNotification(
        30,
        lookupAppLocalizations(const Locale('tr')),
      );
      await service.scheduleTimerNotification(
        30,
        lookupAppLocalizations(const Locale('en')),
      );
      expect(scheduled.map((item) => item['title']), [
        'Süre Doldu!',
        'Time’s Up!',
      ]);
      expect(scheduled.map((item) => item['body']), [
        'Odaklanma seansın başarıyla tamamlandı.',
        'You completed your focus session.',
      ]);
      expect(
        scheduled.map((item) => item['platformSpecifics']['channelName']),
        ['Odaklanma Bildirimleri', 'Focus Notifications'],
      );
    },
  );

  for (final platform in [TargetPlatform.iOS, TargetPlatform.android]) {
    test('review task uses the correct store on ${platform.name}', () {
      debugDefaultTargetPlatformOverride = platform;
      addTearDown(() => debugDefaultTargetPlatformOverride = null);
      final task = TaskItem(
        id: '1',
        title: defaultTaskTitles['1']!,
        date: DateTime.now(),
      );
      final ios = platform == TargetPlatform.iOS;
      final tr = lookupAppLocalizations(const Locale('tr'));
      final en = lookupAppLocalizations(const Locale('en'));
      expect(
        localizedTaskTitle(task, tr),
        ios
            ? "Bizi App Store'da Değerlendir"
            : "Bizi Google Play'de değerlendir",
      );
      expect(
        localizedTaskTitle(task, en),
        ios ? 'Rate us on the App Store' : 'Rate us on Google Play',
      );

      task.hasCustomTitle = true;
      final restored = TaskItem.fromJson(task.toJson());
      expect(localizedTaskTitle(restored, en), task.title);
    });
  }
}

void _setViewport(WidgetTester tester, Size size, {double textScale = 1}) {
  tester.view
    ..devicePixelRatio = 1
    ..physicalSize = size;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
}

Future<void> _start(WidgetTester tester) async {
  await tester.pumpWidget(const LoFiToDoApp());
  await tester.pumpAndSettle();
}

Future<void> _restart(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await _start(tester);
}

Future<void> _tapText(WidgetTester tester, String label) async {
  final control = find.text(label);
  await tester.ensureVisible(control);
  await tester.tap(control);
  await tester.pumpAndSettle();
}

Future<void> _tapNav(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(
      of: find.byType(BottomNavigationBar),
      matching: find.text(label),
    ),
  );
  await tester.pumpAndSettle();
}
