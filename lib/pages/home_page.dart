import 'dart:async';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../mvvm/home_view_model.dart';
import '../themes/app_colors.dart';
import '../widgets/idea_card.dart';
import 'history_page.dart';
import 'profile_page.dart';

// Tela principal: exibe progresso, carta ativa e acoes de saque/pagamento.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  static const routeName = '/';

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final ImagePicker _picker = ImagePicker();
  Timer? _drawResetTimer;
  bool _requestedDrawLimitRefresh = false;
  int _lastShownFeedbackId = 0;

  // Inicializa dados da mesa e inicia o contador do limite de saque.
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<HomeViewModel>().bootstrap();
    });
    _drawResetTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _tickDrawResetCountdown();
    });
  }

  @override
  void dispose() {
    _drawResetTimer?.cancel();
    super.dispose();
  }

  // Atualiza o contador visual e recarrega o limite quando ele expira.
  void _tickDrawResetCountdown() {
    if (!mounted) return;

    final status = context.read<HomeViewModel>().drawLimitStatus;
    if (status == null || status.canDraw) {
      _requestedDrawLimitRefresh = false;
      return;
    }

    if (status.resetAt.difference(DateTime.now()) <= Duration.zero) {
      if (_requestedDrawLimitRefresh) return;
      _requestedDrawLimitRefresh = true;
      context.read<HomeViewModel>().refreshDrawLimit();
      return;
    }

    setState(() {});
  }

  // Monta a mesa principal com status, carta, botoes e feedbacks.
  @override
  Widget build(BuildContext context) {
    final controller = context.watch<HomeViewModel>();
    final progress = controller.userProgress;
    final status = controller.drawLimitStatus;
    final nickname = _currentUserNickname();
    _showPendingFeedback(controller);

    return Scaffold(
      appBar: AppBar(
        title: const Text('PokerIdeias'),
        actions: [
          TextButton.icon(
            onPressed: () async {
              await Supabase.instance.client.auth.signOut();
            },
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sair'),
          ),
        ],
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
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
            children: [
              _GreetingBanner(
                nickname: nickname,
                onProfileChanged: () => setState(() {}),
              ),
              const SizedBox(height: 14),
              _StatsHeader(
                level: progress?.level ?? 1,
                xp: progress?.xpTotal ?? 0,
                streakDays: progress?.streakDays ?? 0,
                drawsRemaining: status?.drawsRemaining ?? 3,
                isLoading: controller.isBootstrapping,
              ),
              const SizedBox(height: 24),
              IdeaCard(
                card: controller.activeCard,
                isRevealed: controller.isCardRevealed,
                onFlipStateChanged: controller.setCardRevealed,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: controller.isLoading ? null : controller.drawCard,
                icon: controller.isLoading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Icon(
                        status?.canDraw == false
                            ? Icons.hourglass_bottom_rounded
                            : Icons.style_rounded,
                      ),
                label: Text(_drawButtonLabel(controller)),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: controller.activeCard == null ||
                        controller.isUploadingProof
                    ? null
                    : () => _handleProofUpload(context),
                icon: controller.isUploadingProof
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.camera_alt_rounded),
                label: Text(
                  controller.isUploadingProof
                      ? 'Enviando prova...'
                      : 'Pagar Aposta com Foto',
                ),
              ),
              const SizedBox(height: 18),
              Text(
                'Regra do cassino: so 3 saques a cada 24 horas. O XP entra apenas apos o upload da prova no bucket proofs.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: AppColors.textMuted,
                      height: 1.5,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // Abre a camera e envia a imagem como prova do desafio ativo.
  Future<void> _handleProofUpload(BuildContext context) async {
    final controller = context.read<HomeViewModel>();

    try {
      final XFile? image = await _picker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
        preferredCameraDevice: CameraDevice.rear,
      );

      if (image == null) {
        _showCasinoToast(
          const CasinoFeedback(
            id: 0,
            type: CasinoFeedbackType.info,
            message: 'Nenhuma imagem foi capturada.',
          ),
        );
        return;
      }

      await controller.uploadProof(image);
    } on Exception catch (_) {
      _showCasinoToast(
        const CasinoFeedback(
          id: 0,
          type: CasinoFeedbackType.error,
          message: 'Problemas na mesa. Verifique sua conexão',
        ),
      );
    }
  }

  // Exibe feedbacks novos emitidos pelo ViewModel apenas uma vez.
  void _showPendingFeedback(HomeViewModel controller) {
    final feedback = controller.latestFeedback;
    if (feedback == null || feedback.id == _lastShownFeedbackId) return;

    _lastShownFeedbackId = feedback.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _showCasinoToast(feedback);
    });
  }

  // Mostra um SnackBar customizado no tema de cassino.
  void _showCasinoToast(CasinoFeedback feedback) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: Colors.transparent,
        elevation: 0,
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 22),
        content: _CasinoToast(feedback: feedback),
      ),
    );
  }

  // Define o nome exibido usando apelido, nome completo, e-mail ou fallback.
  String _currentUserNickname() {
    final user = Supabase.instance.client.auth.currentUser;
    final metadata = user?.userMetadata ?? const <String, dynamic>{};
    final nickname = metadata['display_name'] as String?;
    final fullName = metadata['full_name'] as String?;
    final email = user?.email;

    if (nickname != null && nickname.trim().isNotEmpty) {
      return nickname.trim();
    }
    if (fullName != null && fullName.trim().isNotEmpty) {
      return fullName.trim().split(' ').first;
    }
    if (email != null && email.trim().isNotEmpty) {
      return email.split('@').first;
    }
    return 'jogador';
  }

  // Monta o texto do botao de saque conforme loading e limite diario.
  String _drawButtonLabel(HomeViewModel controller) {
    if (controller.isLoading) return 'Sacando carta...';

    final status = controller.drawLimitStatus;
    if (status != null && !status.canDraw) {
      return 'Baralho reseta em ${_formatResetCountdown(status.resetAt)}';
    }

    return 'Sacar Carta de Desafio';
  }

  // Formata o tempo restante ate o proximo saque permitido.
  String _formatResetCountdown(DateTime resetAt) {
    final remaining = resetAt.difference(DateTime.now());
    if (remaining <= Duration.zero) return '00:00';

    final hours = remaining.inHours;
    final minutes = remaining.inMinutes.remainder(60);
    final seconds = remaining.inSeconds.remainder(60);

    if (hours > 0) {
      return '${_twoDigits(hours)}:${_twoDigits(minutes)}:${_twoDigits(seconds)}';
    }
    return '${_twoDigits(minutes)}:${_twoDigits(seconds)}';
  }

  String _twoDigits(int value) => value.toString().padLeft(2, '0');
}

// Toast visual usado para mensagens de sucesso, aviso, info e erro.
class _CasinoToast extends StatelessWidget {
  const _CasinoToast({required this.feedback});

  final CasinoFeedback feedback;

  @override
  Widget build(BuildContext context) {
    final style = _CasinoToastStyle.from(feedback.type);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: style.background,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: style.border, width: 1.4),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            blurRadius: 18,
            offset: Offset(0, 10),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: style.iconBackground,
                shape: BoxShape.circle,
              ),
              child: Icon(style.icon, color: style.iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                feedback.message,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  height: 1.25,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Mapeia o tipo de feedback para cores e icone do toast.
class _CasinoToastStyle {
  const _CasinoToastStyle({
    required this.background,
    required this.border,
    required this.iconBackground,
    required this.iconColor,
    required this.icon,
  });

  final Color background;
  final Color border;
  final Color iconBackground;
  final Color iconColor;
  final IconData icon;

  factory _CasinoToastStyle.from(CasinoFeedbackType type) {
    switch (type) {
      case CasinoFeedbackType.success:
        return const _CasinoToastStyle(
          background: Color(0xFF3F3312),
          border: AppColors.gold,
          iconBackground: AppColors.gold,
          iconColor: AppColors.surfaceAlt,
          icon: Icons.stars_rounded,
        );
      case CasinoFeedbackType.info:
        return const _CasinoToastStyle(
          background: AppColors.surface,
          border: AppColors.gold,
          iconBackground: Color(0x3349D17D),
          iconColor: AppColors.gold,
          icon: Icons.casino_rounded,
        );
      case CasinoFeedbackType.warning:
        return const _CasinoToastStyle(
          background: Color(0xFF351919),
          border: AppColors.gold,
          iconBackground: Color(0x33E06C75),
          iconColor: AppColors.gold,
          icon: Icons.local_fire_department_rounded,
        );
      case CasinoFeedbackType.error:
        return const _CasinoToastStyle(
          background: AppColors.surfaceAlt,
          border: AppColors.error,
          iconBackground: Color(0x22E06C75),
          iconColor: AppColors.error,
          icon: Icons.report_problem_rounded,
        );
    }
  }
}

// Barra superior da home com saudacao, perfil e atalho para historico.
class _GreetingBanner extends StatelessWidget {
  const _GreetingBanner({
    required this.nickname,
    required this.onProfileChanged,
  });

  final String nickname;
  final VoidCallback onProfileChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.gold),
          ),
          child: IconButton(
            tooltip: 'Abrir perfil',
            onPressed: () async {
              final changed = await Navigator.of(context).push<bool>(
                MaterialPageRoute<bool>(
                  builder: (_) => const ProfilePage(),
                ),
              );
              if (changed == true) {
                onProfileChanged();
              }
            },
            icon: const Icon(Icons.person_rounded),
            color: AppColors.gold,
            style: IconButton.styleFrom(
              backgroundColor: AppColors.surface.withValues(alpha: 0.9),
              fixedSize: const Size(40, 40),
              minimumSize: const Size(40, 40),
              padding: EdgeInsets.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            'Olá, $nickname',
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 10),
        OutlinedButton.icon(
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => const HistoryPage(),
              ),
            );
          },
          icon: const Icon(Icons.leaderboard_rounded, size: 17),
          label: const Text('Historico'),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.gold,
            side: const BorderSide(color: AppColors.gold),
            minimumSize: const Size(118, 40),
            padding: const EdgeInsets.symmetric(horizontal: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ],
    );
  }
}

// Painel de estatisticas do jogador exibido no topo da home.
class _StatsHeader extends StatelessWidget {
  const _StatsHeader({
    required this.level,
    required this.xp,
    required this.streakDays,
    required this.drawsRemaining,
    required this.isLoading,
  });

  final int level;
  final int xp;
  final int streakDays;
  final int drawsRemaining;
  final bool isLoading;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.gold),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Mesa do Jogador',
            style: TextStyle(
              color: AppColors.textPrimary,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 16),
          if (isLoading)
            const LinearProgressIndicator(minHeight: 3)
          else
            Row(
              children: [
                Expanded(child: _StatItem(label: 'Nivel', value: '$level')),
                Expanded(child: _StatItem(label: 'XP', value: '$xp')),
                Expanded(child: _StatItem(label: 'Streak', value: '$streakDays')),
                Expanded(
                  child: _StatItem(label: 'Saques', value: '$drawsRemaining'),
                ),
              ],
            ),
        ],
      ),
    );
  }
}

// Item compacto de estatistica dentro do painel da mesa.
class _StatItem extends StatelessWidget {
  const _StatItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(
            color: AppColors.gold,
            fontWeight: FontWeight.w800,
            fontSize: 22,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(
            color: AppColors.textMuted,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
