/// Client-side rules for the user-editable fields of the Django Education model.
/// These checks are also usable without a widget tree. No data is sent to Django.
abstract final class EducationRules {
  static const minYear = 1900;
  static const maxYear = 2100;
  static final _fourDigits = RegExp(r'^[0-9]{4}$');
  static final _digits = RegExp(r'^[0-9]+$');
  static final _htmlTag = RegExp(r'</?[A-Za-z][\w:-]*(?:\s[^<>]*)?\s*/?>|<!--');
  static final _urlSpaces = RegExp(r'[\s\\\x00-\x1f\x7f]');
  static final _domainLabel = RegExp(
    r'^[a-zA-Z0-9\u00a1-\uFFFF](?:[a-zA-Z0-9\u00a1-\uFFFF-]{0,61}[a-zA-Z0-9\u00a1-\uFFFF])?$',
  );

  static String? text(String? raw, {String? requiredMessage, int? maxLength}) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return requiredMessage;
    // Django counts Unicode code points; String.length counts UTF-16 units.
    if (maxLength != null && value.runes.length > maxLength) {
      return 'Use at most $maxLength characters.';
    }
    return _htmlTag.hasMatch(value)
        ? 'Use plain text without HTML tags.'
        : null;
  }

  static int? _year(String? raw) {
    final value = raw?.trim() ?? '';
    if (!_fourDigits.hasMatch(value)) return null;
    final year = int.parse(value);
    return year >= minYear && year <= maxYear ? year : null;
  }

  static String? _checkYear(String? raw, String emptyMessage) {
    if (raw == null || raw.trim().isEmpty) return emptyMessage;
    return _year(raw) == null
        ? 'Enter a year from $minYear to $maxYear.'
        : null;
  }

  static String? startYear(String? raw) =>
      _checkYear(raw, 'Enter a start year.');

  static String? endYear(
    String? raw, {
    required String start,
    required bool current,
  }) {
    if (current) return null;
    final error = _checkYear(
      raw,
      'Enter an end year or select Currently studying.',
    );
    if (error != null) return error;
    final first = _year(start);
    return first != null && _year(raw)! < first
        ? 'The end year cannot be earlier than the start year.'
        : null;
  }

  /// Same single-year, year-range, and ongoing labels as Django's period_label.
  static String? period(String start, String end, {required bool current}) {
    final first = _year(start);
    if (first == null) return null;
    if (current) return '$first–Present';
    final last = _year(end);
    if (last == null || last < first) return null;
    return last == first ? '$first' : '$first–$last';
  }

  // URLField defaults to 200 characters. A URI parser by itself also accepts
  // relative paths, so check the scheme and host separately.
  static String? website(String? raw) {
    final value = raw?.trim() ?? '';
    if (value.isEmpty) return null;
    if (value.runes.length > 200) return 'Use at most 200 characters.';
    const invalid = 'Enter a full URL, for example https://www.ui.ac.id.';
    if (_urlSpaces.hasMatch(value)) return invalid;
    try {
      final uri = Uri.parse(value);
      if (!const {'http', 'https', 'ftp', 'ftps'}.contains(uri.scheme) ||
          !uri.hasAuthority ||
          uri.host.isEmpty) {
        return invalid;
      }
      final host = Uri.decodeComponent(uri.host);
      if (host == 'localhost') return null;
      if (host.contains(':')) {
        Uri.parseIPv6Address(host);
      } else if (RegExp(r'^[0-9.]+$').hasMatch(host)) {
        Uri.parseIPv4Address(host);
      } else {
        final labels =
            (host.endsWith('.') ? host.substring(0, host.length - 1) : host)
                .split('.');
        if (labels.length < 2 ||
            labels.last.length < 2 ||
            _digits.hasMatch(labels.last) ||
            !labels.every(_domainLabel.hasMatch)) {
          return invalid;
        }
      }
      return null;
    } on FormatException {
      return invalid;
    } on ArgumentError {
      return invalid;
    }
  }

  static String? displayOrder(String? raw) {
    final value = raw?.trim() ?? '';
    final order = _digits.hasMatch(value) ? int.tryParse(value) : null;
    return order == null || order > 2147483647
        ? 'Use a whole number from 0 to 2147483647.'
        : null;
  }
}
