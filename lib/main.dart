import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'core/database/compendium_database.dart';
import 'core/rules/character_calculator.dart';
import 'data/compendium/compendium_repository.dart';
import 'data/storage/personagem_storage_repository.dart';
import 'design/theme/t20_theme.dart';
import 'features/home/home_cubit.dart';
import 'features/home/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final db = await CompendiumDatabase.openFromAsset();
  final compendium = CompendiumRepository(db);
  final calculator = CharacterCalculator(compendium);
  final storage = PersonagemStorageRepository();

  runApp(
    SabioDeArtonApp(
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    ),
  );
}

class SabioDeArtonApp extends StatelessWidget {
  const SabioDeArtonApp({
    super.key,
    required this.compendium,
    required this.calculator,
    required this.storage,
  });

  final CompendiumRepository compendium;
  final CharacterCalculator calculator;
  final PersonagemStorageRepository storage;

  @override
  Widget build(BuildContext context) {
    return MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: compendium),
        RepositoryProvider.value(value: calculator),
        RepositoryProvider.value(value: storage),
      ],
      child: BlocProvider(
        create: (_) => HomeCubit(
          storage: storage,
          compendium: compendium,
          calculator: calculator,
        )..carregar(),
        child: MaterialApp(
          title: 'Sábio de Arton',
          debugShowCheckedModeBanner: false,
          theme: T20Theme.de(T20Contexto.ficha),
          home: const HomeScreen(),
        ),
      ),
    );
  }
}
