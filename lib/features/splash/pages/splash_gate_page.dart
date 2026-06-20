import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/providers/shared_preferences_provider.dart';
import '../../../core/widgets/splash_screen.dart';
import '../../../services/firebase_providers.dart';

class SplashGatePage extends ConsumerStatefulWidget {
  const SplashGatePage({super.key});

  @override
  ConsumerState<SplashGatePage> createState() => _SplashGatePageState();
}

class _SplashGatePageState extends ConsumerState<SplashGatePage> {
  @override
  void initState() {
    super.initState();
    unawaited(_resolveRoute());
  }

  Future<void> _resolveRoute() async {
    final auth = ref.read(firebaseAuthProvider);
    final splashDone = Future<void>.delayed(const Duration(milliseconds: 1500));

    User? user;

    if (auth.currentUser != null) {
      user = auth.currentUser;
    } else {
      try {
        user = await auth
            .authStateChanges()
            .firstWhere((u) => u != null)
            .timeout(const Duration(seconds: 3));
      } catch (_) {}
    }

    await splashDone;
    if (!mounted) return;

    if (user == null) {
      final prefs = ref.read(sharedPreferencesProvider);
      final hasSeenOnboarding =
          prefs.getBool(AppConstants.prefOnboardingDoneKey) ?? false;
      context.go(hasSeenOnboarding ? '/login' : '/onboarding');
      return;
    }

    final profile = await ref.read(userServiceProvider).getUser(user.uid);
    if (!mounted) return;

    if (profile?.isAdmin == true) {
      context.go('/admin');
    } else if (profile != null) {
      context.go('/dashboard');
    } else {
      context.go('/google-register', extra: <String, String>{
        'uid': user.uid,
        'email': user.email ?? '',
        'fname': user.displayName?.split(' ').first ?? '',
        'lname': user.displayName?.split(' ').skip(1).join(' ') ?? '',
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return const SplashScreen();
  }
}
