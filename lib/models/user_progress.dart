// Modelo do progresso do usuario dentro da experiencia.
class UserProgress {
  const UserProgress({
    required this.userId,
    required this.xpTotal,
    required this.level,
    required this.streakDays,
    required this.lastCardId,
    required this.lastCompletedAt,
  });

  final String userId;
  final int xpTotal;
  final int level;
  final int streakDays;
  final String? lastCardId;
  final DateTime? lastCompletedAt;

  // Converte o registro de progresso vindo do Supabase.
  factory UserProgress.fromMap(Map<String, dynamic> map) {
    return UserProgress(
      userId: map['user_id'] as String,
      xpTotal: map['xp_total'] as int,
      level: map['level'] as int,
      streakDays: map['streak_days'] as int,
      lastCardId: map['last_card_id'] as String?,
      lastCompletedAt: map['last_completed_at'] == null
          ? null
          : DateTime.parse(map['last_completed_at'] as String),
    );
  }

  // Cria uma copia atualizada preservando os campos nao informados.
  UserProgress copyWith({
    int? xpTotal,
    int? level,
    int? streakDays,
    String? lastCardId,
    bool clearLastCardId = false,
    DateTime? lastCompletedAt,
  }) {
    return UserProgress(
      userId: userId,
      xpTotal: xpTotal ?? this.xpTotal,
      level: level ?? this.level,
      streakDays: streakDays ?? this.streakDays,
      lastCardId: clearLastCardId ? null : lastCardId ?? this.lastCardId,
      lastCompletedAt: lastCompletedAt ?? this.lastCompletedAt,
    );
  }
}
