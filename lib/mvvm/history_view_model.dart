import 'package:flutter/material.dart';

import '../models/paid_challenge_history_item.dart';
import '../services/supabase_service.dart';

// ViewModel do historico: controla carregamento e dados dos desafios pagos.
class HistoryViewModel extends ChangeNotifier {
  HistoryViewModel(this._service);

  final SupabaseService _service;

  List<PaidChallengeHistoryItem> paidChallengeHistory = const [];
  bool isLoadingHistory = false;
  String? errorMessage;

  // Busca o historico de desafios pagos para exibicao na tela.
  Future<void> refreshPaidChallengeHistory() async {
    if (isLoadingHistory) return;

    isLoadingHistory = true;
    errorMessage = null;
    notifyListeners();

    try {
      paidChallengeHistory = await _service.fetchPaidChallengeHistory();
      errorMessage = null;
    } catch (error) {
      errorMessage = error.toString().replaceFirst('Exception: ', '');
    } finally {
      isLoadingHistory = false;
      notifyListeners();
    }
  }
}
