// Modelo de um item consolidado no historico de desafios pagos.
class PaidChallengeHistoryItem {
  const PaidChallengeHistoryItem({
    required this.rankPosition,
    required this.playerName,
    required this.cardTitle,
    required this.cardCategory,
    required this.xpReward,
    required this.submittedAt,
    required this.paidChallenges,
    required this.totalXp,
    required this.timesPaid,
  });

  final int rankPosition;
  final String playerName;
  final String cardTitle;
  final String cardCategory;
  final int xpReward;
  final DateTime submittedAt;
  final int paidChallenges;
  final int totalXp;
  final int timesPaid;

  // Converte uma linha do historico retornada pelo Supabase.
  factory PaidChallengeHistoryItem.fromMap(Map<String, dynamic> map) {
    return PaidChallengeHistoryItem(
      rankPosition: map['rank_position'] as int,
      playerName: map['player_name'] as String,
      cardTitle: map['card_title'] as String,
      cardCategory: map['card_category'] as String,
      xpReward: map['xp_reward'] as int,
      submittedAt: DateTime.parse(map['submitted_at'] as String),
      paidChallenges: map['paid_challenges'] as int,
      totalXp: map['total_xp'] as int,
      timesPaid: map['times_paid'] as int? ?? map['paid_challenges'] as int,
    );
  }
}
