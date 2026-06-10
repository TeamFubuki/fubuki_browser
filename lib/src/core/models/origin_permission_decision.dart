enum BrowserPermission {
  pointerLock('pointerLock');

  const BrowserPermission(this.storageKey);

  final String storageKey;

  static BrowserPermission? fromStorageKey(String? value) {
    for (final permission in BrowserPermission.values) {
      if (permission.storageKey == value) {
        return permission;
      }
    }
    return null;
  }
}

enum PermissionDecision {
  allow('allow'),
  deny('deny');

  const PermissionDecision(this.storageKey);

  final String storageKey;

  static PermissionDecision? fromStorageKey(String? value) {
    for (final decision in PermissionDecision.values) {
      if (decision.storageKey == value) {
        return decision;
      }
    }
    return null;
  }
}

class OriginPermissionDecision {
  const OriginPermissionDecision({
    required this.origin,
    required this.permission,
    required this.decision,
    required this.updatedAt,
  });

  final String origin;
  final BrowserPermission permission;
  final PermissionDecision decision;
  final DateTime updatedAt;

  Map<String, Object?> toMap() {
    return {
      'origin': origin,
      'permission': permission.storageKey,
      'decision': decision.storageKey,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory OriginPermissionDecision.fromMap(Map<String, Object?> map) {
    return OriginPermissionDecision(
      origin: map['origin'] as String? ?? '',
      permission: BrowserPermission.fromStorageKey(
            map['permission'] as String?,
          ) ??
          BrowserPermission.pointerLock,
      decision: PermissionDecision.fromStorageKey(
            map['decision'] as String?,
          ) ??
          PermissionDecision.deny,
      updatedAt: DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }
}
