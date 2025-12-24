import 'package:flutter/foundation.dart';

class MockUser {
  final String uid;
  MockUser({required this.uid});
}

class AuthService extends ChangeNotifier {
  MockUser? _user;

  MockUser? get user => _user;

  Future<MockUser?> signInAnon() async {
    // Simulate network delay
    await Future.delayed(const Duration(milliseconds: 500));
    _user = MockUser(uid: 'guest_123');
    notifyListeners();
    return _user;
  }

  Future<void> signOut() async {
    _user = null;
    notifyListeners();
  }
}
