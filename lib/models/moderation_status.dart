class ModerationStatus {
  final String uid;
  final String status;
  final String reason;
  final DateTime? suspendedUntil;
  final String suspendedBy;
  final DateTime? mutedUntil;

  const ModerationStatus({
    required this.uid,
    this.status = 'active',
    this.reason = '',
    this.suspendedUntil,
    this.suspendedBy = '',
    this.mutedUntil,
  });

  bool isSuspendedAt(DateTime now) {
    if (status != 'suspended') return false;
    if (suspendedUntil == null) return true;
    return suspendedUntil!.isAfter(now);
  }

  bool get isSuspended => isSuspendedAt(DateTime.now());

  /// Muted by the manager panel: chat is blocked until [mutedUntil].
  bool isMutedAt(DateTime now) =>
      mutedUntil != null && mutedUntil!.isAfter(now);

  bool get isMuted => isMutedAt(DateTime.now());

  String get muteMessage {
    final until = mutedUntil;
    final untilText = until == null
        ? ''
        : ' until ${until.day}/${until.month}/${until.year}';
    return 'You are muted by the safety team$untilText. '
        'You cannot send chat messages while the mute is active.';
  }

  bool get isPermanentBan => status == 'suspended' && suspendedUntil == null;

  /// Stable identity of one ban, so the ban popup shows once per ban
  /// and not again on every moderation stream update.
  String get banKey =>
      '$uid|$status|${suspendedUntil?.toIso8601String() ?? 'permanent'}|'
      '${reason.trim()}';

  String get banTitle =>
      isPermanentBan ? 'Account banned permanently' : 'Account banned';

  String get banUntilText {
    final until = suspendedUntil;
    if (until == null) return 'This ban is permanent.';
    return 'Your account is banned until '
        '${until.day}/${until.month}/${until.year}.';
  }

  String get message {
    final until = suspendedUntil;
    final untilText = until == null
        ? 'until the safety team reviews your account'
        : 'until ${until.day}/${until.month}/${until.year}';
    final reasonText = reason.trim().isEmpty ? '' : ' Reason: $reason';
    return 'Your account is suspended $untilText.$reasonText '
        'You can still contact the manager to appeal.';
  }

  factory ModerationStatus.fromMap(String uid, Map<String, dynamic> data) {
    final until = data['suspendedUntil'];
    final muted = data['mutedUntil'];
    return ModerationStatus(
      uid: uid,
      status: data['status'] as String? ?? 'active',
      reason: data['reason'] as String? ?? '',
      suspendedUntil: until is DateTime ? until : null,
      suspendedBy: data['suspendedBy'] as String? ?? '',
      mutedUntil: muted is DateTime ? muted : null,
    );
  }
}
