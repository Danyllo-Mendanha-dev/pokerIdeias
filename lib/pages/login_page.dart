import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../mvvm/login_view_model.dart';
import 'home_page.dart';

// Tela de autenticacao: alterna entre login e cadastro de usuario.
class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  static const Color _background = Color(0xFF0A2A1B);
  static const Color _surface = Color(0xFF103524);
  static const Color _surfaceAlt = Color(0xFF0D2419);
  static const Color _gold = Color(0xFFC29B40);
  static const Color _white = Colors.white;

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nicknameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _nicknameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // Valida o formulario e executa login ou cadastro conforme o modo atual.
  Future<void> _submit() async {
    final viewModel = context.read<LoginViewModel>();
    if (!_formKey.currentState!.validate() || viewModel.isSubmitting) return;

    final result = await viewModel.submit(
      name: _nameController.text,
      nickname: _nicknameController.text,
      email: _emailController.text,
      password: _passwordController.text,
    );

    if (!mounted) return;
    if (result == LoginSubmitResult.authenticated) {
      Navigator.of(context).pushReplacementNamed(HomePage.routeName);
      return;
    }
    if (result == LoginSubmitResult.needsEmailConfirmation) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Conta criada. Se necessario, confirme seu e-mail para entrar.',
          ),
        ),
      );
    }
  }

  // Monta a tela de entrada com campos e alternancia entre modos.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final viewModel = context.watch<LoginViewModel>();

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _background,
              Color(0xFF06150E),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: _surface.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(color: _gold, width: 1.3),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x40000000),
                      blurRadius: 24,
                      offset: Offset(0, 12),
                    ),
                  ],
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Icon(
                        Icons.casino_rounded,
                        color: _gold,
                        size: 56,
                      ),
                      const SizedBox(height: 18),
                      const Text(
                        'PokerIdeias',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: _white,
                          fontSize: 30,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        viewModel.isLoginMode
                            ? 'Entre para sacar seu proximo desafio.'
                            : 'Crie sua conta e entre na mesa.',
                        textAlign: TextAlign.center,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: _white.withValues(alpha: 0.78),
                          height: 1.5,
                        ),
                      ),
                      const SizedBox(height: 28),
                      if (!viewModel.isLoginMode) ...[
                        TextFormField(
                          controller: _nameController,
                          textCapitalization: TextCapitalization.words,
                          autofillHints: const [AutofillHints.name],
                          style: const TextStyle(color: _white),
                          decoration:
                              _inputDecoration('Nome', Icons.badge_rounded),
                          validator: viewModel.validateName,
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _nicknameController,
                          textCapitalization: TextCapitalization.words,
                          style: const TextStyle(color: _white),
                          decoration: _inputDecoration(
                            'Apelido na mesa',
                            Icons.casino_rounded,
                          ),
                          validator: viewModel.validateNickname,
                        ),
                        const SizedBox(height: 16),
                      ],
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.username],
                        style: const TextStyle(color: _white),
                        decoration: _inputDecoration('E-mail', Icons.person),
                        validator: viewModel.validateEmail,
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: true,
                        autofillHints: const [AutofillHints.password],
                        style: const TextStyle(color: _white),
                        decoration: _inputDecoration('Senha', Icons.lock),
                        validator: viewModel.validatePassword,
                      ),
                      if (viewModel.errorMessage != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          viewModel.errorMessage!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Color(0xFFFF8E8E),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      ElevatedButton(
                        onPressed: viewModel.isSubmitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _gold,
                          foregroundColor: _surfaceAlt,
                          minimumSize: const Size.fromHeight(54),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                          ),
                        ),
                        child: viewModel.isSubmitting
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: _surfaceAlt,
                                ),
                              )
                            : Text(
                                viewModel.isLoginMode
                                    ? 'Entrar'
                                    : 'Criar Conta',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 16,
                                ),
                              ),
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                        onPressed: viewModel.isSubmitting
                            ? null
                            : viewModel.toggleMode,
                        child: Text(
                          viewModel.isLoginMode
                              ? 'Nao tem conta? Cadastre-se'
                              : 'Ja tem conta? Fazer login',
                          style: const TextStyle(
                            color: _white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  // Cria a decoracao padrao dos campos de login/cadastro.
  InputDecoration _inputDecoration(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: _white),
      prefixIcon: Icon(icon, color: _gold),
      filled: true,
      fillColor: _surfaceAlt,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: _gold),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: _gold),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: const BorderSide(color: _gold, width: 1.4),
      ),
    );
  }
}
