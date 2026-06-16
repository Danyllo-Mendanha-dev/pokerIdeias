import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../mvvm/profile_view_model.dart';
import '../themes/app_colors.dart';

// Tela de perfil: exibe e permite editar nome e apelido do usuario.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _nicknameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _syncControllersWithUser();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nicknameController.dispose();
    super.dispose();
  }

  // Monta o formulario em modo leitura ou edicao.
  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProfileViewModel>();
    final displayName = viewModel.displayName;
    final fullName = viewModel.fullName;
    final email = viewModel.email;
    final nickname = viewModel.nickname;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          onPressed: () => Navigator.of(context).pop(viewModel.hasChanges),
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: const Text('Perfil'),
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
          child: Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: AppColors.surface.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: AppColors.gold),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 58,
                            height: 58,
                            decoration: const BoxDecoration(
                              color: AppColors.gold,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.person_rounded,
                              color: AppColors.surfaceAlt,
                              size: 32,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  viewModel.isEditing
                                      ? _nicknameController.text.trim()
                                      : nickname,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppColors.textPrimary,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                const Text(
                                  'Jogador PokerIdeias',
                                  style: TextStyle(
                                    color: AppColors.textMuted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      if (viewModel.isEditing) ...[
                        _ProfileTextField(
                          controller: _nameController,
                          icon: Icons.badge_rounded,
                          label: 'Nome',
                          validator: viewModel.validateName,
                          onChanged: (_) => viewModel.markChanged(),
                        ),
                        const SizedBox(height: 14),
                        _ProfileTextField(
                          controller: _nicknameController,
                          icon: Icons.casino_rounded,
                          label: 'Apelido na mesa',
                          validator: viewModel.validateNickname,
                          onChanged: (_) => viewModel.markChanged(),
                        ),
                      ] else ...[
                        _ProfileField(
                          icon: Icons.badge_rounded,
                          label: 'Nome',
                          value: fullName.isEmpty ? 'Nao informado' : fullName,
                        ),
                        const SizedBox(height: 14),
                        _ProfileField(
                          icon: Icons.casino_rounded,
                          label: 'Apelido na mesa',
                          value: displayName.isEmpty
                              ? 'Nao informado'
                              : displayName,
                        ),
                      ],
                      const SizedBox(height: 14),
                      _ProfileField(
                        icon: Icons.mail_rounded,
                        label: 'E-mail',
                        value: email,
                      ),
                      if (viewModel.errorMessage != null) ...[
                        const SizedBox(height: 16),
                        Text(
                          viewModel.errorMessage!,
                          style: const TextStyle(
                            color: AppColors.error,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                      const SizedBox(height: 24),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed:
                                  viewModel.isSaving ? null : _handleCancel,
                              icon: const Icon(Icons.close_rounded),
                              label: const Text('Cancelar'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFFF8E8E),
                                side: const BorderSide(
                                  color: Color(0xFFE06C75),
                                  width: 1.2,
                                ),
                                minimumSize: const Size.fromHeight(46),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: ElevatedButton.icon(
                              onPressed: viewModel.isSaving
                                  ? null
                                  : _handleEditOrSave,
                              icon: viewModel.isSaving
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: AppColors.surfaceAlt,
                                      ),
                                    )
                                  : Icon(
                                      viewModel.isEditing
                                          ? Icons.save_rounded
                                          : Icons.edit_rounded,
                                    ),
                              label: Text(
                                viewModel.isEditing ? 'Salvar' : 'Editar',
                              ),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFB88924),
                                foregroundColor: AppColors.surfaceAlt,
                                minimumSize: const Size.fromHeight(46),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Sincroniza os campos com os metadados atuais do usuario logado.
  void _syncControllersWithUser() {
    final viewModel = context.read<ProfileViewModel>();
    _nameController.text = viewModel.fullName;
    _nicknameController.text = viewModel.displayName;
  }

  // Cancela a edicao atual ou fecha a tela quando nao ha edicao ativa.
  void _handleCancel() {
    final viewModel = context.read<ProfileViewModel>();

    if (!viewModel.isEditing) {
      Navigator.of(context).pop(viewModel.hasChanges);
      return;
    }

    _syncControllersWithUser();
    viewModel.cancelEditing();
  }

  // Alterna para edicao ou salva os metadados atualizados no Supabase Auth.
  Future<void> _handleEditOrSave() async {
    final viewModel = context.read<ProfileViewModel>();

    if (!viewModel.isEditing) {
      viewModel.startEditing();
      return;
    }

    if (!_formKey.currentState!.validate()) return;

    final saved = await viewModel.saveProfile(
      name: _nameController.text,
      nickname: _nicknameController.text,
    );

    if (!mounted) return;
    if (saved) {
      _syncControllersWithUser();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Perfil atualizado.')),
      );
    }
  }
}

// Campo editavel usado no formulario de perfil.
class _ProfileTextField extends StatelessWidget {
  const _ProfileTextField({
    required this.controller,
    required this.icon,
    required this.label,
    required this.validator,
    required this.onChanged,
  });

  final TextEditingController controller;
  final IconData icon;
  final String label;
  final String? Function(String?) validator;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      textCapitalization: TextCapitalization.words,
      style: const TextStyle(
        color: AppColors.textPrimary,
        fontWeight: FontWeight.w800,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: AppColors.textMuted),
        prefixIcon: Icon(icon, color: AppColors.gold),
        filled: true,
        fillColor: AppColors.surfaceAlt,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.gold),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.gold),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: AppColors.gold, width: 1.4),
        ),
      ),
      validator: validator,
      onChanged: onChanged,
    );
  }
}

// Linha de informacao somente leitura do perfil.
class _ProfileField extends StatelessWidget {
  const _ProfileField({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: AppColors.gold, size: 22),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  color: AppColors.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                value,
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
