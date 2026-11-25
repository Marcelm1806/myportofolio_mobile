// The Tutorial 9 form now publishes through Tutorial 10's authenticated API.
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:myportofolio_mobile/screens/project_form.dart';
import 'package:myportofolio_mobile/screens/login_screen.dart';
import 'package:myportofolio_mobile/widgets/project_card.dart';

import 'support/portfolio_harness.dart';

final addCard = find.widgetWithText(ItemCard, 'Add Project');
Finder field(String key) => find.byKey(ValueKey('project-$key'));

Future<void> fill(WidgetTester tester, String key, String value) async {
  await tester.ensureVisible(field(key));
  await tester.enterText(field(key), value);
}

Future<void> openAndFill(WidgetTester tester) async {
  await tapVisible(tester, addCard);
  expect(find.byType(LoginScreen), findsOneWidget);
  await signIn(tester);
  expect(find.byType(ProjectFormPage), findsOneWidget);
  await tester.pump(const Duration(seconds: 5));
  await tester.pumpAndSettle();
  await fill(tester, 'title', '  Demo project  ');
  await fill(tester, 'description', 'Shared portfolio');
  await fill(tester, 'stack', 'Flutter');
  await fill(tester, 'url', 'https://example.org/demo');
}

void main() {
  testWidgets('cancelled login returns home without opening the form', (
    tester,
  ) async {
    await start(tester, (_) async => fail('No request expected'));
    await tapVisible(tester, addCard);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(addCard, findsOneWidget);
    expect(find.byType(ProjectFormPage), findsNothing);
  });
  testWidgets(
    'form validates URLs and preserves a draft; only a 201 confirms the save',
    (tester) async {
      var creates = 0;
      var loginCalls = 0;
      await start(tester, (r) async {
        if (r.url.path.endsWith('/auth/token/')) {
          loginCalls++;
          return jsonResponse({'token': 'owner'});
        }
        expect(r.method, 'POST');
        expect(r.url.path, '/api/v1/projects/');
        expect(r.headers['Authorization'], 'Token owner');
        final data = jsonDecode(r.body) as Map<String, dynamic>;
        expect(data['title'], 'Demo project');
        expect(data.containsKey('id'), isFalse);
        expect(data['project_image_url'], '');
        creates++;
        if (creates == 1) return jsonResponse({}, 403);
        return jsonResponse({...data, 'id': 'server-id'}, 201);
      });
      await openAndFill(tester);
      await fill(tester, 'image', 'not a URL');
      await tapVisible(tester, find.text('Save'));
      expect(
        find.text('Enter a full http:// or https:// URL.'),
        findsOneWidget,
      );
      expect(creates, 0);
      await fill(tester, 'image', '');
      await tapVisible(tester, find.text('Save'));
      expect(
        find.text('Only the portfolio owner can add projects.'),
        findsOneWidget,
      );
      expect(find.byType(AlertDialog), findsNothing);
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Save'));
      expect(find.text('Project added successfully!'), findsOneWidget);
      await tapVisible(tester, find.text('OK'));
      expect(
        tester.state<FormFieldState<String>>(field('title')).value ?? '',
        '',
      );
      expect(loginCalls, 1);
    },
  );
  testWidgets('401 reopens login and never double-posts a pending project', (
    tester,
  ) async {
    var logins = 0;
    var creates = 0;
    await start(tester, (r) async {
      if (r.url.path.endsWith('/auth/token/')) {
        return jsonResponse({'token': 'key-${++logins}'});
      }
      expect(r.headers['Authorization'], 'Token key-${creates + 1}');
      creates++;
      if (creates == 1) return jsonResponse({}, 401);
      return jsonResponse(jsonDecode(r.body), 201);
    });
    await openAndFill(tester);
    await tapVisible(tester, find.text('Save'));
    expect(find.byType(LoginScreen), findsOneWidget);
    await signIn(tester);
    expect(find.byType(AlertDialog), findsNothing);
    expect(creates, 1);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Save'));
    expect(find.text('Project added successfully!'), findsOneWidget);
    expect(logins, 2);
  });
  testWidgets(
    'failed login leaves the password obscured and an actionable error',
    (tester) async {
      await start(tester, (_) async => http.Response('{}', 400));
      await tapVisible(tester, addCard);
      await tapVisible(tester, find.widgetWithText(FilledButton, 'Log in'));
      expect(find.text('Enter your username.'), findsOneWidget);
      await signIn(tester);
      expect(find.text('Username or password is incorrect.'), findsOneWidget);
      expect(
        tester.widget<TextField>(find.byType(TextField).last).obscureText,
        isTrue,
      );
    },
  );
}
