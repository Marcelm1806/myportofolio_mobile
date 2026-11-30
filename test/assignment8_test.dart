import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'dart:convert';

import 'package:provider/provider.dart';
import 'package:myportofolio_mobile/screens/education_list_screen.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';
import 'package:myportofolio_mobile/screens/education_form.dart';
import 'package:myportofolio_mobile/screens/menu.dart';
import 'package:myportofolio_mobile/screens/project_form.dart';
import 'package:myportofolio_mobile/widgets/project_card.dart';

import 'support/portfolio_harness.dart';

Future<void> _startOwner(WidgetTester tester) async {
  final records = <Map<String, dynamic>>[];
  await start(tester, (request) async {
    if (request.url.path == '/api/v1/auth/token/') {
      return jsonResponse({'token': 'owner'});
    }
    if (request.method == 'POST') {
      final row = jsonDecode(request.body) as Map<String, dynamic>;
      records.add({...row, 'id': 'saved-record'});
      return jsonResponse(records.last, 201);
    }
    return jsonResponse(records);
  });
  await tester
      .element(find.byType(MyHomePage))
      .read<AuthState>()
      .login('marcel', 'test only');
  await tester.pumpAndSettle();
}

Finder _field(String label) => find.widgetWithText(TextFormField, label);
final _educationCard = find.widgetWithText(ItemCard, 'Add Education');

Future<void> _tap(WidgetTester tester, Finder target) async {
  await tester.ensureVisible(target);
  await tester.pumpAndSettle();
  await tester.tap(target);
  await tester.pumpAndSettle();
}

Future<void> _type(WidgetTester tester, String label, String text) async {
  final target = _field(label);
  await tester.ensureVisible(target);
  await tester.enterText(target, text);
  await tester.pumpAndSettle();
}

Future<void> _drawerTo(WidgetTester tester, String label) async {
  await _tap(tester, find.byTooltip('Open navigation menu'));
  await _tap(tester, find.widgetWithText(ListTile, label));
}

Future<void> _openCard(WidgetTester tester) async {
  await _tap(tester, _educationCard);
  expect(find.byType(EducationFormPage), findsOneWidget);
  await tester.pump(
    const Duration(seconds: 4),
  ); // Allow menu feedback to expire.
  await tester.pumpAndSettle();
}

void main() {
  testWidgets(
    'both System Back and drawer Home restore the original Home after a card push',
    (tester) async {
      await _startOwner(tester);
      final originalHome = tester.element(find.byType(MyHomePage));
      await _openCard(tester);
      expect(
        Navigator.of(tester.element(find.byType(EducationFormPage))).canPop(),
        isTrue,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(tester.element(find.byType(MyHomePage)), same(originalHome));

      await _openCard(tester);
      await _drawerTo(tester, 'Home');
      expect(tester.element(find.byType(MyHomePage)), same(originalHome));
      expect(Navigator.of(originalHome).canPop(), isFalse);
    },
  );

  testWidgets(
    'one drawer works across all screens; selecting the current entry keeps the draft',
    (tester) async {
      await _startOwner(tester);
      await _drawerTo(tester, 'Add Education');
      expect(
        Navigator.of(tester.element(find.byType(EducationFormPage))).canPop(),
        isFalse,
      );
      await _type(tester, 'Institution *', 'Mannheim');
      await _drawerTo(tester, 'Add Education');
      expect(find.text('Mannheim'), findsOneWidget);
      await _drawerTo(tester, 'Add Project');
      expect(find.byType(ProjectFormPage), findsOneWidget);
      await _drawerTo(tester, 'Add Education');
      await _drawerTo(tester, 'Home');
      expect(find.text('2606816592'), findsOneWidget);
      expect(
        Navigator.of(tester.element(find.byType(MyHomePage))).canPop(),
        isFalse,
      );
    },
  );

  testWidgets(
    'invalid fields show their own error; corrected values appear in the summary',
    (tester) async {
      await _startOwner(tester);
      await _openCard(tester);
      await _type(tester, 'Institution *', '   ');
      await _type(tester, 'Degree / programme *', '  Business Informatics  ');
      await _type(tester, 'Start year *', '2023');
      await _type(tester, 'End year *', '2022');
      await _type(tester, 'Description (optional)', '  Data and business  ');
      await _type(tester, 'Institution website (optional)', 'not a URL');
      await _type(tester, 'Display order *', '-1');
      await _tap(tester, find.text('Save'));
      expect(find.byType(AlertDialog), findsNothing);
      for (final (label, error) in [
        ('Institution *', 'Enter the institution name.'),
        ('End year *', 'The end year cannot be earlier than the start year.'),
        (
          'Institution website (optional)',
          'Enter a full URL, for example https://www.ui.ac.id.',
        ),
        ('Display order *', 'Use a whole number from 0 to 2147483647.'),
      ]) {
        expect(
          find.descendant(of: _field(label), matching: find.text(error)),
          findsOneWidget,
        );
      }
      expect(_field('Institution *').hitTestable(), findsOneWidget);
      await _type(tester, 'Institution *', '  University of Mannheim ');
      await _type(tester, 'End year *', '2025');
      await _type(
        tester,
        'Institution website (optional)',
        'https://www.uni-mannheim.de',
      );
      await _type(tester, 'Display order *', '2');
      expect(find.text('Portfolio timeline: 2023–2025'), findsOneWidget);
      await _tap(tester, find.text('Save'));
      final dialog = find.byType(AlertDialog);
      for (final line in [
        'Institution: University of Mannheim',
        'Degree / programme: Business Informatics',
        'Start year: 2023',
        'End year: 2025',
        'Currently studying: No',
        'Description: Data and business',
        'Institution website: https://www.uni-mannheim.de',
        'Display order: 2',
      ]) {
        expect(
          find.descendant(of: dialog, matching: find.text(line)),
          findsOneWidget,
        );
      }
      await _tap(tester, find.text('View education list'));
      expect(dialog, findsNothing);
      expect(find.byType(EducationListScreen), findsOneWidget);
      expect(find.text('University of Mannheim'), findsOneWidget);
    },
  );

  testWidgets(
    'an ongoing entry omits the end-year draft; switching back keeps it editable',
    (tester) async {
      await _startOwner(tester);
      await _drawerTo(tester, 'Add Education');
      await _type(tester, 'Institution *', 'Universitas Indonesia');
      await _type(tester, 'Degree / programme *', 'Exchange semester');
      await _type(tester, 'Start year *', '2026');
      await _type(tester, 'End year *', '2026');
      expect(find.text('Portfolio timeline: 2026'), findsOneWidget);
      await _tap(
        tester,
        find.widgetWithText(SwitchListTile, 'Currently studying'),
      );
      expect(_field('End year *'), findsNothing);
      expect(find.text('Portfolio timeline: 2026–Present'), findsOneWidget);
      await _tap(
        tester,
        find.widgetWithText(SwitchListTile, 'Currently studying'),
      );
      expect(
        find.descendant(of: _field('End year *'), matching: find.text('2026')),
        findsOneWidget,
      );
      await _tap(
        tester,
        find.widgetWithText(SwitchListTile, 'Currently studying'),
      );
      await _tap(tester, find.text('Save'));
      for (final line in [
        'End year: Not applicable',
        'Currently studying: Yes',
        'Description: Not provided',
        'Institution website: Not provided',
        'Display order: 0',
      ]) {
        expect(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.text(line),
          ),
          findsOneWidget,
        );
      }
      await _tap(tester, find.text('View education list'));
      expect(find.text('Universitas Indonesia'), findsOneWidget);
    },
  );

  testWidgets(
    'Save and a long summary remain reachable on a narrow screen with a keyboard inset',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 640);
      tester.platformDispatcher.textScaleFactorTestValue = 1.8;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _startOwner(tester);
      await _openCard(tester);
      await _type(tester, 'Institution *', 'TU Darmstadt');
      await _type(tester, 'Degree / programme *', 'MSc');
      await _type(tester, 'Start year *', '2025');
      await _tap(
        tester,
        find.widgetWithText(SwitchListTile, 'Currently studying'),
      );
      await _type(tester, 'Description (optional)', 'Study notes. ' * 50);
      tester.view.viewInsets = const FakeViewPadding(bottom: 220);
      await tester.pumpAndSettle();
      final save = find.widgetWithText(ElevatedButton, 'Save');
      await tester.ensureVisible(save);
      await tester.pumpAndSettle();
      expect(tester.getCenter(save).dy, lessThan(420));
      expect(save.hitTestable(), findsOneWidget);
      await tester.tap(save);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await _tap(tester, find.text('View education list'));
      expect(find.byType(EducationListScreen), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
