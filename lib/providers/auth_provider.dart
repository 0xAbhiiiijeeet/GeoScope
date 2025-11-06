import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile_model.dart';
import '../services/auth_service.dart';
class AuthProvider with ChangeNotifier {
  final AuthService _authService = AuthService.instance;
  UserProfileModel? _userProfile;
  bool _isLoading = false;
  String? _error;
  StreamSubscription<AuthState>? _authStateSubscription;
  UserProfileModel? get userProfile => _userProfile;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isAuthenticated => _userProfile != null;
  String? get userId => _userProfile?.id;
  String? get userEmail => _userProfile?.email;
  String? get userName => _userProfile?.displayName;
  AuthProvider() {
    _init();
  }
  Future<void> _init() async {
    if (_authService.isAuthenticated) {
      try {
        await _loadUserProfile();
      } catch (e) {
        print('Error loading user profile on init: $e');
      }
    }
    _authStateSubscription = _authService.authStateChanges.listen((data) {
      _handleAuthStateChange(data);
    });
  }
  Future<void> _handleAuthStateChange(AuthState authState) async {
    final user = authState.session?.user;
    if (user != null) {
      print('Auth state: User signed in');
      await _loadUserProfile();
    } else {
      print('Auth state: User signed out');
      _userProfile = null;
      notifyListeners();
    }
  }
  Future<void> _loadUserProfile() async {
    try {
      if (_authService.userId == null) {
        _userProfile = null;
        notifyListeners();
        return;
      }
      _userProfile = await _authService.getUserProfile(_authService.userId!);
      notifyListeners();
    } catch (e) {
      print('Error loading user profile: $e');
      _userProfile = null;
      notifyListeners();
    }
  }
  Future<bool> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      _setLoading(true);
      _clearError();
      final profile = await _authService.signUpWithEmail(
        email: email,
        password: password,
        fullName: fullName,
      );
      _userProfile = profile;
      await _authService.migrateAnonymousHistory(profile.id);
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Sign up failed: ${e.toString()}');
      _setLoading(false);
      return false;
    }
  }
  Future<bool> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      _setLoading(true);
      _clearError();
      final profile = await _authService.signInWithEmail(
        email: email,
        password: password,
      );
      _userProfile = profile;
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Sign in failed: ${e.toString()}');
      _setLoading(false);
      return false;
    }
  }
  Future<bool> signInWithGoogle() async {
    try {
      _setLoading(true);
      _clearError();
      final profile = await _authService.signInWithGoogle();
      if (profile == null) {
        _setError('Google sign in failed');
        _setLoading(false);
        return false;
      }
      _userProfile = profile;
      await _authService.migrateAnonymousHistory(profile.id);
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Google sign in failed: ${e.toString()}');
      _setLoading(false);
      return false;
    }
  }
  Future<void> signOut() async {
    try {
      _setLoading(true);
      _clearError();
      await _authService.signOut();
      _userProfile = null;
      _setLoading(false);
      notifyListeners();
    } catch (e) {
      _setError('Sign out failed: ${e.toString()}');
      _setLoading(false);
    }
  }
  Future<bool> resetPassword(String email) async {
    try {
      _setLoading(true);
      _clearError();
      await _authService.resetPassword(email);
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Password reset failed: ${e.toString()}');
      _setLoading(false);
      return false;
    }
  }
  Future<bool> updatePassword(String newPassword) async {
    try {
      _setLoading(true);
      _clearError();
      await _authService.updatePassword(newPassword);
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Update password failed: ${e.toString()}');
      _setLoading(false);
      return false;
    }
  }
  Future<bool> updateEmail(String newEmail) async {
    try {
      _setLoading(true);
      _clearError();
      await _authService.updateEmail(newEmail);
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Update email failed: ${e.toString()}');
      _setLoading(false);
      return false;
    }
  }
  Future<bool> updateProfile(UserProfileModel updatedProfile) async {
    try {
      _setLoading(true);
      _clearError();
      final profile = await _authService.updateUserProfile(updatedProfile);
      _userProfile = profile;
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Update profile failed: ${e.toString()}');
      _setLoading(false);
      return false;
    }
  }
  Future<String?> uploadAvatar(Uint8List imageBytes) async {
    try {
      if (_userProfile == null) {
        throw Exception('No user profile');
      }
      _setLoading(true);
      _clearError();
      final url = await _authService.uploadAvatar(_userProfile!.id, imageBytes);
      final updatedProfile = _userProfile!.copyWith(avatarUrl: url);
      await updateProfile(updatedProfile);
      _setLoading(false);
      notifyListeners();
      return url;
    } catch (e) {
      _setError('Upload avatar failed: ${e.toString()}');
      _setLoading(false);
      return null;
    }
  }
  Future<bool> deleteAccount() async {
    try {
      _setLoading(true);
      _clearError();
      await _authService.deleteAccount();
      _userProfile = null;
      _setLoading(false);
      notifyListeners();
      return true;
    } catch (e) {
      _setError('Delete account failed: ${e.toString()}');
      _setLoading(false);
      return false;
    }
  }
  Future<void> refreshProfile() async {
    await _loadUserProfile();
  }
  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
  void _setError(String message) {
    _error = message;
    notifyListeners();
  }
  void _clearError() {
    _error = null;
  }
  @override
  void dispose() {
    _authStateSubscription?.cancel();
    super.dispose();
  }
}