import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/paid_challenge_history_item.dart';
import '../mvvm/history_view_model.dart';
import '../themes/app_colors.dart';

// Tela de historico: lista os desafios ja pagos pelo usuario.
class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key});

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  // Carrega o historico assim que a tela termina o primeiro frame.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HistoryViewModel>().refreshPaidChallengeHistory();
    });
  }

  // Monta a lista com loading, estado vazio ou cards de historico.
  @override
  Widget build(BuildContext context) {
    final controller = context.watch<HistoryViewModel>();
    final history = controller.paidChallengeHistory;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Historico'),
      ),
      body: SafeArea(
        child: DecoratedBox(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppColors.background,
                Color(0xFF071C14),
              ],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
          ),
          child: RefreshIndicator(
            onRefresh: controller.refreshPaidChallengeHistory,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              children: [
                const Text(
                  'Meu Historico',
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Desafios que voce ja pagou.',
                  style: TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 18),
                if (controller.isLoadingHistory)
                  const LinearProgressIndicator(minHeight: 3)
                else if (history.isEmpty)
                  const _EmptyHistory()
                else
                  for (final item in history) ...[
                    _HistoryItemCard(item: item),
                    const SizedBox(height: 12),
                  ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// Card que resume um desafio pago no historico.
class _HistoryItemCard extends StatelessWidget {
  const _HistoryItemCard({required this.item});

  final PaidChallengeHistoryItem item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.8)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.gold,
              shape: BoxShape.circle,
            ),
            child: Text(
              '${item.timesPaid}X',
              style: const TextStyle(
                color: AppColors.surfaceAlt,
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.playerName,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.textPrimary,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.cardTitle,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    const _HistoryChip(
                      icon: Icons.check_circle_rounded,
                      label: 'Pago',
                    ),
                    _HistoryChip(
                      icon: Icons.casino_rounded,
                      label: item.cardCategory,
                    ),
                    _HistoryChip(
                      icon: Icons.emoji_events_rounded,
                      label: '${item.totalXp} XP total',
                    ),
                    _HistoryChip(
                      icon: Icons.check_circle_rounded,
                      label: '${item.timesPaid}x sacada',
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// Etiqueta visual para metadados do item de historico.
class _HistoryChip extends StatelessWidget {
  const _HistoryChip({
    required this.icon,
    required this.label,
  });

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: AppColors.gold.withValues(alpha: 0.55)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: AppColors.gold, size: 15),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}

// Estado vazio exibido quando nao ha desafios pagos.
class _EmptyHistory extends StatelessWidget {
  const _EmptyHistory();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.88),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.gold),
      ),
      child: const Text(
        'Voce ainda nao pagou nenhum desafio.',
        style: TextStyle(
          color: AppColors.textMuted,
          fontWeight: FontWeight.w700,
          height: 1.4,
        ),
      ),
    );
  }
}
