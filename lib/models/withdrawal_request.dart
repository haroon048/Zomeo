class WithdrawalRequest {
  final String id;
  final String uid;
  final String nickname;
  final int beansAmount;

  /// Coins credited to the Coin Seller portal wallet on a
  /// package withdraw (Coins = Diamonds x 2). 0 on old requests.
  final int coinsAmount;
  final String method;
  final String accountLastDigits;
  final String accountTitle;
  final String status;
  final String adminNote;

  /// Coin Seller account this withdrawal goes through
  /// (20,000 Diamonds = $1). Empty on old requests.
  final String coinSellerUid;
  final String coinSellerName;
  final String coinSellerZomeoId;
  final int feePercent;
  final int feeDiamonds;
  final int netDiamonds;
  final int ownerFeeCoins;
  final DateTime? createdAt;

  const WithdrawalRequest({
    required this.id,
    required this.uid,
    required this.nickname,
    required this.beansAmount,
    this.coinsAmount = 0,
    required this.method,
    required this.accountLastDigits,
    required this.accountTitle,
    required this.status,
    this.adminNote = '',
    this.coinSellerUid = '',
    this.coinSellerName = '',
    this.coinSellerZomeoId = '',
    this.feePercent = 0,
    this.feeDiamonds = 0,
    this.netDiamonds = 0,
    this.ownerFeeCoins = 0,
    this.createdAt,
  });

  static const int minimumBeans = 1000;

  /// Withdraw rate: 20,000 Diamonds = $1.
  static const int diamondsPerDollar = 20000;

  double get usdValue => beansAmount / diamondsPerDollar;
  static const List<String> methods = ['Easypaisa', 'JazzCash', 'Bank'];

  static String? validate({
    required int beansAmount,
    required int availableBeans,
    required String method,
    required String accountLastDigits,
    required String accountTitle,
  }) {
    if (!methods.contains(method)) return 'Choose a payout method.';
    if (beansAmount < minimumBeans) {
      return 'Minimum withdrawal request is $minimumBeans diamonds.';
    }
    if (beansAmount > availableBeans) {
      return 'You do not have enough diamonds for this request.';
    }
    final digits = accountLastDigits.trim();
    if (!RegExp(r'^\d{4}$').hasMatch(digits)) {
      return 'Enter only the last 4 digits of the account.';
    }
    if (accountTitle.trim().length < 3) {
      return 'Enter the account title name.';
    }
    return null;
  }

  factory WithdrawalRequest.fromMap(String id, Map<String, dynamic> data) {
    final created = data['createdAt'];
    return WithdrawalRequest(
      id: id,
      uid: data['uid'] as String? ?? '',
      nickname: data['nickname'] as String? ?? 'Mini Voice Party user',
      beansAmount: (data['beansAmount'] as num?)?.toInt() ?? 0,
      coinsAmount: (data['coinsAmount'] as num?)?.toInt() ?? 0,
      method: data['method'] as String? ?? '',
      accountLastDigits: data['accountLastDigits'] as String? ?? '',
      accountTitle: data['accountTitle'] as String? ?? '',
      status: data['status'] as String? ?? 'pending',
      adminNote: data['adminNote'] as String? ?? '',
      coinSellerUid: data['coinSellerUid'] as String? ?? '',
      coinSellerName: data['coinSellerName'] as String? ?? '',
      coinSellerZomeoId: '${data['coinSellerZomeoId'] ?? ''}',
      feePercent: (data['feePercent'] as num?)?.toInt() ?? 0,
      feeDiamonds: (data['feeDiamonds'] as num?)?.toInt() ?? 0,
      netDiamonds: (data['netDiamonds'] as num?)?.toInt() ?? 0,
      ownerFeeCoins: (data['ownerFeeCoins'] as num?)?.toInt() ?? 0,
      createdAt: created is DateTime ? created : null,
    );
  }
}
