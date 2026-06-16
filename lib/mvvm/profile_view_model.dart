import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// ViewModel do perfil: controla edicao, validacao e update dos metadados.
class ProfileViewModel extends ChangeNotifier {
  ProfileViewModel(this._supabase);

  final SupabaseClient _supabase;

  bool isEditing = false;
  bool isSaving = false;
  bool hasChanges = false;
  String? errorMessage;

  User? get currentUser => _supabase.auth.currentUser;

  Map<String, dynamic> get metadata =>
      currentUser?.userMetadata ?? const <String, dynamic>{};

  String get fullName => metadataValue('full_name');

  String get displayName => metadataValue('display_name');

  String get email => currentUser?.email ?? 'E-mail nao informado';

  String get nickname =>
      displayName.isNotEmpty ? displayName : email.split('@').first;

  // Le uma chave de metadados como texto limpo.
  String metadataValue(String key) {
    final value = metadata[key];
    if (value is String) return value.trim();
    return '';
  }

  // Ativa o modo de edicao.
  void startEditing() {
    isEditing = true;
    errorMessage = null;
    notifyListeners();
  }

  // Marca alteracao em campos editaveis e atualiza a UI.
  void markChanged() {
    hasChanges = true;
    notifyListeners();
  }

  // Cancela a edicao atual sem salvar.
  void cancelEditing() {
    isEditing = false;
    errorMessage = null;
    notifyListeners();
  }

  // Salva nome e apelido nos metadados do Supabase Auth.
  Future<bool> saveProfile({
    required String name,
    required String nickname,
  }) async {
    isSaving = true;
    errorMessage = null;
    notifyListeners();

    try {
      final updatedMetadata = Map<String, dynamic>.from(metadata);
      updatedMetadata['full_name'] = name.trim();
      updatedMetadata['display_name'] = nickname.trim();

      await _supabase.auth.updateUser(
        UserAttributes(data: updatedMetadata),
      );

      isEditing = false;
      hasChanges = true;
      return true;
    } on AuthException catch (error) {
      errorMessage = error.message;
      return false;
    } catch (_) {
      errorMessage = 'Nao foi possivel atualizar o perfil.';
      return false;
    } finally {
      isSaving = false;
      notifyListeners();
    }
  }

  // Valida o nome completo informado no perfil.
  String? validateName(String? value) {
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Informe seu nome.';
    if (name.length < 2) return 'Nome muito curto.';
    return null;
  }

  // Valida o apelido exibido na mesa.
  String? validateNickname(String? value) {
    final nickname = value?.trim() ?? '';
    if (nickname.isEmpty) return 'Informe seu apelido.';
    if (nickname.length < 2) return 'Apelido muito curto.';
    return null;
  }
}
