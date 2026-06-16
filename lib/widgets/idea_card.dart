import 'package:flip_card/flip_card.dart';
import 'package:flutter/material.dart';

import '../models/challenge_card.dart';
import '../themes/app_colors.dart';

// Widget da carta de desafio: mostra verso, frente e animacao de revelacao.
class IdeaCard extends StatefulWidget {
  const IdeaCard({
    super.key,
    required this.card,
    required this.isRevealed,
    required this.onFlipStateChanged,
  });

  final ChallengeCard? card;
  final bool isRevealed;
  final ValueChanged<bool> onFlipStateChanged;

  @override
  State<IdeaCard> createState() => _IdeaCardState();
}

class _IdeaCardState extends State<IdeaCard> {
  final GlobalKey<FlipCardState> _flipKey = GlobalKey<FlipCardState>();
  bool _lastRevealState = false;

  @override
  void initState() {
    super.initState();
    _lastRevealState = widget.isRevealed;
  }

  // Sincroniza a animacao de flip quando o estado externo muda.
  @override
  void didUpdateWidget(covariant IdeaCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isRevealed != _lastRevealState) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _flipKey.currentState?.toggleCard();
        }
      });
    }
    _lastRevealState = widget.isRevealed;
  }

  // Monta a carta fechada ou o desafio revelado.
  @override
  Widget build(BuildContext context) {
    final card = widget.card;

    return AspectRatio(
      aspectRatio: 0.72,
      child: FlipCard(
        key: _flipKey,
        flipOnTouch: false,
        speed: 500,
        side: widget.isRevealed ? CardSide.BACK : CardSide.FRONT,
        onFlipDone: widget.onFlipStateChanged,
        front: _CardShell(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: const [
              Text(
                'POKER',
                style: TextStyle(
                  color: AppColors.gold,
                  fontSize: 30,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 5,
                ),
              ),
              SizedBox(height: 16),
              Icon(
                Icons.casino_rounded,
                color: AppColors.textPrimary,
                size: 88,
              ),
              SizedBox(height: 20),
              Text(
                'Toque em "Sacar Carta"',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        back: _CardShell(
          child: card == null
              ? const Center(
                  child: Text(
                    'Nenhum desafio disponível.',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              : Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.gold.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: AppColors.gold),
                        ),
                        child: Text(
                          card.category.toUpperCase(),
                          style: const TextStyle(
                            color: AppColors.gold,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.2,
                          ),
                        ),
                      ),
                      const Spacer(),
                      Text(
                        card.title,
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 28,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        card.description,
                        style: const TextStyle(
                          color: AppColors.textMuted,
                          fontSize: 16,
                          height: 1.5,
                        ),
                      ),
                      const Spacer(),
                      Row(
                        children: [
                          const Icon(
                            Icons.stars_rounded,
                            color: AppColors.gold,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            '${card.xpReward} XP',
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

// Moldura visual padrao usada nos dois lados da carta.
class _CardShell extends StatelessWidget {
  const _CardShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.surface,
            AppColors.surfaceAlt,
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: AppColors.gold, width: 1.4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x33000000),
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}
