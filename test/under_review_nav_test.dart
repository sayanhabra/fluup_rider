import 'package:adm_rider/core/config/app_router.dart';
import 'package:adm_rider/core/navigation/bottom_nav_bar.dart';
import 'package:adm_rider/core/shared/const/next_step_enum.dart';
import 'package:adm_rider/core/shared/const/verification_status_enum.dart';
import 'package:adm_rider/core/shared/widgets/toast.dart';
import 'package:adm_rider/modules/auth/models/user_model.dart';
import 'package:adm_rider/modules/auth/providers/auth_provider.dart';
import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

class _UnderReviewAuthNotifier extends AuthNotifier {
  @override
  Future<AuthState> build() async {
    return const AuthAuthenticated(
      accessToken: 'test-token',
      user: UserModel(
        id: 1,
        name: 'New Rider',
        phone: '+919999999999',
        role: 'RIDER',
        verificationStatus: VerificationStatus.underReview,
        nextStep: NextStep.underReview,
      ),
    );
  }
}

void main() {
  testWidgets('Under review rider cannot click non-profile tabs and no error thrown',
      (tester) async {
    final router = GoRouter(
      initialLocation: AppRoutes.profile,
      routes: [
        ShellRoute(
          builder: (context, state, child) => Scaffold(
            body: child,
            bottomNavigationBar: const BottomNavBar(),
          ),
          routes: [
            GoRoute(
              path: AppRoutes.dashboard,
              builder: (_, _) => const Text('Dashboard Page'),
            ),
            GoRoute(
              path: AppRoutes.riderEarnings,
              builder: (_, _) => const Text('Earnings Page'),
            ),
            GoRoute(
              path: AppRoutes.riderDeliveries,
              builder: (_, _) => const Text('Trips Page'),
            ),
            GoRoute(
              path: AppRoutes.profile,
              builder: (_, _) => const Text('Profile Page'),
            ),
          ],
        ),
      ],
    );

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          authNotifierProvider.overrideWith(() => _UnderReviewAuthNotifier()),
        ],
        child: MaterialApp.router(
          routerConfig: router,
          builder: (context, child) => BotToastInit()(context, child),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Profile Page'), findsOneWidget);

    await tester.tap(find.text('Home'));
    await tester.pumpAndSettle();
    expect(find.text('Profile Page'), findsOneWidget);
    expect(find.text('Dashboard Page'), findsNothing);

    await tester.tap(find.text('Trips'));
    await tester.pumpAndSettle();
    expect(find.text('Profile Page'), findsOneWidget);
    expect(find.text('Trips Page'), findsNothing);

    await tester.tap(find.text('Earnings'));
    await tester.pumpAndSettle();
    expect(find.text('Profile Page'), findsOneWidget);
    expect(find.text('Earnings Page'), findsNothing);

    expect(tester.takeException(), isNull);
  });

  testWidgets('AppToast renders cleanly with Material ancestor and bounded width',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        builder: (context, child) => BotToastInit()(context, child),
        navigatorObservers: [BotToastNavigatorObserver()],
        home: Builder(
          builder: (context) => Scaffold(
            body: ElevatedButton(
              onPressed: () {
                AppToast.info(
                  title: 'Test Toast',
                  message: 'No Material error and no overflow',
                  duration: const Duration(milliseconds: 500),
                );
              },
              child: const Text('Show Toast'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Show Toast'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.text('Test Toast'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(seconds: 1));
    await tester.pumpAndSettle();
  });
}
