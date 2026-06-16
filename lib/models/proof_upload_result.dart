// Resultado do envio de prova e da aplicacao de XP.
class ProofUploadResult {
  const ProofUploadResult({
    required this.proofId,
    required this.publicUrl,
    required this.updatedXp,
    required this.updatedLevel,
    required this.streakDays,
    required this.jackpotAwarded,
    required this.jackpotBonusXp,
  });

  final String proofId;
  final String publicUrl;
  final int updatedXp;
  final int updatedLevel;
  final int streakDays;
  final bool jackpotAwarded;
  final int jackpotBonusXp;

  // Converte a resposta da funcao de pagamento de desafio.
  factory ProofUploadResult.fromMap(Map<String, dynamic> map) {
    return ProofUploadResult(
      proofId: map['proof_id'] as String,
      publicUrl: map['public_url'] as String,
      updatedXp: map['updated_xp'] as int,
      updatedLevel: map['updated_level'] as int,
      streakDays: map['streak_days'] as int,
      jackpotAwarded: map['jackpot_awarded'] as bool,
      jackpotBonusXp: map['jackpot_bonus_xp'] as int,
    );
  }
}
