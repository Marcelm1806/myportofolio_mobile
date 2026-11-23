import 'package:flutter_test/flutter_test.dart';
import 'package:myportofolio_mobile/models/education_rules.dart';

void main() {
  test('required labels are trimmed and use Django character limits', () {
    String? check(String text) =>
        EducationRules.text(text, requiredMessage: 'Required.', maxLength: 255);
    expect(check('   '), isNotNull);
    expect(check('<b></b>'), isNotNull);
    expect(check('Science & Technology'), isNull);
    expect(check('  ${'🌱' * 255}  '), isNull);
    expect(check('🌱' * 256), isNotNull);
    expect(EducationRules.text(' '), isNull); // optional description
  });

  test('the year boundaries, chronology and period labels agree', () {
    for (final year in ['1899', '2101', '2026.5', '20x6', '']) {
      expect(EducationRules.startYear(year), isNotNull);
    }
    expect(EducationRules.startYear('1900'), isNull);
    expect(EducationRules.startYear('2100'), isNull);
    expect(
      EducationRules.endYear('', start: '2026', current: false),
      isNotNull,
    );
    expect(
      EducationRules.endYear('2025', start: '2026', current: false),
      isNotNull,
    );
    expect(EducationRules.period('2026', '2025', current: false), isNull);
    expect(EducationRules.period('2026', '2026', current: false), '2026');
    expect(EducationRules.period('2024', '2026', current: false), '2024–2026');
    expect(EducationRules.period('2026', '', current: true), '2026–Present');
  });

  test('optional website must be a complete URL within 200 characters', () {
    for (final valid in [
      '',
      '  ',
      ' https://www.ui.ac.id/ ',
      'https://tu-darmstadt.de/studium',
      'https://[::1]/',
    ]) {
      expect(EducationRules.website(valid), isNull, reason: valid);
    }
    for (final invalid in [
      'ui.ac.id',
      '/study',
      'https://',
      'https://one',
      'https://x..example.edu',
      'https://bad host.edu',
      'mailto:student@example.edu',
      'https://999.1.1.1',
      'https://example.edu/${'x' * 181}',
    ]) {
      expect(EducationRules.website(invalid), isNotNull, reason: invalid);
    }
  });

  test('display order is a non-negative integer in the database range', () {
    for (final value in ['0', ' 12 ', '2147483647']) {
      expect(EducationRules.displayOrder(value), isNull);
    }
    for (final value in ['', '-1', '1.5', '2e3', '2147483648']) {
      expect(EducationRules.displayOrder(value), isNotNull);
    }
  });
}
