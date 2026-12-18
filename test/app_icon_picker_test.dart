import 'dart:ui' show Tristate;

import 'package:first_test_app/l10n/app_localizations.dart';
import 'package:first_test_app/widgets/app_icon_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

const _channel = MethodChannel('retro_todo/app_icons');

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = binding.defaultBinaryMessenger;
  var selected = 'Logo1';
  var supported = true;
  var fail = false;
  final calls = <MethodCall>[];
  setUp(() {
    selected = 'Logo1';
    supported = true;
    fail = false;
    calls.clear();
    messenger.setMockMethodCallHandler(_channel, (call) async {
      calls.add(call);
      if (call.method == 'setIcon') {
        if (fail) throw PlatformException(code: 'denied');
        selected = call.arguments as String;
      }
      return {'supported': supported, 'name': selected};
    });
  });
  tearDown(() => messenger.setMockMethodCallHandler(_channel, null));

  Future<void> pump(WidgetTester tester, {String language = 'en'}) async {
    await tester.pumpWidget(
      MaterialApp(
        locale: Locale(language),
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: const Scaffold(
          body: SingleChildScrollView(child: AppIconPicker()),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder icon(String name) => find.byKey(ValueKey('app-icon-$name'));
  Future<void> tap(WidgetTester tester, String name) async {
    await tester.ensureVisible(icon(name));
    await tester.tap(icon(name));
    await tester.pumpAndSettle();
  }

  testWidgets(
    'all icons available, short tap selects and remount restores OS state',
    (tester) async {
      await pump(tester);
      for (final name in [
        'Logo1',
        'Logo2',
        'Logo3',
        'Logo4',
        'Logo5',
        'Logo6',
        'Logo7',
        'Logo8',
        'Logo9',
        'Logo10',
        'Logo11',
        'Logo12',
      ]) {
        expect(icon(name), findsOneWidget);
      }
      await tap(tester, 'Logo2');
      expect(selected, 'Logo2');
      expect(
        calls.where((c) => c.method == 'setIcon').single.arguments,
        'Logo2',
      );
      expect(
        tester
            .getSemantics(icon('Logo2'))
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      await pump(tester);
      expect(
        tester
            .getSemantics(icon('Logo2'))
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
      selected = 'Logo12';
      binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(
        tester
            .getSemantics(icon('Logo12'))
            .getSemanticsData()
            .flagsCollection
            .isSelected,
        Tristate.isTrue,
      );
      await tap(tester, 'Logo1');
      expect(selected, 'Logo1');
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'long press previews without selecting and close dismisses',
    (tester) async {
      await pump(tester);
      await tester.longPress(icon('Logo3'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(calls.where((c) => c.method == 'setIcon'), isEmpty);
      expect(selected, 'Logo1');
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsNothing);
      expect(selected, 'Logo1');
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  for (final language in ['tr', 'en']) {
    testWidgets(
      '$language failure retains selection and displays error on narrow screen',
      (tester) async {
        tester.view
          ..physicalSize = const Size(320, 568)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await pump(tester, language: language);
        expect(
          find.text(language == 'tr' ? 'Uygulama İkonu' : 'App Icon'),
          findsOneWidget,
        );
        fail = true;
        await tap(tester, 'Logo2');
        expect(selected, 'Logo1');
        expect(find.byType(SnackBar), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.iOS),
    );
  }

  testWidgets(
    'unsupported iOS does not offer icon selection',
    (tester) async {
      supported = false;
      await pump(tester);
      expect(find.byType(GridView), findsNothing);
      expect(calls.where((c) => c.method == 'setIcon'), isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  testWidgets(
    'Android never calls unsupported icon channel',
    (tester) async {
      await pump(tester);
      expect(find.byType(GridView), findsNothing);
      expect(calls, isEmpty);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.android),
  );
}
