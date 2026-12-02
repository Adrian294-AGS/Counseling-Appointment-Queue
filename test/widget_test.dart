import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:sample_app/core/api/api_client.dart';
import 'package:sample_app/features/auth/auth_notifier.dart';
import 'package:sample_app/main.dart';

class _TestAuthNotifier extends AuthNotifier {
  _TestAuthNotifier() : super(ApiClient());

  void signInAsStudent() {
    state = const AuthState(isLoggedIn: true, role: 'student');
  }
}

void main() {
  testWidgets('App loads login screen smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ProviderScope(child: MyApp()));

    // Verify that the login screen is displayed.
    expect(find.text('Welcome Back'), findsOneWidget);
    expect(
      find.text('Sign in to request counseling appointments'),
      findsOneWidget,
    );
  });

  testWidgets('Redirects to the role dashboard after authentication', (
    WidgetTester tester,
  ) async {
    final authNotifier = _TestAuthNotifier();
    await tester.pumpWidget(
      ProviderScope(
        overrides: [authNotifierProvider.overrideWith((ref) => authNotifier)],
        child: const MyApp(),
      ),
    );

    expect(find.text('Welcome Back'), findsOneWidget);

    authNotifier.signInAsStudent();
    await tester.pump();
    await tester.pump();

    expect(find.text('My Appointments'), findsOneWidget);
  });
}
