import 'package:flutter/foundation.dart';
import 'package:myportofolio_mobile/services/api_client.dart';

class AuthState extends ChangeNotifier {
  AuthState(this._api);
  final ApiClient _api;
  String? _token;
  String? get token => _token;
  bool get isLoggedIn => _token != null;

  Future<void> login(String username, String password) async {
    _token = await _api.obtainToken(username.trim(), password);
    notifyListeners();
  }

  void expireIfCurrent(String presented) {
    if (_token != presented) return;
    _token = null;
    notifyListeners();
  }

  Future<void> logout() async {
    final current = _token;
    if (current == null) return;
    try {
      await _api.logout(token: current);
    } finally {
      expireIfCurrent(current);
    }
  }
}
