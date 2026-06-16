import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_exception.dart';
import '../models/challenge_card.dart';
import '../models/draw_limit_status.dart';
import '../models/proof_upload_result.dart';
import '../models/user_progress.dart';
import '../services/supabase_service.dart';

// ViewModel da Home: controla progresso, carta ativa, saques e envio de prova.
class HomeViewModel extends ChangeNotifier {
  HomeViewModel(this._service);

  final SupabaseService _service;

  UserProgress? userProgress;
  ChallengeCard? activeCard;
  DrawLimitStatus? drawLimitStatus;
  bool isBootstrapping = false;
  bool isLoading = false;
  bool isUploadingProof = false;
  bool isCardRevealed = false;
  String? errorMessage;
  CasinoFeedback? latestFeedback;
  int _feedbackVersion = 0;

  // Inicializa os dados essenciais da Home e restaura uma carta ativa.
  Future<void> bootstrap() async {
    isBootstrapping = true;
    errorMessage = null;
    notifyListeners();

    try {
      await Future.wait([
        refreshProgress(notifyWhenDone: false),
        refreshDrawLimit(notifyWhenDone: false),
      ]);
      await restoreActiveCard(notifyWhenDone: false);
    } finally {
      isBootstrapping = false;
      notifyListeners();
    }
  }

  // Restaura a carta pendente para manter continuidade entre sessoes.
  Future<void> restoreActiveCard({bool notifyWhenDone = true}) async {
    try {
      activeCard = await _service.fetchActiveUnpaidCard();
      isCardRevealed = activeCard != null;
      errorMessage = null;
    } catch (error) {
      errorMessage = _friendlyMessage(error);
    } finally {
      if (notifyWhenDone) notifyListeners();
    }
  }

  // Recarrega XP, nivel, streak e ultimo desafio do usuario.
  Future<void> refreshProgress({bool notifyWhenDone = true}) async {
    try {
      userProgress = await _service.fetchUserProgress();
      errorMessage = null;
    } catch (error) {
      errorMessage = _friendlyMessage(error);
    } finally {
      if (notifyWhenDone) notifyListeners();
    }
  }

  // Atualiza o status do limite de saques.
  Future<void> refreshDrawLimit({bool notifyWhenDone = true}) async {
    try {
      drawLimitStatus = await _service.getDrawLimitStatus();
      errorMessage = null;
    } catch (error) {
      errorMessage = _friendlyMessage(error);
    } finally {
      if (notifyWhenDone) notifyListeners();
    }
  }

  // Sorteia uma carta, registra o saque e atualiza o estado da UI.
  Future<void> drawCard() async {
    if (isLoading) return;

    isLoading = true;
    errorMessage = null;
    isCardRevealed = false;
    notifyListeners();

    try {
      final status = await _service.getDrawLimitStatus();
      drawLimitStatus = status;

      if (!status.canDraw) {
        throw AppException(
          'Limite diario atingido. Voce ja sacou 3 cartas nas ultimas 24 horas.',
        );
      }

      final card = await _service.fetchRandomCard();
      await _service.saveDrawRecord(cardId: card.id);

      activeCard = card;
      isCardRevealed = true;
      drawLimitStatus = await _service.getDrawLimitStatus();
      _emitFeedback(
        CasinoFeedbackType.info,
        'Nova mao distribuida. Boa sorte!',
      );
    } catch (error) {
      errorMessage = _friendlyMessage(error);
      _emitFeedback(_feedbackTypeFor(error), _feedbackMessageFor(error));
    } finally {
      isLoading = false;
      notifyListeners();
    }
  }

  // Mantem o estado de revelacao da carta sincronizado com o widget.
  void setCardRevealed(bool value) {
    if (isCardRevealed == value) return;
    isCardRevealed = value;
    notifyListeners();
  }

  // Envia a prova da carta ativa e aplica a recompensa no progresso local.
  Future<ProofUploadResult?> uploadProof(XFile image) async {
    final card = activeCard;
    if (card == null) {
      errorMessage = 'Nenhuma carta ativa para envio de prova.';
      notifyListeners();
      return null;
    }

    isUploadingProof = true;
    errorMessage = null;
    notifyListeners();

    try {
      final result = await _service.uploadProof(
        image,
        cardId: card.id,
      );
      if (userProgress != null) {
        userProgress = userProgress!.copyWith(
          xpTotal: result.updatedXp,
          level: result.updatedLevel,
          streakDays: result.streakDays,
          clearLastCardId: true,
          lastCompletedAt: DateTime.now(),
        );
      } else {
        await refreshProgress();
      }
      activeCard = null;
      isCardRevealed = false;
      _emitFeedback(
        CasinoFeedbackType.success,
        'Aposta Paga! +${card.xpReward + result.jackpotBonusXp} XP creditados',
      );
      return result;
    } catch (error) {
      errorMessage = _friendlyMessage(error);
      _emitFeedback(_feedbackTypeFor(error), _feedbackMessageFor(error));
      return null;
    } finally {
      isUploadingProof = false;
      notifyListeners();
    }
  }

  // Converte erros tecnicos em mensagens amigaveis para a interface.
  String _friendlyMessage(Object error) {
    if (error is StorageException) {
      return 'Falha ao enviar a imagem. Verifique sua conexao e tente novamente.';
    }
    if (error is AuthException) {
      return 'Sua sessao expirou. Faca login novamente.';
    }
    if (error is PostgrestException) {
      final message = error.message.toLowerCase();
      if (message.contains('challenge already paid') ||
          message.contains('no active challenge to pay')) {
        return 'Esta aposta ja foi paga. Saque uma nova carta para enviar outra prova.';
      }
      if (message.contains('not the active challenge')) {
        return 'Esta carta nao e o desafio ativo. Saque uma nova carta para continuar.';
      }
    }
    return error.toString().replaceFirst('Exception: ', '');
  }

  // Guarda o ultimo feedback emitido para a UI reagir.
  void _emitFeedback(CasinoFeedbackType type, String message) {
    latestFeedback = CasinoFeedback(
      id: ++_feedbackVersion,
      type: type,
      message: message,
    );
  }

  // Define a severidade visual do feedback com base no erro.
  CasinoFeedbackType _feedbackTypeFor(Object error) {
    if (error is AppException &&
        error.message.toLowerCase().contains('limite')) {
      return CasinoFeedbackType.warning;
    }
    return CasinoFeedbackType.error;
  }

  // Define a mensagem curta exibida no toast de feedback.
  String _feedbackMessageFor(Object error) {
    if (_feedbackTypeFor(error) == CasinoFeedbackType.warning) {
      return 'O limite da casa e de 3 cartas por dia. Volte em breve!';
    }
    return 'Problemas na mesa. Verifique sua conexao';
  }
}

// Tipos de feedback exibidos pela interface.
enum CasinoFeedbackType {
  success,
  info,
  warning,
  error,
}

// Evento de feedback consumido pela UI para exibir mensagens ao usuario.
class CasinoFeedback {
  const CasinoFeedback({
    required this.id,
    required this.type,
    required this.message,
  });

  final int id;
  final CasinoFeedbackType type;
  final String message;
}
