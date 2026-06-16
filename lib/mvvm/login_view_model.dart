import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

// Resultado da submissao do formulario de autenticacao.
enum LoginSubmitResult {
  authenticated,
  needsEmailConfirmation,
  failed,
}

// ViewModel do login: controla modo, loading, validacoes e autenticacao.
class LoginViewModel extends ChangeNotifier {
  LoginViewModel(this._supabase);

  final SupabaseClient _supabase;

  bool isLoginMode = true;
  bool isSubmitting = false;
  String? errorMessage;

  // Alterna entre login e cadastro, limpando erro anterior.
  void toggleMode() {
    isLoginMode = !isLoginMode;
    errorMessage = null;
    notifyListeners();
  }

  // Autentica um usuario existente com e-mail e senha.
  Future<void> signIn({
    required String email,
    required String password,
  }) async {
    await _supabase.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  // Cria uma conta e salva nome/apelido nos metadados do usuario.
  Future<void> signUp({
    required String name,
    required String nickname,
    required String email,
    required String password,
  }) async {
    await _supabase.auth.signUp(
      email: email.trim(),
      password: password,
      data: {
        'full_name': name.trim(),
        'display_name': nickname.trim(),
      },
    );
  }

  // Executa login ou cadastro conforme o modo atual.
  Future<LoginSubmitResult> submit({
    required String name,
    required String nickname,
    required String email,
    required String password,
  }) async {
    if (isSubmitting) return LoginSubmitResult.failed;

    isSubmitting = true;
    errorMessage = null;
    notifyListeners();

    try {
      if (isLoginMode) {
        await signIn(email: email, password: password);
      } else {
        await signUp(
          name: name,
          nickname: nickname,
          email: email,
          password: password,
        );
      }

      if (_supabase.auth.currentUser != null) {
        return LoginSubmitResult.authenticated;
      }
      return LoginSubmitResult.needsEmailConfirmation;
    } on AuthException catch (error) {
      errorMessage = error.message;
      return LoginSubmitResult.failed;
    } catch (_) {
      errorMessage =
          'Nao foi possivel concluir a autenticacao. Tente novamente.';
      return LoginSubmitResult.failed;
    } finally {
      isSubmitting = false;
      notifyListeners();
    }
  }

  // Valida o nome completo no modo cadastro.
  String? validateName(String? value) {
    if (isLoginMode) return null;
    final name = value?.trim() ?? '';
    if (name.isEmpty) return 'Informe seu nome.';
    if (name.length < 2) return 'Nome muito curto.';
    return null;
  }

  // Valida o apelido no modo cadastro.
  String? validateNickname(String? value) {
    if (isLoginMode) return null;
    final nickname = value?.trim() ?? '';
    if (nickname.isEmpty) return 'Informe seu apelido.';
    if (nickname.length < 2) return 'Apelido muito curto.';
    return null;
  }

  // Valida o e-mail usado em login/cadastro.
  String? validateEmail(String? value) {
    final email = value?.trim() ?? '';
    if (email.isEmpty) return 'Informe seu e-mail.';
    if (!email.contains('@')) return 'E-mail invalido.';
    return null;
  }

  // Valida a senha usada em login/cadastro.
  String? validatePassword(String? value) {
    if ((value ?? '').isEmpty) return 'Informe sua senha.';
    if ((value ?? '').length < 6) return 'Use ao menos 6 caracteres.';
    return null;
  }
}
