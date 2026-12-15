import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wiremit_thb/core/state/app_flow_controller.dart';
import 'package:wiremit_thb/features/dashboard/dashboard_controller.dart';
import 'package:wiremit_thb/features/identity_verification/identity_verification_screen.dart';
import 'package:wiremit_thb/features/wallet_flow/add_to_wallet_screen.dart';
import 'package:wiremit_thb/features/wallet_flow/card_details_screen.dart';
import 'package:wiremit_thb/main.dart';
import 'package:wm_core/wm_core.dart';
import 'package:wm_ui/theme/theme_controller.dart';

void main() {
  const android = TargetPlatformVariant({TargetPlatform.android});

  testWidgets('Launches identity verification from the dashboard', (
    tester,
  ) async {
    await _pumpApp(tester);
    final verify = find.text('Verify Identity');
    await tester.ensureVisible(verify);
    await tester.tap(verify);
    await tester.pumpAndSettle();

    expect(find.byType(IdentityVerificationScreen), findsOneWidget);
    expect(find.text('Document'), findsOneWidget);
    expect(find.text('Step 1 of 3'), findsOneWidget);
  });

  testWidgets(
    'Adds the card from Card Details and remembers wallet status',
    (tester) async {
      await _pumpApp(tester);
      expect(find.text('Not in Wallet'), findsOneWidget);

      await _openWalletSetup(tester);
      expect(find.text('Confirm your card'), findsOneWidget);
      expect(find.text('Ending in 4417'), findsOneWidget);

      await _openVerification(tester);
      expect(find.text('Resend code in 30s'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      await tester.tap(find.text('Verify Code'));
      await tester.pump();
      expect(find.text('Adding your card'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Card added'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(CardDetailsScreen), findsOneWidget);
      expect(find.text('In Wallet (demo)'), findsOneWidget);
      expect(find.text('Add to Wallet'), findsNothing);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('In Wallet (demo)'), findsOneWidget);
      expect(find.text('Add to Wallet'), findsNothing);
      expect(find.text('Manage'), findsOneWidget);

      final prefs = await SharedPreferences.getInstance();
      await prefs.reload();
      final restored = await AppFlowController.create();
      addTearDown(restored.dispose);
      expect(restored.value.walletStatus, WalletStatus.active);
    },
    variant: android,
  );

  testWidgets('Resend restarts the timer and keeps the wrong-code count', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _openWalletSetup(tester);
    await _openVerification(tester);

    await _enterIncorrectCode(tester);
    expect(find.text('Incorrect code. 2 attempts left.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 30));
    await tester.tap(find.text('Resend code'));
    await tester.pumpAndSettle();
    expect(find.text('Resend code in 30s'), findsOneWidget);
    expect(find.text('Demo code resent.'), findsOneWidget);

    await _enterIncorrectCode(tester);
    expect(find.text('Incorrect code. 1 attempt left.'), findsOneWidget);
    await _enterIncorrectCode(tester);
    expect(find.text('Too many incorrect codes'), findsOneWidget);

    await tester.tap(find.text('Back to Card Details'));
    await tester.pumpAndSettle();
    expect(find.text('Add to Wallet'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Not in Wallet'), findsOneWidget);
  }, variant: android);

  testWidgets('An ineligible card stops before terms or verification', (
    tester,
  ) async {
    await _pumpApp(tester, walletEligible: false);
    await _openWalletSetup(tester);
    await tester.tap(find.text('Preview Google Wallet setup'));
    await tester.pumpAndSettle();

    expect(find.text('Card not eligible'), findsOneWidget);
    expect(find.text('Agree and Continue'), findsNothing);
    expect(find.byType(TextField), findsNothing);

    final restored = await AppFlowController.create();
    addTearDown(restored.dispose);
    expect(restored.value.walletStatus, WalletStatus.notProvisioned);
  }, variant: android);

  testWidgets(
    'iOS uses the Apple Wallet preview action',
    (tester) async {
      await _pumpApp(tester);
      await _openWalletSetup(tester);
      expect(find.text('Preview Apple Wallet setup'), findsOneWidget);
      expect(find.text('Preview Google Wallet setup'), findsNothing);
    },
    variant: const TargetPlatformVariant({TargetPlatform.iOS}),
  );
}

Future<void> _pumpApp(WidgetTester tester, {bool walletEligible = true}) async {
  SharedPreferences.setMockInitialValues({});
  tester.view.physicalSize = const Size(360, 740);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final themeController = await ThemeController.create();
  final flowController = await AppFlowController.create();
  final dashboardController = await DashboardController.create(
    repository: SeededAccountRepository(
      account: SampleDataSeeder.defaultAccount(walletEligible: walletEligible),
      items: const [],
      simulatedLatency: Duration.zero,
    ),
  );
  addTearDown(themeController.dispose);
  addTearDown(flowController.dispose);
  addTearDown(dashboardController.dispose);

  await tester.pumpWidget(
    MyApp(
      themeController: themeController,
      dashboardController: dashboardController,
      flowController: flowController,
    ),
  );
  await tester.pumpAndSettle();
}

Future<void> _openWalletSetup(WidgetTester tester) async {
  await tester.tap(find.text('Add to Wallet'));
  await tester.pumpAndSettle();
  expect(find.byType(CardDetailsScreen), findsOneWidget);
  await tester.tap(find.text('Add to Wallet'));
  await tester.pumpAndSettle();
  expect(find.byType(AddToWalletScreen), findsOneWidget);
}

Future<void> _openVerification(WidgetTester tester) async {
  await tester.tap(find.text('Preview Google Wallet setup'));
  await tester.pumpAndSettle();
  expect(find.text('Wallet terms'), findsOneWidget);
  await tester.tap(find.text('Agree and Continue'));
  await tester.pumpAndSettle();
  expect(find.text('Verify your card'), findsOneWidget);
}

Future<void> _enterIncorrectCode(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField), '999999');
  await tester.pump();
  await tester.tap(find.text('Verify Code'));
  await tester.pumpAndSettle();
}
