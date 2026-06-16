// Modelo de uma carta/desafio disponivel para saque.
class ChallengeCard {
  const ChallengeCard({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.xpReward,
    required this.isActive,
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final int xpReward;
  final bool isActive;

  // Converte uma linha do Supabase em ChallengeCard.
  factory ChallengeCard.fromMap(Map<String, dynamic> map) {
    return ChallengeCard(
      id: map['id'] as String,
      title: map['title'] as String,
      description: map['description'] as String,
      category: map['category'] as String,
      xpReward: map['xp_reward'] as int,
      isActive: map['is_active'] as bool? ?? true,
    );
  }
}
