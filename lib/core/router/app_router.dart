import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../features/auth/auth_notifier.dart';
import '../../features/auth/login_screen.dart';
import '../../features/auth/register_screen.dart';
import '../../features/accounts/account_management_screen.dart';
import '../../features/staff/staff_dashboard_screen.dart';
import '../../features/student/student_dashboard_screen.dart';
import '../../features/counselor/counselor_dashboard_screen.dart';
import '../../features/analytics/analytics_dashboard_screen.dart';
import '../../features/audit/audit_log_screen.dart';
import '../../features/admin/admin_dashboard_screen.dart';

final routerProvider = Provider<GoRouter>((ref) {
  late final GoRouter router;

  router = GoRouter(
    initialLocation: '/login',
    redirect: (context, state) {
      final authState = ref.read(authNotifierProvider);
      final isLoggedIn = authState.isLoggedIn;
      final isAuthPage =
          state.matchedLocation == '/login' ||
          state.matchedLocation == '/register';
      final role = authState.role;

      if (!isLoggedIn) {
        return isAuthPage ? null : '/login';
      }

      String homeForRole() {
        if (role == 'admin') return '/admin';
        if (role == 'intake_staff') return '/staff';
        if (role == 'counselor') return '/counselor';
        return '/student';
      }

      if (isAuthPage) return homeForRole();
      if (state.matchedLocation == '/accounts' &&
          role != 'admin' &&
          role != 'counselor') {
        return homeForRole();
      }
      if (state.matchedLocation == '/admin' && role != 'admin') {
        return homeForRole();
      }
      if (state.matchedLocation == '/student' && role != 'student') {
        return homeForRole();
      }
      if (state.matchedLocation == '/staff' && role != 'intake_staff') {
        return homeForRole();
      }
      if (state.matchedLocation == '/counselor' && role != 'counselor') {
        return homeForRole();
      }
      if ((state.matchedLocation == '/analytics' ||
              state.matchedLocation == '/audit') &&
          !{'intake_staff', 'counselor', 'admin'}.contains(role)) {
        return homeForRole();
      }

      return null;
    },
    routes: [
      GoRoute(path: '/login', builder: (context, state) => const LoginScreen()),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      GoRoute(
        path: '/admin',
        builder: (context, state) => const AdminDashboardScreen(),
      ),
      GoRoute(
        path: '/accounts',
        builder: (context, state) => const AccountManagementScreen(),
      ),
      GoRoute(
        path: '/student',
        builder: (context, state) => const StudentDashboardScreen(),
      ),
      GoRoute(
        path: '/staff',
        builder: (context, state) => const StaffDashboardScreen(),
      ),
      GoRoute(
        path: '/counselor',
        builder: (context, state) => const CounselorDashboardScreen(),
      ),
      GoRoute(
        path: '/analytics',
        builder: (context, state) => const AnalyticsDashboardScreen(),
      ),
      GoRoute(
        path: '/audit',
        builder: (context, state) => const AuditLogScreen(),
      ),
    ],
  );

  ref.listen<AuthState>(authNotifierProvider, (previous, next) {
    if (previous?.isLoggedIn != next.isLoggedIn ||
        previous?.role != next.role) {
      router.refresh();
    }
  });
  ref.onDispose(router.dispose);

  return router;
});
