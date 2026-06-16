import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'mvvm/history_view_model.dart';
import 'mvvm/home_view_model.dart';
import 'mvvm/login_view_model.dart';
import 'mvvm/profile_view_model.dart';
import 'pages/home_page.dart';
import 'pages/login_page.dart';
import 'services/supabase_service.dart';
import 'themes/app_theme.dart';

// Ponto de entrada do app: inicializa Flutter, Supabase e renderiza a raiz.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'https://tqgvtinhheqdhtevqivg.supabase.co',
    anonKey: 'sb_publishable_9VG1J5kvyT64D-Mf8Cfwng_-rdRR9sr',
  );

  runApp(const PokerIdeiasApp());
}

// Widget raiz: registra dependencias e decide a tela inicial pela sessao.
class PokerIdeiasApp extends StatelessWidget {
  const PokerIdeiasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<SupabaseService>(
          create: (_) => SupabaseService(Supabase.instance.client),
        ),
        ChangeNotifierProvider<HomeViewModel>(
          create: (context) => HomeViewModel(context.read<SupabaseService>()),
        ),
        ChangeNotifierProvider<HistoryViewModel>(
          create: (context) => HistoryViewModel(
            context.read<SupabaseService>(),
          ),
        ),
        ChangeNotifierProvider<LoginViewModel>(
          create: (_) => LoginViewModel(Supabase.instance.client),
        ),
        ChangeNotifierProvider<ProfileViewModel>(
          create: (_) => ProfileViewModel(Supabase.instance.client),
        ),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'PokerIdeias',
        theme: AppTheme.darkCasino(),
        // O StreamBuilder já decide qual é a tela inicial (/)
        home: StreamBuilder<AuthState>(
          stream: Supabase.instance.client.auth.onAuthStateChange,
          builder: (context, snapshot) {
            final session = snapshot.data?.session;
            if (session != null) {
              return const HomePage();
            }
            return const LoginPage();
          },
        ),
      ),
    );
  }
}
