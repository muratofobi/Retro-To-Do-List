import 'dart:io';
import 'dart:ui' as ui;

import 'package:first_test_app/l10n/app_localizations.dart';
import 'package:first_test_app/screens/home_view.dart';
import 'package:first_test_app/widgets/app_icon_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('retro_todo/app_icons');
  const captureDir = String.fromEnvironment('SETTINGS_CAPTURE_DIR');

  setUp(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => {'supported': true, 'name': 'Logo1'},
    );
  });
  tearDown(
    () =>
        binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null),
  );

  for (final size in [const Size(320, 700), const Size(1024, 768)]) {
    for (final language in ['tr', 'en']) {
      testWidgets(
        'compact settings $language at ${size.width}',
        (tester) async {
          tester.view
            ..physicalSize = size
            ..devicePixelRatio = 1;
          addTearDown(tester.view.reset);
          if (captureDir.isNotEmpty) {
            await tester.runAsync(() async {
              final bytes = await File(
                '/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf',
              ).readAsBytes();
              final loader = FontLoader('Courier')
                ..addFont(Future.value(ByteData.sublistView(bytes)));
              await loader.load();
              final icons = FontLoader('MaterialIcons')
                ..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'));
              await icons.load();
            });
          }
          final locale = Locale(language);
          final l10n = lookupAppLocalizations(locale);
          await tester.pumpWidget(
            RepaintBoundary(
              key: const ValueKey('capture-settings'),
              child: MaterialApp(
                locale: locale,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: ThemeData(
                  fontFamily: 'Courier',
                  brightness: Brightness.dark,
                ),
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
                    onUserXpGained: (_) {},
                    onTaskToggled: (_) {},
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          if (captureDir.isNotEmpty) {
            final context = tester.element(find.byType(MaterialApp));
            await tester.runAsync(() async {
              await Future.wait([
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
                ])
                  precacheImage(AssetImage('img/app_icons/$name.png'), context),
                for (var n = 1; n <= 48; n++)
                  precacheImage(AssetImage('img/Icons/Icon$n.png'), context),
              ]);
            });
          }
          await tester.tap(find.byIcon(Icons.settings));
          await tester.pumpAndSettle();
          final list = tester.widget<ListView>(find.byType(ListView));
          final children =
              (list.childrenDelegate as SliverChildListDelegate).children;
          final pickerIndex = children.indexWhere((w) => w is AppIconPicker);
          final applyIndex = children.indexWhere(
            (w) => w is SizedBox && w.child is ElevatedButton,
          );
          final noticeIndex = children.indexWhere(
            (w) => w is Text && w.data == l10n.storageNotice,
          );
          expect(applyIndex, greaterThanOrEqualTo(0));
          expect(pickerIndex, greaterThan(applyIndex));
          expect(noticeIndex, greaterThan(pickerIndex));
          expect(
            children
                .sublist(pickerIndex + 1, noticeIndex)
                .every((w) => w is SizedBox),
            isTrue,
          );

          final scrollable = find
              .descendant(
                of: find.byType(ListView),
                matching: find.byType(Scrollable),
              )
              .first;
          await tester.scrollUntilVisible(
            find.byType(AppIconPicker),
            180,
            scrollable: scrollable,
          );
          await tester.pumpAndSettle();
          final grid = find.descendant(
            of: find.byType(AppIconPicker),
            matching: find.byType(GridView),
          );
          final delegate =
              tester.widget<GridView>(grid).gridDelegate
                  as SliverGridDelegateWithFixedCrossAxisCount;
          expect(delegate.crossAxisCount, 4);
          expect(tester.getSize(grid).width, lessThanOrEqualTo(400));
          final positions = [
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
            ])
              tester.getTopLeft(find.byKey(ValueKey('app-icon-$name'))),
          ];
          expect(positions, hasLength(12));
          for (var row = 0; row < 3; row++) {
            expect(
              positions.skip(row * 4).take(4).map((p) => p.dy).toSet(),
              hasLength(1),
            );
          }
          expect(positions[4].dy, greaterThan(positions[0].dy));
          expect(positions[8].dy, greaterThan(positions[4].dy));
          final thumb = find.descendant(
            of: find.byKey(const ValueKey('app-icon-Logo1')),
            matching: find.byType(Image),
          );
          expect(tester.getSize(thumb).width, lessThanOrEqualTo(56));
          expect(tester.widget<Icon>(find.byIcon(Icons.check_circle)).size, 22);
          expect(tester.takeException(), isNull);

          if (captureDir.isNotEmpty) {
            await tester.scrollUntilVisible(
              find.text(l10n.storageNotice),
              100,
              scrollable: scrollable,
            );
            await tester.pumpAndSettle();
            final boundary = tester.renderObject<RenderRepaintBoundary>(
              find.byKey(const ValueKey('capture-settings')),
            );
            await tester.runAsync(() async {
              final image = await boundary.toImage();
              final data = await image.toByteData(
                format: ui.ImageByteFormat.png,
              );
              final output = File(
                '$captureDir/settings-${size.width.toInt()}-$language.png',
              );
              await output.parent.create(recursive: true);
              await output.writeAsBytes(data!.buffer.asUint8List());
              image.dispose();
            });
          }
          await tester.pumpWidget(const SizedBox.shrink());
        },
        variant: TargetPlatformVariant.only(TargetPlatform.iOS),
      );
    }
  }
}
