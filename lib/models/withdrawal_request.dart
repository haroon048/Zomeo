class WithdrawalRequest {
  final String id;
  final String uid;
  final String nickname;
  final int beansAmount;
  final String method;
  final String accountLastDigits;
  final String accountTitle;
  final String status;
  final String adminNote;
  final DateTime? createdAt;

  const WithdrawalRequest({
    required this.id,
    required this.uid,
    required this.nickname,
    required this.beansAmount,
    required this.method,
    required this.accountLastDigits,
    required this.accountTitle,
    required this.status,
    this.adminNote = '',
    this.createdAt,
  });

  static const int minimumBeans = 1000;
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
      return 'Minimum withdrawal request is $minimumBeans beans.';
    }
    if (beansAmount > availableBeans) {
      return 'You do not have enough beans for this request.';
    }
    final digits = accountLastDigits.trim();
    if (digits.length != 4 || int.tryParse(digits) == null) {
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
      method: data['method'] as String? ?? '',
      accountLastDigits: data['accountLastDigits'] as String? ?? '',
      accountTitle: data['accountTitle'] as String? ?? '',
      status: data['status'] as String? ?? 'pending',
      adminNote: data['adminNote'] as String? ?? '',
      createdAt: created is DateTime ? created : null,
    );
  }
}
