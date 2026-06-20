import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../constants/app_constants.dart';
import '../providers/shared_preferences_provider.dart';
import '../../features/admin/pages/admin_page.dart';
import '../../features/auth/pages/forgot_password_page.dart';
import '../../features/auth/pages/google_register_page.dart';
import '../../features/auth/pages/login_page.dart';
import '../../features/auth/pages/register_page.dart';
import '../../features/auth/pages/verify_email_page.dart';
import '../../features/dashboard/pages/dashboard_page.dart';
import '../../features/contact/pages/contact_page.dart';
import '../../features/home/pages/home_page.dart';
import '../../features/home/pages/static_page.dart';
import '../../features/notifications/pages/notifications_page.dart';
import '../../features/onboarding/pages/onboarding_page.dart';
import '../../features/parking_detail/pages/parking_detail_page.dart';
import '../../features/settings/pages/settings_page.dart';
import '../../features/splash/pages/splash_gate_page.dart';
import '../../services/firebase_providers.dart';
import 'router_refresh_notifier.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshListenable = RouterRefreshNotifier(
    ref.watch(authServiceProvider).authStateChanges(),
  );

  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: refreshListenable,
    routes: <RouteBase>[
      GoRoute(path: '/splash', builder: (_, __) => const SplashGatePage()),
      GoRoute(
        path: '/onboarding',
        builder: (_, __) => const OnboardingPage(),
      ),
      GoRoute(path: '/', builder: (_, __) => const HomePage()),
      GoRoute(path: '/login', builder: (_, __) => const LoginPage()),
      GoRoute(path: '/register', builder: (_, __) => const RegisterPage()),
      GoRoute(
        path: '/google-register',
        builder: (_, state) {
          final extra = state.extra as Map<String, String>? ?? {};
          return GoogleRegisterPage(
            uid: extra['uid'] ?? '',
            email: extra['email'],
            fname: extra['fname'],
            lname: extra['lname'],
          );
        },
      ),
      GoRoute(
        path: '/forgot-password',
        builder: (_, __) => const ForgotPasswordPage(),
      ),
      GoRoute(
        path: '/verify-email',
        builder: (_, __) => const VerifyEmailPage(),
      ),
      GoRoute(path: '/dashboard', builder: (_, __) => const DashboardPage()),
      GoRoute(path: '/admin', builder: (_, __) => const AdminPage()),
      GoRoute(
        path: '/notifications',
        builder: (_, __) => const NotificationsPage(),
      ),
      GoRoute(
        path: '/contact',
        builder: (_, __) => const ContactPage(),
      ),
      GoRoute(
        path: '/settings',
        builder: (_, __) => const SettingsPage(),
      ),
      GoRoute(
        path: '/parking-detail/:id',
        builder: (_, state) => ParkingDetailPage(
          locationId: state.pathParameters['id'] ?? '',
        ),
      ),
      GoRoute(
        path: '/privacy',
        builder:
            (_, __) => const StaticPage(
              title: 'Privacy',
              subtitle:
                  'Your parking and account data are protected by Firebase security rules.',
            ),
      ),
      GoRoute(
        path: '/terms',
        builder:
            (_, __) => const StaticPage(
              title: 'Terms',
              subtitle: 'Use the app responsibly and follow parking policy.',
            ),
      ),
    ],
    redirect: (context, state) async {
      final auth = ref.read(firebaseAuthProvider);
      final uid = auth.currentUser?.uid;
      final path = state.matchedLocation;
      final hasSeenOnboarding = ref
          .read(sharedPreferencesProvider)
          .getBool(AppConstants.prefOnboardingDoneKey) ??
          false;

      final publicPaths = <String>{
        '/splash',
        '/onboarding',
        '/',
        '/login',
        '/register',
        '/google-register',
        '/forgot-password',
        '/verify-email',
        '/privacy',
        '/terms',
        '/contact',
        '/settings',
      };

      if (uid == null && !publicPaths.contains(path)) {
        return '/login';
      }

      if (uid == null && path == '/login' && !hasSeenOnboarding) {
        return '/onboarding';
      }

      if (uid != null && (path == '/login' || path == '/register')) {
        final profile = await ref.read(userServiceProvider).getUser(uid);
        if (profile?.isAdmin == true) {
          return '/admin';
        }
        return '/dashboard';
      }

      if (uid != null && path == '/admin') {
        final profile = await ref.read(userServiceProvider).getUser(uid);
        if (profile == null || !profile.isAdmin) {
          return '/dashboard';
        }
      }

      if (uid != null && path == '/onboarding') {
        return '/dashboard';
      }

      return null;
    },
  );
});
