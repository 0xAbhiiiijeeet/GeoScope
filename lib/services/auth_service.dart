import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/user_profile_model.dart';
import 'supabase_service.dart';
class AuthService {
  static AuthService? _instance;
  AuthService._();
  static AuthService get instance {
    _instance ??= AuthService._();
    return _instance!;
  }
  SupabaseClient get _client => SupabaseService.client;
  User? get currentUser => _client.auth.currentUser;
  bool get isAuthenticated => currentUser != null;
  String? get userId => currentUser?.id;
  String? get userEmail => currentUser?.email;
  Future<UserProfileModel> signUpWithEmail({
    required String email,
    required String password,
    required String fullName,
  }) async {
    try {
      print('📝 Signing up user: $email');
      final response = await _client.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
        },
      );
      if (response.user == null) {
        throw Exception('Sign up failed');
      }
      print('✅ User signed up successfully');
      final profile = await getUserProfile(response.user!.id);
      return profile;
    } catch (e) {
      print('❌ Sign up error: $e');
      rethrow;
    }
  }
  Future<UserProfileModel> signInWithEmail({
    required String email,
    required String password,
  }) async {
    try {
      print('🔐 Signing in user: $email');
      final response = await _client.auth.signInWithPassword(
        email: email,
        password: password,
      );
      if (response.user == null) {
        throw Exception('Sign in failed');
      }
      print('✅ User signed in successfully');
      final profile = await getUserProfile(response.user!.id);
      return profile;
    } catch (e) {
      print('❌ Sign in error: $e');
      rethrow;
    }
  }
  Future<UserProfileModel?> signInWithGoogle() async {
    try {
      print('🔐 Signing in with Google');
      final response = await _client.auth.signInWithOAuth(
        OAuthProvider.google,
        redirectTo: 'io.supabase.geoscope://callback',
      );
      if (!response) {
        throw Exception('Google sign in failed');
      }
      await Future.delayed(const Duration(seconds: 2));
      if (currentUser == null) {
        throw Exception('No user after Google sign in');
      }
      print('✅ Google sign in successful');
      final profile = await getUserProfile(currentUser!.id);
      return profile;
    } catch (e) {
      print('❌ Google sign in error: $e');
      return null;
    }
  }
  Future<void> signOut() async {
    try {
      print('👋 Signing out user');
      await _client.auth.signOut();
      print('✅ User signed out');
    } catch (e) {
      print('❌ Sign out error: $e');
      rethrow;
    }
  }
  Future<void> resetPassword(String email) async {
    try {
      print('📧 Sending password reset email to: $email');
      await _client.auth.resetPasswordForEmail(
        email,
        redirectTo: 'io.supabase.geoscope://reset-password',
      );
      print('✅ Password reset email sent');
    } catch (e) {
      print('❌ Password reset error: $e');
      rethrow;
    }
  }
  Future<void> updatePassword(String newPassword) async {
    try {
      print('🔒 Updating password');
      await _client.auth.updateUser(
        UserAttributes(password: newPassword),
      );
      print('✅ Password updated');
    } catch (e) {
      print('❌ Update password error: $e');
      rethrow;
    }
  }
  Future<void> updateEmail(String newEmail) async {
    try {
      print('📧 Updating email to: $newEmail');
      await _client.auth.updateUser(
        UserAttributes(email: newEmail),
      );
      print('✅ Email updated');
    } catch (e) {
      print('❌ Update email error: $e');
      rethrow;
    }
  }
  Future<void> deleteAccount() async {
    try {
      print('🗑️ Deleting user account');
      if (userId != null) {
        await _client
            .from('user_profiles')
            .delete()
            .eq('id', userId!);
      }
      await signOut();
      print('✅ Account deleted');
    } catch (e) {
      print('❌ Delete account error: $e');
      rethrow;
    }
  }
  Future<UserProfileModel> getUserProfile(String userId) async {
    try {
      print('👤 Fetching user profile: $userId');
      final response = await _client
          .from('user_profiles')
          .select()
          .eq('id', userId)
          .maybeSingle();
      if (response == null) {
        print('Creating new user profile');
        return await _createUserProfile(userId);
      }
      print('✅ User profile fetched');
      return UserProfileModel.fromJson(response);
    } catch (e) {
      print('❌ Get user profile error: $e');
      rethrow;
    }
  }
  Future<UserProfileModel> _createUserProfile(String userId) async {
    try {
      final user = currentUser;
      if (user == null) {
        throw Exception('No current user');
      }
      final profile = UserProfileModel(
        id: userId,
        email: user.email!,
        fullName: user.userMetadata?['full_name'] as String?,
        avatarUrl: user.userMetadata?['avatar_url'] as String?,
        defaultBusinessType: null,
        searchRadius: 2000,
        autoCache: true,
        themeMode: 'dark',
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );
      await _client.from('user_profiles').insert(profile.toJson());
      print('✅ User profile created');
      return profile;
    } catch (e) {
      print('❌ Create user profile error: $e');
      rethrow;
    }
  }
  Future<UserProfileModel> updateUserProfile(UserProfileModel profile) async {
    try {
      print('📝 Updating user profile');
      await _client
          .from('user_profiles')
          .update(profile.toJson())
          .eq('id', profile.id);
      print('✅ User profile updated');
      return profile;
    } catch (e) {
      print('❌ Update user profile error: $e');
      rethrow;
    }
  }
  Future<String> uploadAvatar(String userId, Uint8List imageBytes) async {
    try {
      print('📸 Uploading avatar for user: $userId');
      final fileName = '$userId/avatar_${DateTime.now().millisecondsSinceEpoch}.jpg';
      await _client.storage
          .from('avatars')
          .uploadBinary(fileName, imageBytes);
      final url = _client.storage
          .from('avatars')
          .getPublicUrl(fileName);
      print('✅ Avatar uploaded: $url');
      return url;
    } catch (e) {
      print('❌ Upload avatar error: $e');
      rethrow;
    }
  }
  Stream<AuthState> get authStateChanges => _client.auth.onAuthStateChange;
  bool get isEmailVerified {
    final user = currentUser;
    if (user == null) return false;
    final emailConfirmedAt = user.emailConfirmedAt;
    return emailConfirmedAt != null;
  }
  Future<void> resendVerificationEmail() async {
    try {
      final email = userEmail;
      if (email == null) {
        throw Exception('No user email');
      }
      print('📧 Resending verification email to: $email');
      await _client.auth.resend(
        type: OtpType.signup,
        email: email,
      );
      print('✅ Verification email sent');
    } catch (e) {
      print('❌ Resend verification error: $e');
      rethrow;
    }
  }
  Future<void> migrateAnonymousHistory(String userId) async {
    try {
      print('🔄 Migrating anonymous history to user: $userId');
      await _client
          .from('analysis_history')
          .update({'user_id': userId})
          .isFilter('user_id', null);
      print('✅ Anonymous history migrated');
    } catch (e) {
      print('❌ Migrate history error: $e');
    }
  }
}