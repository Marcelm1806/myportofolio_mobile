import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/main.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

const sampleProject = {
  'id': 'one',
  'title': 'Field notebook',
  'description': 'Notes from a sensor network.',
  'tech_stack': 'Dart',
  'project_url': 'https://example.org/notes',
  'project_image_url': '',
};

Future<void> start(WidgetTester tester, MockClientHandler handler) async {
  final api = ApiClient(client: MockClient(handler));
  addTearDown(api.close);
  await tester.pumpWidget(MyApp(apiClient: api));
}

http.Response jsonResponse(Object data, [int status = 200]) => http.Response(
  jsonEncode(data),
  status,
  headers: {'content-type': 'application/json; charset=utf-8'},
);

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> signIn(WidgetTester tester) async {
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Username'),
    'marcel',
  );
  await tester.enterText(
    find.widgetWithText(TextFormField, 'Password'),
    'test only',
  );
  await tapVisible(tester, find.widgetWithText(FilledButton, 'Log in'));
}
