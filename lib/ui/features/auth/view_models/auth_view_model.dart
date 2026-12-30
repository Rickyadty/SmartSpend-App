import 'package:flutter/foundation.dart';

import '../../../../data/repositories/service_exception.dart';
import '../../../../data/repositories/smartspend_repository.dart';
import '../../../../domain/models/user_profile.dart';

class AuthViewModel extends ChangeNotifier {
  AuthViewModel({
    required this._repository,
    required this._onAuthenticated,
    required this._onSignedOut,
  });

  final SmartSpendRepository _repository;
  final VoidCallback _onAuthenticated;
  final VoidCallback _onSignedOut;

  UserProfile? _profile;
  UserProfile? get profile => _profile;

  bool _isInitializing = true;
  bool get isInitializing => _isInitializing;

  bool _isBusy = false;
  bool get isBusy => _isBusy;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  bool get isAuthenticated => _profile != null;
  bool get onboardingCompleted => _profile?.onboardingCompleted ?? false;
  bool get isCloudMode => _repository.isCloudMode;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  Future<void> initialize() async {
    _isInitializing = true;
    notifyListeners();
    try {
      _profile = await _repository.getCurrentUserProfile();
      if (_profile != null && _profile!.onboardingCompleted) {
        _onAuthenticated();
      }
    } catch (_) {
      _profile = null;
    } finally {
      _isInitializing = false;
      notifyListeners();
    }
  }

  Future<bool> signIn({required String email, required String password}) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _profile = await _repository.signIn(email: email, password: password);
      if (_profile!.onboardingCompleted) {
        _onAuthenticated();
      }
      return true;
    } on ServiceException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat masuk. Silakan coba lagi.';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<String?> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _profile = await _repository.signUp(
        fullName: fullName,
        email: email,
        password: password,
      );
      return null;
    } on ServiceException catch (e) {
      if (e.code == 'EMAIL_CONFIRMATION_REQUIRED') {
        return e.message;
      }
      _errorMessage = e.message;
      return null;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat mendaftar. Silakan coba lagi.';
      return null;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> signInDemo() async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _profile = await _repository.signInDemo();
      _onAuthenticated();
      return true;
    } on ServiceException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal membuka mode demo.';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    required double monthlyAllowance,
  }) async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _profile = await _repository.updateProfile(
        fullName: fullName,
        monthlyAllowance: monthlyAllowance,
      );
      _onAuthenticated();
      return true;
    } on ServiceException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (_) {
      _errorMessage = 'Gagal menyimpan profil.';
      return false;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> resetDemoData() async {
    _isBusy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      await _repository.resetDemoData();
      _profile = await _repository.getCurrentUserProfile();
      _onAuthenticated();
    } on ServiceException catch (e) {
      _errorMessage = e.message;
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    _isBusy = true;
    notifyListeners();
    try {
      await _repository.signOut();
      _profile = null;
      _errorMessage = null;
      _onSignedOut();
    } finally {
      _isBusy = false;
      notifyListeners();
    }
  }
}
