// This is a basic Flutter widget test.
//
// To perform an interaction with a widget in your test, use the WidgetTester
// utility in the flutter_test package. For example, you can send tap and scroll
// gestures. You can also use WidgetTester to find child widgets in the widget
// tree, read text, and verify that the values of widget properties are correct.

import 'dart:ui' show PointerDeviceKind;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:main_app_spm/core/models/hazard.dart';
import 'package:main_app_spm/core/theme/app_theme.dart';

double _contrastRatio(Color first, Color second) {
  final luminances = [first.computeLuminance(), second.computeLuminance()]
    ..sort((a, b) => b.compareTo(a));
  return (luminances[0] + 0.05) / (luminances[1] + 0.05);
}

void main() {
  test('missing hazard fields are not replaced with sample values', () {
    final hazard = Hazard.fromMap('record-1', {});

    expect(hazard.id, 'record-1');
    expect(hazard.latitude, isNull);
    expect(hazard.longitude, isNull);
    expect(hazard.vibrationG, isNull);
    expect(hazard.widthCm, isNull);
    expect(hazard.depthCm, isNull);
    expect(hazard.priorityScore, isNull);
    expect(hazard.title, isEmpty);
    expect(hazard.locationName, isEmpty);
    expect(hazard.status, isEmpty);
  });

  test('light and dark themes use the requested palettes', () {
    final lightTheme = buildAppTheme(Brightness.light);
    final darkTheme = buildAppTheme(Brightness.dark);
    final lightPalette = lightTheme.extension<AppPalette>()!;
    final darkPalette = darkTheme.extension<AppPalette>()!;

    expect(lightTheme.brightness, Brightness.light);
    expect(darkTheme.brightness, Brightness.dark);
    expect(lightPalette.mainBackground, const Color(0xFFF5EEFF));
    expect(lightPalette.secondaryBackground, const Color(0xFFEDE1FF));
    expect(lightPalette.card, Colors.white);
    expect(lightPalette.elevatedCard, Colors.white);
    expect(lightPalette.primaryText, const Color(0xFF17112B));
    expect(lightPalette.secondaryText, const Color(0xFF756A89));
    expect(lightPalette.border, const Color(0xFFE4D8F5));
    expect(lightPalette.mainOutline, const Color(0xFFD9BFFF));
    expect(lightPalette.secondaryOutline, const Color(0xFFC5A6FF));
    expect(lightPalette.highlightOutline, AppBrandColors.magenta);
    expect(lightTheme.colorScheme.primary, AppBrandColors.purple);
    expect(lightTheme.colorScheme.secondary, AppBrandColors.blue);
    expect(lightTheme.colorScheme.onPrimary, Colors.white);
    expect(lightTheme.colorScheme.onSecondary, Colors.white);
    expect(lightPalette.highlight, AppBrandColors.magenta);
    expect(darkPalette.mainBackground, const Color(0xFF080812));
    expect(darkPalette.secondaryBackground, const Color(0xFF111126));
    expect(darkPalette.card, const Color(0xFF17172D));
    expect(darkPalette.elevatedCard, const Color(0xFF1E1E3A));
    expect(darkPalette.primaryText, Colors.white);
    expect(darkPalette.secondaryText, const Color(0xFFB8B3CC));
    expect(darkPalette.border, const Color(0xFF302B48));
    expect(darkPalette.mainOutline, const Color(0xFF34305A));
    expect(darkPalette.secondaryOutline, const Color(0xFF403B70));
    expect(darkPalette.highlightOutline, AppBrandColors.magenta);
    expect(darkTheme.colorScheme.primary, AppBrandColors.purple);
    expect(darkTheme.colorScheme.secondary, AppBrandColors.blue);
    expect(darkTheme.colorScheme.onPrimary, Colors.white);
    expect(darkTheme.colorScheme.onSecondary, Colors.white);
    expect(darkPalette.highlight, AppBrandColors.magenta);
    expect(SeverityColors.critical, const Color(0xFFFF806B));
    expect(SeverityColors.moderate, const Color(0xFFFFB454));
    expect(SeverityColors.minor, const Color(0xFFF5D76E));
    expect(SeverityColors.fixed, const Color(0xFF55D6A0));
    expect(SeverityColors.active, AppBrandColors.purple);
  });

  test('theme selection defaults to dark and persists', () async {
    SharedPreferences.setMockInitialValues({});
    final controller = AppThemeController.instance;

    await controller.load();
    expect(controller.mode, ThemeMode.dark);

    await controller.setMode(ThemeMode.light);
    await controller.load();
    expect(controller.mode, ThemeMode.light);

    await controller.setMode(ThemeMode.dark);
  });

  test('theme accents and severity labels meet contrast requirements', () {
    for (final brightness in Brightness.values) {
      final theme = buildAppTheme(brightness);
      expect(
        _contrastRatio(theme.colorScheme.primary, theme.colorScheme.onPrimary),
        greaterThanOrEqualTo(3.5),
      );
      expect(
        _contrastRatio(
          theme.colorScheme.secondary,
          theme.colorScheme.onSecondary,
        ),
        greaterThanOrEqualTo(3.5),
      );

      final surface = brightness == Brightness.dark
          ? const Color(0xFF151515)
          : Colors.white;
      const severities = [
        ('critical', SeverityColors.critical),
        ('moderate', SeverityColors.moderate),
        ('minor', SeverityColors.minor),
        ('fixed', SeverityColors.fixed),
        ('active', SeverityColors.active),
      ];
      for (final (name, accent) in severities) {
        final badgeBackground = Color.alphaBlend(
          accent.withValues(alpha: 0.15),
          surface,
        );
        expect(
          _contrastRatio(
            SeverityColors.textFor(name, brightness),
            badgeBackground,
          ),
          greaterThanOrEqualTo(4.5),
          reason: '$name label should be readable in $brightness mode',
        );
      }
    }
  });

  testWidgets('cards brighten on hover and retain selected outlines', (
    tester,
  ) async {
    const brightness = Brightness.dark;
    final theme = buildAppTheme(brightness);
    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Center(
            child: AppHoverOutline(
              key: ValueKey(brightness),
              child: const SizedBox(width: 120, height: 64),
            ),
          ),
        ),
      ),
    );

    final outlineFinder = find.descendant(
      of: find.byType(AppHoverOutline),
      matching: find.byType(AnimatedContainer),
    );
    final initialDecoration =
        tester.widget<AnimatedContainer>(outlineFinder).decoration!
            as BoxDecoration;
    expect(
      (initialDecoration.border! as Border).top.color,
      theme.extension<AppPalette>()!.mainOutline,
    );

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: const Offset(-10, -10));
    await mouse.moveTo(tester.getCenter(find.byType(AppHoverOutline)));
    await tester.pumpAndSettle();

    final hoveredDecoration =
        tester.widget<AnimatedContainer>(outlineFinder).decoration!
            as BoxDecoration;
    expect(
      (hoveredDecoration.border! as Border).top.color,
      AppBrandColors.blue,
    );
    expect(hoveredDecoration.boxShadow, isNotEmpty);
    await mouse.removePointer();
    await tester.pumpAndSettle();

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: Center(
            child: AppHoverOutline(
              selected: true,
              child: SizedBox(width: 120, height: 64),
            ),
          ),
        ),
      ),
    );
    final selectedDecoration =
        tester.widget<AnimatedContainer>(outlineFinder).decoration!
            as BoxDecoration;
    expect((selectedDecoration.border! as Border).top.width, 2);
    expect(
      (selectedDecoration.border! as Border).top.color,
      AppBrandColors.blue,
    );
  });

  test('hazard fields are populated from the database record', () {
    final hazard = Hazard.fromMap('record-2', {
      'latitude': 3.14,
      'longitude': 101.7,
      'severity': 'critical',
      'timestamp': 1720000000000,
      'vibration_g': 1.25,
      'width_cm': 40,
      'depth_cm': 8,
      'location_name': 'North entrance',
      'title': 'Road damage',
      'description': 'Surface damage near the entrance.',
      'priority_score': 85,
      'status': 'in_progress',
      'assigned_to': 'maintenance-user',
      'assigned_name': 'Maintenance User',
      'media': {
        'progress-photo-1': {
          'type': 'photo',
          'category': 'progress_evidence',
          'url': 'https://example.test/progress.jpg',
          'captured_at': 1720000000000,
        },
      },
    });

    expect(hazard.latitude, 3.14);
    expect(hazard.longitude, 101.7);
    expect(hazard.severity, 'critical');
    expect(hazard.vibrationG, 1.25);
    expect(hazard.locationName, 'North entrance');
    expect(hazard.description, 'Surface damage near the entrance.');
    expect(hazard.priorityScore, 85);
    expect(hazard.status, 'in_progress');
    expect(hazard.assignedTo, 'maintenance-user');
    expect(hazard.assignedToName, 'Maintenance User');
    expect(hazard.media.single.category, 'progress_evidence');
    expect(hazard.media.single.capturedAt, 1720000000000);
  });
}
