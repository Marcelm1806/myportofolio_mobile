import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:myportofolio_mobile/models/education.dart';
import 'package:myportofolio_mobile/screens/education_detail_screen.dart';
import 'package:myportofolio_mobile/services/api_client.dart';
import 'package:myportofolio_mobile/widgets/project_card.dart';

import 'support/portfolio_harness.dart';

const row = {
  'id': '8ab0966f-58e3-4244-9508-8da74cd73477',
  'institution': 'Universitas Indonesia',
  'degree': 'Exchange semester',
  'start_year': 2026,
  'end_year': null,
  'is_current': true,
  'created_at': '2026-11-20T10:00:00Z',
  'updated_at': '2026-11-20T10:00:00Z',
  'star_count': 2,
  'is_starred': false,
  'period_label': '2026–Present',
  'urls': {'detail': '/education/entry/'},
};

Future<void> _fill(WidgetTester tester, String label, String value) async {
  final field = find.widgetWithText(TextFormField, label);
  await tester.ensureVisible(field);
  await tester.enterText(field, value);
  await tester.pumpAndSettle();
}

void main() {
  test(
    'public GET and authenticated POST match the actual DRF wire format',
    () async {
      final api = ApiClient(
        client: MockClient((r) async {
          expect(r.url.path, '/api/v1/education/');
          if (r.method == 'GET') {
            expect(r.headers.containsKey('Authorization'), isFalse);
            return jsonResponse([row]);
          }
          expect(r.method, 'POST');
          expect(r.headers['Authorization'], 'Token session');
          expect(r.headers['Content-Type'], contains('application/json'));
          expect(jsonDecode(r.body), {
            'institution': 'Universitas Indonesia',
            'degree': 'Exchange semester',
            'start_year': 2026,
            'end_year': null,
            'is_current': true,
            'description': '',
            'website': '',
            'display_order': 0,
          });
          return jsonResponse(row, 201);
        }),
      );
      addTearDown(api.close);
      final item = (await api.getEducation()).single;
      expect(item.period, '2026–Present');
      expect(item.createdAt?.isUtc, isTrue);
      expect(item.urls['detail'], '/education/entry/');
      final saved = await api.createEducation(item, token: 'session');
      expect(saved.id, row['id']);
      expect(saved.starCount, 2);
    },
  );

  test(
    'validation, forbidden and expired sessions keep their HTTP status',
    () async {
      for (final e in <(int, String)>[
        (400, 'end year'),
        (401, 'log in'),
        (403, 'owner'),
      ]) {
        final api = ApiClient(
          client: MockClient(
            (r) async => jsonResponse({
              'end_year': ['Required for completed education.'],
            }, e.$1),
          ),
        );
        addTearDown(api.close);
        await expectLater(
          api.createEducation(Education.fromJson(row), token: 'session'),
          throwsA(
            isA<ApiException>()
                .having((x) => x.statusCode, 'status', e.$1)
                .having((x) => x.message, 'message', contains(e.$2)),
          ),
        );
      }
    },
  );

  testWidgets(
    'list renders loading/error/empty, refreshes and opens full public details',
    (tester) async {
      final first = Completer<http.Response>();
      var reads = 0;
      await start(tester, (r) async {
        expect(r.headers.containsKey('Authorization'), isFalse);
        if (++reads == 1) return first.future;
        return jsonResponse(reads == 2 ? [] : [row]);
      });
      final card = find.widgetWithText(ItemCard, 'View Education');
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      first.complete(jsonResponse({}, 503));
      await tester.pumpAndSettle();
      await tapVisible(tester, find.text('Retry'));
      expect(find.text('No education records yet.'), findsOneWidget);
      await tester.drag(
        find.text('No education records yet.'),
        const Offset(0, 350),
      );
      await tester.pumpAndSettle();
      expect(reads, 3);
      await tapVisible(tester, find.text('Universitas Indonesia'));
      expect(find.byType(EducationDetailScreen), findsOneWidget);
      expect(find.text('Exchange semester'), findsOneWidget);
      expect(find.text('2026–Present'), findsOneWidget);
      expect(find.text('8ab0966f-58e3-4244-9508-8da74cd73477'), findsOneWidget);
    },
  );

  testWidgets(
    'a revoked token keeps the draft, re-login does not replay it, fresh list shows the saved entry',
    (tester) async {
      var tokens = 0, posts = 0, reads = 0;
      final records = <Map<String, dynamic>>[];
      await start(tester, (r) async {
        if (r.url.path.endsWith('/auth/token/')) {
          return jsonResponse({'token': 'issued-${++tokens}'});
        }
        expect(r.url.path, '/api/v1/education/');
        if (r.method == 'GET') {
          reads++;
          return jsonResponse(records);
        }
        posts++;
        expect(r.headers['Authorization'], 'Token issued-$posts');
        if (posts == 1) return jsonResponse({}, 401);
        final newRow = {
          ...jsonDecode(r.body) as Map<String, dynamic>,
          'id': 'created',
        };
        records.add(newRow);
        return jsonResponse(newRow, 201);
      });
      await tapVisible(tester, find.widgetWithText(ItemCard, 'View Education'));
      await tapVisible(tester, find.byTooltip('Add education record'));
      expect(find.text('Portfolio login'), findsOneWidget);
      await signIn(tester);
      await _fill(tester, 'Institution *', 'UI');
      await _fill(tester, 'Degree / programme *', 'MSc');
      await _fill(tester, 'Start year *', '2026');
      await tapVisible(
        tester,
        find.widgetWithText(SwitchListTile, 'Currently studying'),
      );
      await tapVisible(tester, find.text('Save'));
      expect(find.text('Portfolio login'), findsOneWidget);
      await signIn(tester);
      expect(posts, 1);
      expect(find.text('MSc'), findsOneWidget);
      await tapVisible(tester, find.text('Save'));
      expect(find.text('Education saved'), findsOneWidget);
      await tapVisible(tester, find.text('View education list'));
      expect(find.text('UI'), findsOneWidget);
      expect(posts, 2);
      expect(reads, 2);
    },
  );

  testWidgets(
    'guests cancelling the drawer and home form gates make no requests',
    (tester) async {
      await start(
        tester,
        (_) async => fail('Cancelling login must never make a request.'),
      );
      await tapVisible(tester, find.widgetWithText(ItemCard, 'Add Education'));
      expect(find.text('Portfolio login'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tapVisible(tester, find.byTooltip('Open navigation menu'));
      await tapVisible(tester, find.widgetWithText(ListTile, 'Add Education'));
      expect(find.text('Portfolio login'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.text('Portfolio actions'), findsOneWidget);
    },
  );
}
