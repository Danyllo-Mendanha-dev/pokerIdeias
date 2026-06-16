import 'dart:typed_data';

import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../config/app_exception.dart';
import '../models/challenge_card.dart';
import '../models/draw_limit_status.dart';
import '../models/paid_challenge_history_item.dart';
import '../models/proof_upload_result.dart';
import '../models/user_progress.dart';

// Camada de dados: centraliza chamadas ao Supabase e converte respostas em modelos.
class SupabaseService {
  SupabaseService(this._client);

  static const _userProgressSelect =
      'user_id, xp_total, level, streak_days, last_card_id, last_completed_at';

  final SupabaseClient _client;

  // Busca no banco o status atual do limite diario de saques.
  Future<DrawLimitStatus> getDrawLimitStatus() async {
    final response = await _client.rpc('get_draw_limit_status');
    final payload = (response as List<dynamic>).first as Map<String, dynamic>;
    return DrawLimitStatus.fromMap(payload);
  }

  // Sorteia uma nova carta ativa usando a funcao remota do Supabase.
  Future<ChallengeCard> fetchRandomCard() async {
    final response = await _client.rpc('get_random_card');
    final payload = (response as List<dynamic>).first as Map<String, dynamic>;
    return ChallengeCard.fromMap(payload);
  }

  // Carrega o historico consolidado de desafios pagos do usuario.
  Future<List<PaidChallengeHistoryItem>> fetchPaidChallengeHistory() async {
    _requireUserId();
    final response = await _client.rpc(
      'get_paid_challenge_history',
      params: {'p_limit': 50},
    );
    final rows = response as List<dynamic>;
    return rows
        .map(
          (row) => PaidChallengeHistoryItem.fromMap(
            row as Map<String, dynamic>,
          ),
        )
        .toList();
  }

  // Registra o saque da carta e salva essa carta como o desafio ativo.
  Future<void> saveDrawRecord({required String cardId}) async {
    final userId = _requireUserId();
    await _client.from('user_draws').insert({
      'user_id': userId,
      'card_id': cardId,
    });
    await _saveLastCardId(userId: userId, cardId: cardId);
  }

  // Recupera a ultima carta ativa que ainda nao recebeu prova de pagamento.
  Future<ChallengeCard?> fetchActiveUnpaidCard() async {
    final userId = _requireUserId();
    final progress = await _fetchExistingUserProgress(userId) ??
        await _createAndFetchUserProgress(userId);
    final cardId = progress['last_card_id'] as String?;

    if (cardId == null) return null;

    final latestDraw = await _client
        .from('user_draws')
        .select('drawn_at')
        .eq('user_id', userId)
        .eq('card_id', cardId)
        .order('drawn_at', ascending: false)
        .limit(1)
        .maybeSingle();

    if (latestDraw == null) {
      await _clearLastCardId(userId);
      return null;
    }

    final proof = await _client
        .from('proofs')
        .select('id')
        .eq('user_id', userId)
        .eq('card_id', cardId)
        .gte('submitted_at', latestDraw['drawn_at'] as String)
        .limit(1)
        .maybeSingle();

    if (proof != null) {
      await _clearLastCardId(userId);
      return null;
    }

    final card = await _client
        .from('cards')
        .select('id, title, description, category, xp_reward, is_active')
        .eq('id', cardId)
        .eq('is_active', true)
        .maybeSingle();

    if (card == null) {
      await _clearLastCardId(userId);
      return null;
    }

    return ChallengeCard.fromMap(card);
  }

  // Busca ou cria o progresso do usuario autenticado.
  Future<UserProgress> fetchUserProgress() async {
    final userId = _requireUserId();
    final response = await _fetchExistingUserProgress(userId) ??
        await _createAndFetchUserProgress(userId);
    return UserProgress.fromMap(response);
  }

  // Consulta o registro de progresso existente, sem criar dados novos.
  Future<Map<String, dynamic>?> _fetchExistingUserProgress(String userId) async {
    final response = await _client
        .from('user_progress')
        .select(_userProgressSelect)
        .eq('user_id', userId)
        .maybeSingle();
    return response;
  }

  // Cria o progresso inicial do usuario e retorna o registro criado.
  Future<Map<String, dynamic>> _createAndFetchUserProgress(String userId) async {
    return _client
        .from('user_progress')
        .insert({'user_id': userId})
        .select(_userProgressSelect)
        .single();
  }

  // Atualiza o ID da ultima carta sacada no progresso do usuario.
  Future<void> _saveLastCardId({
    required String userId,
    required String cardId,
  }) async {
    await _client.from('user_progress').upsert({
      'user_id': userId,
      'last_card_id': cardId,
    });
  }

  // Remove a carta ativa quando ela nao existe mais ou ja foi paga.
  Future<void> _clearLastCardId(String userId) async {
    await _client
        .from('user_progress')
        .update({'last_card_id': null}).eq('user_id', userId);
  }

  // Envia a prova para o Storage e aplica XP pela funcao remota.
  Future<ProofUploadResult> uploadProof(
    XFile image, {
    required String cardId,
  }) async {
    final userId = _requireUserId();
    final Uint8List imageBytes = await image.readAsBytes();
    final fileName =
        '$userId/${DateTime.now().millisecondsSinceEpoch}.png';

    await _client.storage.from('proofs').uploadBinary(
          fileName,
          imageBytes,
          fileOptions: const FileOptions(
            upsert: false,
            contentType: 'image/png',
          ),
        );

    final publicUrl = _client.storage.from('proofs').getPublicUrl(fileName);

    final response = await _client.rpc(
      'submit_proof_and_apply_xp',
      params: {
        'p_card_id': cardId,
        'p_public_url': publicUrl,
      },
    );

    final payload = (response as List<dynamic>).first as Map<String, dynamic>;
    return ProofUploadResult.fromMap(payload);
  }

  // Garante que existe usuario logado antes de acessar dados protegidos.
  String _requireUserId() {
    final userId = _client.auth.currentUser?.id;
    if (userId == null) {
      throw const AppException('Usuario nao autenticado no Supabase.');
    }
    return userId;
  }
}
