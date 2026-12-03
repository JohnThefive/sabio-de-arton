import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sabio_de_arton/core/database/compendium_database.dart';
import 'package:sabio_de_arton/core/rules/character_calculator.dart';
import 'package:sabio_de_arton/core/rules/prerequisite_validator.dart';
import 'package:sabio_de_arton/data/compendium/compendium_repository.dart';
import 'package:sabio_de_arton/data/storage/personagem_storage_repository.dart';
import 'package:sabio_de_arton/features/character_creation/wizard_cubit.dart';
import 'package:sabio_de_arton/features/character_sheet/ficha_cubit.dart';
import 'package:sabio_de_arton/features/home/home_cubit.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  Database? db;
  late CompendiumRepository compendium;
  late CharacterCalculator calculator;
  late Directory tempDir;
  late PersonagemStorageRepository storage;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    db = await CompendiumDatabase.openFile('assets/db/tormenta20.sqlite3');
    compendium = CompendiumRepository(db!);
    calculator = CharacterCalculator(compendium);
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('sabio_test_');
    storage = PersonagemStorageRepository(directory: tempDir);
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      await tempDir.delete(recursive: true);
    }
  });

  tearDownAll(() async {
    await db?.close();
  });

  test('fluxo completo: Wizard bidirecional -> Storage JSON -> HomeCubit -> FichaCubit', () async {
    // 1. Cria personagem no Wizard indo e voltando entre etapas
    final wizard = WizardCubit(
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await wizard.inicializar();
    expect(wizard.state.carregando, isFalse);
    expect(wizard.state.racas.length, 18);
    expect(wizard.state.classes.length, 14);

    // Etapa 0: compra de pontos (FOR 3, CON 2, DES 2 -> sobra 2 pontos)
    await wizard.alterarAtributoCompra('FOR', 1);
    await wizard.alterarAtributoCompra('FOR', 1);
    await wizard.alterarAtributoCompra('FOR', 1);
    await wizard.alterarAtributoCompra('CON', 1);
    await wizard.alterarAtributoCompra('CON', 1);
    await wizard.alterarAtributoCompra('DES', 1);
    await wizard.alterarAtributoCompra('DES', 1);
    expect(wizard.state.pontosRestantesCompra, 2);

    // Avança para Raça e seleciona Anão
    wizard.avancar();
    expect(wizard.state.etapaAtual, 1);
    await wizard.selecionarRaca('anao');

    // Avança para Classe e seleciona Guerreiro
    wizard.avancar();
    expect(wizard.state.etapaAtual, 2);
    await wizard.selecionarClasse('guerreiro');

    // Testa navegação bidirecional: volta para Etapa 1 e depois pula para Etapa 7 (Equipamento)
    wizard.voltar();
    expect(wizard.state.etapaAtual, 1);
    expect(wizard.state.rascunho.racaId, 'anao');
    expect(wizard.state.rascunho.classes.single.classeId, 'guerreiro');

    wizard.irParaEtapa(7);
    await wizard.selecionarArmadura('armadura_acolchoada');
    await wizard.selecionarEscudo('escudo_leve');

    // Etapa 8: Revisão e salvamento
    wizard.irParaEtapa(8);
    wizard.definirNome('Thordek');
    final salvo = await wizard.salvarPersonagem();
    expect(salvo, isNotNull);
    expect(salvo!.nome, 'Thordek');
    expect(salvo.pvAtual, 24); // 20 Guerreiro + 4 CON (2 base + 2 Anão)
    expect(salvo.pmAtual, 3);
    await wizard.close();

    // 2. HomeCubit carrega o personagem salvo em JSON do disco
    final home = HomeCubit(
      storage: storage,
      compendium: compendium,
      calculator: calculator,
    );
    await home.carregar();
    expect(home.state.personagens.length, 1);
    expect(home.state.personagens.single.racaNome, 'Anão');
    expect(home.state.personagens.single.classeResumo, 'Guerreiro 1');
    await home.close();

    // 3. FichaCubit ajusta PV/PM, aplica condição Vulnerável (-2 Defesa) e persiste
    final fichaCubit = FichaCubit(
      fichaInicial: salvo,
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await fichaCubit.carregar();
    final defesaAntes = fichaCubit.state.calculada!.defesa.total;
    await fichaCubit.alternarCondicao('vulneravel');
    expect(fichaCubit.state.calculada!.defesa.total, defesaAntes - 2);

    await fichaCubit.ajustarPv(-5);
    expect(fichaCubit.state.pvAtual, 19);

    await fichaCubit.descansoCompleto();
    expect(fichaCubit.state.pvAtual, 24);
    await fichaCubit.close();

    // Confirma persistência no arquivo JSON
    final recarregado = await storage.obterPorId(salvo.id);
    expect(recarregado, isNotNull);
    expect(recarregado!.condicoesAtivasIds, contains('vulneravel'));
  });

  test('regras do Wizard v2: ordem, assets, Feiticeiro Dracônico, perícias, divindade e magias', () async {
    expect(WizardState.titulosEtapas, [
      'Raça',
      'Classe',
      'Atributos',
      'Origem',
      'Divindade',
      'Perícias',
      'Equipamento',
      'Magias',
      'Personalização',
    ]);

    final wizard = WizardCubit(
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await wizard.inicializar();

    // Poderes resolvidos com nome real (sem snake_case)
    expect(wizard.state.poderesPorId, isNotEmpty);

    // Arcanista -> Feiticeiro -> Dracônica (Fogo) -> limite de 3 magias arcanas
    await wizard.selecionarRaca('aggelus');
    await wizard.selecionarClasse('arcanista');
    await wizard.definirCaminhoArcanista('feiticeiro');
    await wizard.definirLinhagemFeiticeiro('draconica');
    await wizard.definirElementoDraconico('acido');
    expect(wizard.state.rascunho.classes.single.caminho, 'feiticeiro');
    expect(wizard.state.rascunho.linhagemFeiticeiro, 'draconica');
    expect(wizard.state.rascunho.elementoDraconico, 'acido');
    expect(wizard.state.regraMagias?.limiteInicial, 3);

    final arcanas = wizard.state.magiasDisponiveisParaClasse;
    expect(arcanas.length, greaterThanOrEqualTo(4));
    for (var i = 0; i < 4; i++) {
      await wizard.alternarMagia(arcanas[i].id);
    }
    expect(wizard.state.rascunho.magiasConhecidasIds.length, 3);

    // Guerreiro -> escolha obrigatória Luta/Pontaria + 2 da classe + INT extras
    await wizard.selecionarClasse('guerreiro');
    expect(wizard.state.periciasFixasClasseIds, contains('fortitude'));
    expect(wizard.state.periciasEscolhaObrigatoriaOpcoes, containsAll(['luta', 'pontaria']));
    expect(wizard.state.limitePericiasClasse, 2);

    await wizard.alterarAtributoCompra('INT', 1);
    await wizard.alterarAtributoCompra('INT', 1);
    expect(wizard.state.limitePericiasInteligencia, 2);

    final permitidas = wizard.state.periciasPermitidasClasseIds
        .where((id) =>
            !wizard.state.periciasFixasClasseIds.contains(id) &&
            id != wizard.state.rascunho.periciaObrigatoriaEscolha)
        .toList();
    for (var i = 0; i < 4; i++) {
      await wizard.alternarPericiaClasse(permitidas[i]);
    }
    expect(wizard.state.periciasEscolhidasClasseIds.length, 2);

    // Paladino -> bloqueia Nimb no modo estrito, aceita Khalmyr com 2 poderes concedidos
    await wizard.selecionarClasse('paladino');
    expect(wizard.state.devocaoObrigatoria, isTrue);
    expect(wizard.state.limitePoderesConcedidos, 2);
    await wizard.selecionarDivindade('nimb');
    expect(wizard.state.rascunho.divindadeId, isNull);
    expect(wizard.state.erro, isNotNull);

    await wizard.selecionarDivindade('khalmyr');
    expect(wizard.state.rascunho.divindadeId, 'khalmyr');

    // Pré-requisitos no modal de Poder Geral: Ataque com Escudo exige Estilo de Arma e Escudo
    const validator = PrerequisiteValidator();
    final ataqueEscudo = wizard.state.poderesPorId['ataque_com_escudo']!;
    final estiloEscudo = wizard.state.poderesPorId['estilo_de_arma_e_escudo']!;
    final elegAtaque = validator.validar(
      ficha: wizard.state.rascunho,
      calculada: wizard.state.calculada!,
      poder: ataqueEscudo,
      classe: wizard.state.classeSelecionada,
      poderesPorId: wizard.state.poderesPorId,
    );
    expect(elegAtaque.ehElegivel, isFalse);
    expect(elegAtaque.pendencias.first.descricao, contains('Estilo de Arma e Escudo'));

    final elegEstilo = validator.validar(
      ficha: wizard.state.rascunho,
      calculada: wizard.state.calculada!,
      poder: estiloEscudo,
      classe: wizard.state.classeSelecionada,
      poderesPorId: wizard.state.poderesPorId,
    );
    expect(elegEstilo.ehElegivel, isTrue);

    // Validação de divindades com strings plurais/acentuadas do banco + exceção Humano
    await wizard.selecionarRaca('humano');
    await wizard.selecionarClasse('lutador');
    await wizard.selecionarDivindade('allihanna');
    expect(wizard.state.rascunho.divindadeId, 'allihanna');

    await wizard.selecionarRaca('anao');
    await wizard.selecionarClasse('guerreiro');
    await wizard.selecionarDivindade('arsenal');
    expect(wizard.state.rascunho.divindadeId, 'arsenal');

    await wizard.selecionarDivindade('allihanna');
    expect(wizard.state.erro, contains('Raças:'));
    expect(wizard.state.erro, contains('Classes:'));

    await wizard.close();
  });
}
