enum IdentityStatus { unverified, pendingReview, verified, rejected }

enum WalletStatus { notProvisioned, provisioning, active, suspended }

class AppFlowState {
  final IdentityStatus identityStatus;
  final WalletStatus walletStatus;
  final String? identityFailureReason;
  final String? walletFailureReason;

  const AppFlowState({
    this.identityStatus = IdentityStatus.unverified,
    this.walletStatus = WalletStatus.notProvisioned,
    this.identityFailureReason,
    this.walletFailureReason,
  });

  bool get isIdentityComplete => identityStatus == IdentityStatus.verified;
  bool get isWalletReady => walletStatus == WalletStatus.active;
  bool get canTransact => isIdentityComplete && isWalletReady;

  AppFlowState copyWith({
    IdentityStatus? identityStatus,
    WalletStatus? walletStatus,
    String? identityFailureReason,
    bool clearIdentityError = false,
    String? walletFailureReason,
    bool clearWalletError = false,
  }) {
    return AppFlowState(
      identityStatus: identityStatus ?? this.identityStatus,
      walletStatus: walletStatus ?? this.walletStatus,
      identityFailureReason: clearIdentityError
          ? null
          : (identityFailureReason ?? this.identityFailureReason),
      walletFailureReason: clearWalletError
          ? null
          : (walletFailureReason ?? this.walletFailureReason),
    );
  }
}
