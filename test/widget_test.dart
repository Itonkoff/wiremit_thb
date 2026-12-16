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
    final verify = find.text('Start');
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
      expect(find.text("Confirm it's you"), findsOneWidget);
      expect(find.text('Wiremit Visa ••••  4417'), findsOneWidget);
      expect(find.text('Rudo Moyo · Expires 08/29'), findsOneWidget);
      expect(find.text('Demo code 123456 · +263 77 *** 4567'), findsOneWidget);
      expect(find.text('Resend code in 0:30'), findsOneWidget);

      final verify = find.widgetWithText(FilledButton, 'Verify and add card');
      expect(tester.widget<FilledButton>(verify).onPressed, isNull);
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pump();
      expect(tester.widget<FilledButton>(verify).onPressed, isNull);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pump();
      expect(find.text("Confirm it's you"), findsOneWidget);

      await tester.tap(find.text('card terms for digital wallets'));
      await tester.pumpAndSettle();
      expect(find.text('Card terms for digital wallets'), findsOneWidget);
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(tester.widget<Checkbox>(find.byType(Checkbox)).value, isFalse);

      await _acceptTerms(tester);
      expect(tester.widget<FilledButton>(verify).onPressed, isNotNull);
      await tester.tap(verify);
      await tester.pump();
      expect(find.text('Adding your card'), findsOneWidget);

      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(find.text('Card added'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();
      expect(find.byType(CardDetailsScreen), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('In Wallet (demo)'), findsOneWidget);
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
    await _acceptTerms(tester);

    await _enterIncorrectCode(tester);
    expect(find.text('Incorrect code. 2 attempts left.'), findsOneWidget);

    await tester.pump(const Duration(seconds: 30));
    await tester.tap(find.text('Resend code'));
    await tester.pumpAndSettle();
    expect(find.text('Resend code in 0:30'), findsOneWidget);
    expect(find.text('Demo code resent.'), findsOneWidget);

    await _enterIncorrectCode(tester);
    expect(find.text('Incorrect code. 1 attempt left.'), findsOneWidget);
    await _enterIncorrectCode(tester);
    expect(find.text('Too many incorrect codes'), findsOneWidget);

    await tester.tap(find.text('Back to Card Details'));
    await tester.pumpAndSettle();
    expect(find.text('Add to Google Wallet'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Not in Wallet'), findsOneWidget);
  }, variant: android);

  testWidgets('An ineligible card stops before terms or verification', (
    tester,
  ) async {
    await _pumpApp(tester, walletEligible: false);
    await _openWalletSetup(tester);

    expect(find.text('Card not eligible'), findsOneWidget);
    expect(find.byType(Checkbox), findsNothing);
    expect(find.byType(TextField), findsNothing);

    final restored = await AppFlowController.create();
    addTearDown(restored.dispose);
    expect(restored.value.walletStatus, WalletStatus.notProvisioned);
  }, variant: android);

  testWidgets(
    'iOS opens Apple Wallet setup and Cancel returns to Card Details',
    (tester) async {
      await _pumpApp(tester);
      await _openWalletSetup(tester, wallet: 'Apple Wallet');
      expect(find.text('Add to Apple Wallet'), findsOneWidget);
      expect(find.text('Add to Google Wallet'), findsNothing);
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(find.byType(CardDetailsScreen), findsOneWidget);
      expect(find.byType(AddToWalletScreen), findsNothing);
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

Future<void> _openWalletSetup(
  WidgetTester tester, {
  String wallet = 'Google Wallet',
}) async {
  final manage = find.text('Manage');
  await tester.ensureVisible(manage);
  await tester.tap(manage);
  await tester.pumpAndSettle();
  expect(find.byType(CardDetailsScreen), findsOneWidget);
  final addToWallet = find.text('Add to $wallet');
  await tester.ensureVisible(addToWallet);
  await tester.tap(addToWallet);
  await tester.pumpAndSettle();
  expect(find.byType(AddToWalletScreen), findsOneWidget);
}

Future<void> _acceptTerms(WidgetTester tester) async {
  await tester.tap(find.byType(Checkbox));
  await tester.pump();
}

Future<void> _enterIncorrectCode(WidgetTester tester) async {
  await tester.enterText(find.byType(TextField), '999999');
  await tester.pump();
  await tester.tap(find.text('Verify and add card'));
  await tester.pumpAndSettle();
}
