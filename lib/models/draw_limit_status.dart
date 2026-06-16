// Modelo do limite de saques permitido para o usuario.
class DrawLimitStatus {
  const DrawLimitStatus({
    required this.drawsUsed,
    required this.drawsRemaining,
    required this.canDraw,
    required this.resetAt,
  });

  final int drawsUsed;
  final int drawsRemaining;
  final bool canDraw;
  final DateTime resetAt;

  // Converte a resposta da funcao remota em status de limite.
  factory DrawLimitStatus.fromMap(Map<String, dynamic> map) {
    return DrawLimitStatus(
      drawsUsed: map['draws_used'] as int,
      drawsRemaining: map['draws_remaining'] as int,
      canDraw: map['can_draw'] as bool,
      resetAt: DateTime.parse(map['reset_at'] as String),
    );
  }
}
