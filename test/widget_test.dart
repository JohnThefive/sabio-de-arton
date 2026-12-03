import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sabio_de_arton/core/database/compendium_database.dart';
import 'package:sabio_de_arton/core/rules/character_calculator.dart';
import 'package:sabio_de_arton/data/compendium/compendium_repository.dart';
import 'package:sabio_de_arton/data/storage/personagem_storage_repository.dart';
import 'package:sabio_de_arton/design/theme/t20_theme.dart';
import 'package:sabio_de_arton/features/home/home_cubit.dart';
import 'package:sabio_de_arton/features/home/home_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  testWidgets('HomeScreen renderiza estado vazio com tema T20Contexto.ficha', (
    WidgetTester tester,
  ) async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    late Database db;
    late Directory tempDir;
    late CompendiumRepository compendium;
    late CharacterCalculator calculator;
    late PersonagemStorageRepository storage;
    late HomeCubit homeCubit;

    await tester.runAsync(() async {
      db = await CompendiumDatabase.openFile('assets/db/tormenta20.sqlite3');
      tempDir = await Directory.systemTemp.createTemp('sabio_widget_');
      compendium = CompendiumRepository(db);
      calculator = CharacterCalculator(compendium);
      storage = PersonagemStorageRepository(directory: tempDir);
      homeCubit = HomeCubit(
        storage: storage,
        compendium: compendium,
        calculator: calculator,
      );
      await homeCubit.carregar();
    });

    try {
      await tester.pumpWidget(
        MultiRepositoryProvider(
          providers: [
            RepositoryProvider.value(value: compendium),
            RepositoryProvider.value(value: calculator),
            RepositoryProvider.value(value: storage),
          ],
          child: BlocProvider.value(
            value: homeCubit,
            child: MaterialApp(
              theme: T20Theme.de(T20Contexto.ficha),
              home: const HomeScreen(),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Sábio de Arton'), findsOneWidget);
      expect(find.text('Nenhum personagem salvo'), findsOneWidget);
      expect(find.text('Criar personagem'), findsAtLeastNWidgets(1));
    } finally {
      await tester.runAsync(() async {
        await homeCubit.close();
        await db.close();
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
    }
  });
}
