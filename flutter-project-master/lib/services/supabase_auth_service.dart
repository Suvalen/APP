import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Supabase-based authentication service
/// Uses cloud backend for user management and authentication
class SupabaseAuthService {
  static final SupabaseClient _supabase = Supabase.instance.client;
  static const _storage = FlutterSecureStorage();
  static const String _rememberMeKey = 'remember_me';

  /// Register a new user
  static Future<AuthResult> register({
    required String fullName,
    required String email,
    required String password,
  }) async {
    try {
      final AuthResponse response = await _supabase.auth.signUp(
        email: email,
        password: password,
        data: {
          'full_name': fullName,
        },
      );

      if (response.user == null) {
        return AuthResult(
          success: false,
          message: 'Registration failed. Please try again.',
        );
      }

      // Trigger handles profile creation automatically
      return AuthResult(
        success: true,
        message: 'Registration successful!',
        user: UserData(
          id: response.user!.id,
          email: email,
          fullName: fullName,
        ),
      );
    } on AuthException catch (e) {
      return AuthResult(
        success: false,
        message: _getErrorMessage(e.message),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Registration failed: $e',
      );
    }
  }

  /// Verify the 6-digit signup code sent to the user's email.
  /// On success the user's email is confirmed and they are signed in.
  static Future<AuthResult> verifySignupOtp({
    required String email,
    required String token,
  }) async {
    try {
      final AuthResponse response = await _supabase.auth.verifyOTP(
        type: OtpType.signup,
        email: email,
        token: token.trim(),
      );

      if (response.user == null) {
        return AuthResult(
          success: false,
          message: 'Verification failed. Please try again.',
        );
      }

      // Ensure a profile row exists (trigger usually handles this, but be safe)
      try {
        await _supabase
            .from('profiles')
            .select()
            .eq('id', response.user!.id)
            .single();
      } catch (_) {
        await _supabase.from('profiles').insert({
          'id': response.user!.id,
          'email': email,
          'full_name': response.user!.userMetadata?['full_name'] ?? 'User',
        });
      }

      return AuthResult(
        success: true,
        message: 'Email verified successfully!',
        user: UserData(
          id: response.user!.id,
          email: email,
          fullName: response.user!.userMetadata?['full_name'] ?? 'User',
        ),
      );
    } on AuthException catch (e) {
      return AuthResult(success: false, message: _getErrorMessage(e.message));
    } catch (e) {
      return AuthResult(success: false, message: 'Verification failed: $e');
    }
  }

  /// Resend the signup verification code.
  static Future<AuthResult> resendSignupOtp(String email) async {
    try {
      await _supabase.auth.resend(type: OtpType.signup, email: email);
      return AuthResult(success: true, message: 'A new code has been sent.');
    } on AuthException catch (e) {
      return AuthResult(success: false, message: _getErrorMessage(e.message));
    } catch (e) {
      return AuthResult(success: false, message: 'Failed to resend code: $e');
    }
  }

  /// Step 1 of password reset: send a 6-digit recovery code to the email.
  static Future<AuthResult> sendPasswordResetCode(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
      return AuthResult(
        success: true,
        message: 'A reset code has been sent to your email.',
      );
    } on AuthException catch (e) {
      return AuthResult(success: false, message: _getErrorMessage(e.message));
    } catch (e) {
      return AuthResult(
          success: false, message: 'Failed to send reset code: $e');
    }
  }

  /// Step 2 of password reset: verify the recovery code and set a new password.
  static Future<AuthResult> verifyRecoveryAndUpdatePassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    try {
      // Verify the recovery OTP — this creates a temporary recovery session
      final AuthResponse response = await _supabase.auth.verifyOTP(
        type: OtpType.recovery,
        email: email,
        token: token.trim(),
      );

      if (response.user == null) {
        return AuthResult(
          success: false,
          message: 'Invalid or expired code. Please try again.',
        );
      }

      // Now update the password within the recovery session
      await _supabase.auth.updateUser(
        UserAttributes(password: newPassword),
      );

      // Sign out so the user logs in fresh with the new password
      await _supabase.auth.signOut();

      return AuthResult(
        success: true,
        message: 'Password updated. Please log in with your new password.',
      );
    } on AuthException catch (e) {
      return AuthResult(success: false, message: _getErrorMessage(e.message));
    } catch (e) {
      return AuthResult(
          success: false, message: 'Failed to reset password: $e');
    }
  }

  /// Login existing user
  static Future<AuthResult> login({
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    try {
      final AuthResponse response = await _supabase.auth.signInWithPassword(
        email: email,
        password: password,
      );

      if (response.user == null) {
        return AuthResult(
          success: false,
          message: 'Login failed. Please check your credentials.',
        );
      }

      // Check if email is confirmed (if confirmation is enabled)
      if (response.user!.emailConfirmedAt == null) {
        return AuthResult(
          success: false,
          message:
              'Please verify your email before logging in. Check your inbox.',
        );
      }

      // Save remember me preference
      await _storage.write(key: _rememberMeKey, value: rememberMe.toString());

      // Get user profile
      try {
        final profile = await _supabase
            .from('profiles')
            .select()
            .eq('id', response.user!.id)
            .single();

        print('✅ User logged in: $email');

        return AuthResult(
          success: true,
          message: 'Login successful!',
          user: UserData(
            id: response.user!.id,
            email: email,
            fullName: profile['full_name'],
          ),
        );
      } catch (e) {
        // Profile doesn't exist, create it now
        print('⚠️ Profile not found, creating one...');

        await _supabase.from('profiles').insert({
          'id': response.user!.id,
          'email': email,
          'full_name': response.user!.userMetadata?['full_name'] ?? 'User',
        });

        return AuthResult(
          success: true,
          message: 'Login successful!',
          user: UserData(
            id: response.user!.id,
            email: email,
            fullName: response.user!.userMetadata?['full_name'] ?? 'User',
          ),
        );
      }
    } on AuthException catch (e) {
      return AuthResult(
        success: false,
        message: _getErrorMessage(e.message),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Login failed: $e',
      );
    }
  }

  /// Logout current user
  static Future<void> logout() async {
    await _supabase.auth.signOut();
    await _storage.delete(key: _rememberMeKey);
    print('✅ User logged out');
  }

  /// Check if user is logged in
  static bool isLoggedIn() {
    return _supabase.auth.currentUser != null;
  }

  /// Get current user data
  static Future<UserData?> getCurrentUser() async {
    final user = _supabase.auth.currentUser;
    if (user == null) return null;

    try {
      final profile =
          await _supabase.from('profiles').select().eq('id', user.id).single();

      return UserData(
        id: user.id,
        email: user.email!,
        fullName: profile['full_name'],
      );
    } catch (e) {
      print('Error fetching user profile: $e');
      return null;
    }
  }

  /// Get remember me preference
  static Future<bool> getRememberMe() async {
    final value = await _storage.read(key: _rememberMeKey);
    return value == 'true';
  }

  /// Reset password via email
  static Future<AuthResult> resetPassword(String email) async {
    try {
      await _supabase.auth.resetPasswordForEmail(email);
      return AuthResult(
        success: true,
        message: 'Password reset email sent. Check your inbox.',
      );
    } on AuthException catch (e) {
      return AuthResult(
        success: false,
        message: _getErrorMessage(e.message),
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Failed to send reset email: $e',
      );
    }
  }

  /// Update user profile
  static Future<AuthResult> updateProfile({
    required String fullName,
  }) async {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      return AuthResult(
        success: false,
        message: 'Not logged in',
      );
    }

    try {
      await _supabase.from('profiles').update({
        'full_name': fullName,
      }).eq('id', user.id);

      return AuthResult(
        success: true,
        message: 'Profile updated successfully',
      );
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Failed to update profile: $e',
      );
    }
  }

  /// Permanently delete the current user's account and all their data.
  /// Calls the 'delete-account' Edge Function (which runs server-side with
  /// service-role privileges), then signs out locally.
  static Future<AuthResult> deleteAccount() async {
    try {
      final response = await _supabase.functions.invoke('delete-account');

      if (response.status == 200) {
        // Clear local session/state
        await _supabase.auth.signOut();
        await _storage.delete(key: _rememberMeKey);
        return AuthResult(
          success: true,
          message: 'Your account has been deleted.',
        );
      }

      // Try to surface the server's error message
      final data = response.data;
      final msg = (data is Map && data['error'] != null)
          ? data['error'].toString()
          : 'Failed to delete account. Please try again.';
      return AuthResult(success: false, message: msg);
    } catch (e) {
      return AuthResult(
        success: false,
        message: 'Failed to delete account: $e',
      );
    }
  }

  /// Listen to auth state changes
  static Stream<AuthState> get authStateChanges {
    return _supabase.auth.onAuthStateChange;
  }

  // Helper method to format error messages
  static String _getErrorMessage(String message) {
    if (message.contains('Invalid login credentials')) {
      return 'Invalid email or password';
    } else if (message.contains('User already registered')) {
      return 'Email already registered. Please login instead.';
    } else if (message.contains('Email not confirmed')) {
      return 'Please verify your email before logging in';
    }
    return message;
  }
}

/// Authentication result model
class AuthResult {
  final bool success;
  final String message;
  final UserData? user;

  AuthResult({
    required this.success,
    required this.message,
    this.user,
  });
}

/// User data model
class UserData {
  final String id;
  final String email;
  final String fullName;

  UserData({
    required this.id,
    required this.email,
    required this.fullName,
  });
}
