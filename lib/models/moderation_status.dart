class ModerationStatus {
  final String uid;
  final String status;
  final String reason;
  final DateTime? suspendedUntil;
  final String suspendedBy;

  const ModerationStatus({
    required this.uid,
    this.status = 'active',
    this.reason = '',
    this.suspendedUntil,
    this.suspendedBy = '',
  });

  bool isSuspendedAt(DateTime now) {
    if (status != 'suspended') return false;
    if (suspendedUntil == null) return true;
    return suspendedUntil!.isAfter(now);
  }

  bool get isSuspended => isSuspendedAt(DateTime.now());

  String get message {
    final until = suspendedUntil;
    final untilText = until == null
        ? 'until the safety team reviews your account'
        : 'until ${until.day}/${until.month}/${until.year}';
    final reasonText = reason.trim().isEmpty ? '' : ' Reason: $reason';
    return 'Your account is suspended $untilText.$reasonText '
        'You can still contact Team Contacts to appeal.';
  }

  factory ModerationStatus.fromMap(String uid, Map<String, dynamic> data) {
    final until = data['suspendedUntil'];
    return ModerationStatus(
      uid: uid,
      status: data['status'] as String? ?? 'active',
      reason: data['reason'] as String? ?? '',
      suspendedUntil: until is DateTime ? until : null,
      suspendedBy: data['suspendedBy'] as String? ?? '',
    );
  }
}
