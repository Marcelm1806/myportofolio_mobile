import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/models/project.dart';
import 'package:myportofolio_mobile/screens/project_detail_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/services/auth_state.dart';

import 'support/portfolio_harness.dart';

void main() {
  test('credentials never leave over remote plain HTTP', () async {
    final api = ApiClient(
      baseUrl: 'http://public.example',
      client: MockClient(
        (_) async => fail('There must be no outgoing request'),
      ),
    );
    addTearDown(api.close);
    await expectLater(
      api.obtainToken('user', 'pass'),
      throwsA(isA<ApiException>()),
    );
  });
  test(
    'generated model reads optional null/missing image and never sends a UUID',
    () {
      for (final map in [
        {...sampleProject, 'project_image_url': null},
        {...sampleProject}..remove('project_image_url'),
      ]) {
        final model = Project.fromJson(map);
        expect(model.projectImageUrl, '');
        expect(model.id, 'one');
        expect(
          model.toJson().keys,
          unorderedEquals([
            'title',
            'description',
            'tech_stack',
            'project_url',
            'project_image_url',
          ]),
        );
      }
    },
  );
  test(
    'logout uses the token; even a network failure clears in-memory auth',
    () async {
      final client = ApiClient(
        client: MockClient((r) async {
          if (r.url.path.endsWith('/auth/token/')) {
            expect(jsonDecode(r.body), {
              'username': 'owner',
              'password': ' pass ',
            });
            return jsonResponse({'token': 'issued'});
          }
          expect(r.url.path, '/api/v1/auth/logout/');
          expect(r.headers['Authorization'], 'Token issued');
          throw http.ClientException('offline');
        }),
      );
      addTearDown(client.close);
      final auth = AuthState(client);
      await auth.login(' owner ', ' pass ');
      expect(auth.isLoggedIn, isTrue);
      await expectLater(auth.logout(), throwsA(isA<ApiException>()));
      expect(auth.token, isNull);
    },
  );
  test('unexpected HTTP 200 on creation is not a successful write', () async {
    final api = ApiClient(
      client: MockClient((_) async => jsonResponse(sampleProject)),
    );
    addTearDown(api.close);
    await expectLater(
      api.createProject(Project.fromJson(sampleProject), token: 'issued'),
      throwsA(isA<ApiException>()),
    );
  });
  testWidgets(
    'public list loads, retries an error, refreshes empty results and opens details',
    (tester) async {
      var count = 0;
      final first = Completer<http.Response>();
      await start(tester, (r) async {
        expect(r.method, 'GET');
        expect(r.headers.containsKey('Authorization'), isFalse);
        count++;
        if (count == 1) return first.future;
        if (count == 2) return jsonResponse([]);
        return jsonResponse([sampleProject]);
      });
      await tester.tap(find.text('View Projects'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      first.complete(http.Response('offline', 503));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Retry'));
      expect(find.text('No projects found.'), findsOneWidget);
      await tester.drag(find.byType(RefreshIndicator), const Offset(0, 350));
      await tester.pumpAndSettle();
      expect(find.text('Field notebook'), findsOneWidget);
      await tapVisible(tester, find.text('Field notebook'));
      expect(find.byType(ProjectDetailScreen), findsOneWidget);
      expect(find.text('https://example.org/notes'), findsOneWidget);
      expect(find.byType(Image), findsNothing);
    },
  );
  testWidgets(
    'drawer login/logout calls the real endpoints and changes menu state',
    (tester) async {
      var revoked = false;
      await start(tester, (r) async {
        if (r.url.path.endsWith('/auth/token/')) {
          return jsonResponse({'token': 'issued'});
        }
        expect(r.url.path, '/api/v1/auth/logout/');
        expect(r.method, 'POST');
        expect(r.headers['Authorization'], 'Token issued');
        revoked = true;
        return http.Response('', 204);
      });
      await tapVisible(tester, find.byTooltip('Open navigation menu'));
      await tapVisible(tester, find.widgetWithText(ListTile, 'Login'));
      await signIn(tester);
      expect(find.text('Logout'), findsOneWidget);
      await tapVisible(tester, find.byTooltip('Open navigation menu'));
      await tapVisible(tester, find.widgetWithText(ListTile, 'Logout'));
      expect(revoked, isTrue);
      expect(find.text('Login'), findsOneWidget);
    },
  );
}
