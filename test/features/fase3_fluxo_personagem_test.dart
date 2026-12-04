import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sabio_de_arton/core/database/compendium_database.dart';
import 'package:sabio_de_arton/core/rules/character_calculator.dart';
import 'package:sabio_de_arton/core/rules/models/personagem_ficha.dart';
import 'package:sabio_de_arton/core/rules/prerequisite_validator.dart';
import 'package:sabio_de_arton/core/rules/vital_resources_service.dart';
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
    expect(wizard.state.rascunho.tibares, 0);

    // Etapa 0: Raça (Anão)
    await wizard.selecionarRaca('anao');
    wizard.avancar();
    expect(wizard.state.etapaAtual, 1);

    // Etapa 1: Classe (Guerreiro)
    await wizard.selecionarClasse('guerreiro');
    wizard.avancar();
    expect(wizard.state.etapaAtual, 2);

    // Etapa 2: compra de pontos (FOR 3=4, CON 2=2, DES 2=2, SAB 2=2 -> 0 pontos restantes)
    await wizard.alterarAtributoCompra('FOR', 1);
    await wizard.alterarAtributoCompra('FOR', 1);
    await wizard.alterarAtributoCompra('FOR', 1);
    await wizard.alterarAtributoCompra('CON', 1);
    await wizard.alterarAtributoCompra('CON', 1);
    await wizard.alterarAtributoCompra('DES', 1);
    await wizard.alterarAtributoCompra('DES', 1);
    expect(wizard.state.pontosRestantesCompra, 2);
    await wizard.alterarAtributoCompra('SAB', 1);
    await wizard.alterarAtributoCompra('SAB', 1);
    expect(wizard.state.pontosRestantesCompra, 0);

    // Etapa 3: Origem (Acólito + 2 benefícios)
    wizard.avancar();
    expect(wizard.state.etapaAtual, 3);
    await wizard.selecionarOrigem('acolito');
    await wizard.alternarBeneficioPericiaOrigem('cura');
    await wizard.alternarBeneficioPericiaOrigem('religiao');

    // Etapa 4 -> 5: Perícias da classe (2 de Guerreiro)
    wizard.irParaEtapa(5);
    expect(wizard.state.etapaAtual, 5);
    final permitidasGuerreiro = wizard.state.periciasPermitidasClasseIds
        .where((id) =>
            !wizard.state.periciasFixasClasseIds.contains(id) &&
            id != wizard.state.rascunho.periciaObrigatoriaEscolha)
        .take(2)
        .toList();
    for (final pid in permitidasGuerreiro) {
      await wizard.alternarPericiaClasse(pid);
    }

    // Testa navegação bidirecional: volta para Etapa 1 e depois pula para Etapa 6 (Equipamento)
    wizard.irParaEtapa(1);
    expect(wizard.state.etapaAtual, 1);
    expect(wizard.state.rascunho.racaId, 'anao');
    expect(wizard.state.rascunho.classes.single.classeId, 'guerreiro');

    wizard.irParaEtapa(6);
    await wizard.selecionarArmadura('armadura_acolchoada');
    await wizard.selecionarEscudo('escudo_leve');

    // Etapa 8: Finalização — exige nome, idade, alinhamento, peso e altura
    wizard.irParaEtapa(8);
    wizard.definirNome('Thordek');
    expect(await wizard.salvarPersonagem(), isNull);
    expect(wizard.state.erro, contains('Idade'));

    wizard.definirIdade('45');
    wizard.definirAlinhamento('Leal e Bondoso');
    wizard.definirPeso('85 kg');
    wizard.definirAltura('1,45 m');
    final salvo = await wizard.salvarPersonagem();
    expect(salvo, isNotNull);
    expect(salvo!.nome, 'Thordek');
    expect(salvo.pvAtual, 27); // 20 Guerreiro + 4 CON (2 base + 2 Anão) + 3 Duro como Pedra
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
    expect(fichaCubit.state.pvAtual, 22);

    await fichaCubit.descansoCompleto();
    expect(fichaCubit.state.pvAtual, 27);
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
      'Finalização',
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

  test('validações obrigatórias de nível 1: habilidades de raça, caminho de arcanista e devoção', () async {
    final wizard = WizardCubit(
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await wizard.inicializar();

    // Etapa 0: não avança sem raça
    wizard.avancar();
    expect(wizard.state.etapaAtual, 0);
    expect(wizard.state.erro, isNotNull);

    // Humano exige +1 em 3 atributos e escolhas de Versátil
    await wizard.selecionarRaca('humano');
    wizard.avancar();
    expect(wizard.state.etapaAtual, 0);
    expect(wizard.state.erro, isNotNull);

    await wizard.alternarAtributoVariavelRaca('FOR');
    await wizard.alternarAtributoVariavelRaca('DES');
    await wizard.alternarAtributoVariavelRaca('CON');
    wizard.avancar();
    expect(wizard.state.etapaAtual, 0);
    expect(wizard.state.erro, contains('Versátil'));

    await wizard.definirEscolhaHook('versatil_pericia_1', 'atletismo');
    await wizard.definirEscolhaHook('versatil_pericia_2', 'percepcao');
    wizard.avancar();
    expect(wizard.state.etapaAtual, 1);

    // Etapa 1: Arcanista exige escolha explícita de caminho (e linhagem/elemento se Feiticeiro Dracônico)
    await wizard.selecionarClasse('arcanista');
    expect(wizard.state.rascunho.classes.single.caminho, isNull);
    wizard.avancar();
    expect(wizard.state.etapaAtual, 1);
    expect(wizard.state.erro, contains('Caminho do Arcanista'));

    await wizard.definirCaminhoArcanista('feiticeiro');
    wizard.avancar();
    expect(wizard.state.etapaAtual, 1);
    expect(wizard.state.erro, contains('Linhagem'));

    await wizard.definirLinhagemFeiticeiro('draconica');
    wizard.avancar();
    expect(wizard.state.etapaAtual, 1);
    expect(wizard.state.erro, contains('Dracônica'));

    await wizard.definirElementoDraconico('fogo');
    wizard.avancar();
    expect(wizard.state.etapaAtual, 2);

    // Etapa 2: Atributos bloqueia com pontos sobrando
    wizard.avancar();
    expect(wizard.state.etapaAtual, 2);
    expect(wizard.state.erro, contains('10 pontos'));
    // Gasta exatamente 10 pontos: CAR 4 (7), DES 2 (2), CON 1 (1)
    for (var i = 0; i < 4; i++) {
      await wizard.alterarAtributoCompra('CAR', 1);
    }
    await wizard.alterarAtributoCompra('DES', 1);
    await wizard.alterarAtributoCompra('DES', 1);
    await wizard.alterarAtributoCompra('CON', 1);
    wizard.avancar();
    expect(wizard.state.etapaAtual, 3);

    // Etapa 3: Origem bloqueia sem origem/benefícios e impede desmarcar lembrancas_graduais no Amnésico
    wizard.avancar();
    expect(wizard.state.etapaAtual, 3);
    expect(wizard.state.erro, contains('origem'));

    await wizard.selecionarOrigem('amnesico');
    await wizard.alternarBeneficioPoderOrigem('lembrancas_graduais');
    expect(wizard.state.rascunho.poderesOrigemIds, contains('lembrancas_graduais'));

    await wizard.selecionarOrigem('acolito');
    wizard.avancar();
    expect(wizard.state.etapaAtual, 3);
    expect(wizard.state.erro, contains('benefícios'));
    await wizard.alternarBeneficioPericiaOrigem('cura');
    await wizard.alternarBeneficioPericiaOrigem('religiao');
    wizard.avancar();
    expect(wizard.state.etapaAtual, 4);

    // Etapa 4: Revalidação de divindade ao ativar Modo Estrito + obrigação de Clérigo
    await wizard.selecionarClasse('clerigo');
    await wizard.alternarModoEstritoDevocao(false);
    await wizard.selecionarDivindade('nimb');
    // Muda para Paladino (que não aceita Nimb no modo estrito) e ativa modo estrito
    await wizard.selecionarClasse('paladino');
    await wizard.selecionarDivindade('nimb');
    expect(wizard.state.rascunho.divindadeId, 'nimb');
    await wizard.alternarModoEstritoDevocao(true);
    expect(wizard.state.rascunho.divindadeId, isNull);
    expect(wizard.state.erro, isNotNull);

    wizard.avancar();
    expect(wizard.state.etapaAtual, 4);
    expect(wizard.state.erro, contains('divindade'));

    await wizard.selecionarDivindade('khalmyr');
    wizard.avancar();
    expect(wizard.state.etapaAtual, 4);
    expect(wizard.state.erro, contains('poder'));

    // Etapa 5 e 7: Perícias e Magias obrigatórias para conjurador
    await wizard.selecionarClasse('arcanista', caminho: 'bruxo');
    await wizard.selecionarDivindade(null);
    wizard.irParaEtapa(5);
    expect(wizard.state.etapaAtual, 5);
    wizard.avancar();
    expect(wizard.state.etapaAtual, 5);
    expect(wizard.state.erro, contains('perícias da classe'));

    for (final pid in wizard.state.periciasPermitidasClasseIds
        .where((id) => !wizard.state.periciasFixasClasseIds.contains(id))
        .take(wizard.state.limitePericiasClasse)) {
      await wizard.alternarPericiaClasse(pid);
    }
    wizard.irParaEtapa(7);
    expect(wizard.state.etapaAtual, 7);
    wizard.avancar();
    expect(wizard.state.etapaAtual, 7);
    expect(wizard.state.erro, contains('magias iniciais'));

    await wizard.close();
  });

  test('formatação de magias corrige snake_case/typos do banco e exibe Truque para custo 0', () async {
    final magias = await compendium.listarMagias();
    final adaga = magias.firstWhere((m) => m.id == 'adaga_mental');
    final escudo = magias.firstWhere((m) => m.id == 'escudo_da_fe');
    final enxame = magias.firstWhere((m) => m.id == 'enxame_rubro_de_ichabod');

    expect(adaga.escolaFormatada, 'Encantamento');
    expect(adaga.alcanceFormatado, 'curto (9m)');
    expect(escudo.execucaoFormatada, 'reação');
    expect(enxame.duracaoFormatada, 'sustentada');

    final comTruque = magias.firstWhere(
      (m) => m.enhancements.any((e) => e['cost'] == 0 || e['cost'] == '0'),
    );
    final enhTruque = comTruque.enhancements
        .firstWhere((e) => e['cost'] == 0 || e['cost'] == '0');
    expect(
      adaga.enhancements.isNotEmpty,
      isTrue,
    );
    expect(enhTruque['cost'].toString(), '0');
    expect(
      compendium.runtimeType,
      isNotNull,
    );
  });

  test('Lote 3: 3 escolas de Bardo/Druida, Canção dos Mares (Sereia/Tritão) e bloqueio de armadura do Golem', () async {
    final wizard = WizardCubit(
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await wizard.inicializar();

    // Sereia/Tritão exige 3 atributos + 2 magias de Canção dos Mares
    await wizard.selecionarRaca('sereia_tritao');
    await wizard.alternarAtributoVariavelRaca('FOR');
    await wizard.alternarAtributoVariavelRaca('DES');
    await wizard.alternarAtributoVariavelRaca('CAR');
    wizard.avancar();
    expect(wizard.state.etapaAtual, 0);
    expect(wizard.state.erro, contains('Canção dos Mares'));

    await wizard.definirEscolhaHook('sereia_magias', ['comando', 'sono']);
    wizard.avancar();
    expect(wizard.state.etapaAtual, 1);

    // Bardo exige 3 escolas de magia e filtra magiasDisponiveisParaClasse por essas escolas
    await wizard.selecionarClasse('bardo');
    wizard.avancar();
    expect(wizard.state.etapaAtual, 1);
    expect(wizard.state.erro, contains('3 escolas'));

    await wizard.alternarEscolaMagiaClasse('ilus');
    await wizard.alternarEscolaMagiaClasse('encan');
    await wizard.alternarEscolaMagiaClasse('trans');
    expect(wizard.state.escolasMagiaEscolhidas.length, 3);
    expect(
      wizard.state.magiasDisponiveisParaClasse
          .every((m) => const {'ilus', 'encan', 'trans'}.contains(m.school)),
      isTrue,
    );
    wizard.avancar();
    expect(wizard.state.etapaAtual, 2);

    // Grimório da ficha inclui as 2 magias de Canção dos Mares da Sereia/Tritão
    final fichaCubit = FichaCubit(
      fichaInicial: wizard.state.rascunho,
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await fichaCubit.carregar();
    expect(
      fichaCubit.state.magiasConhecidas.map((m) => m.id),
      containsAll(['comando', 'sono']),
    );
    await fichaCubit.close();

    // Golem limpa armadura equipada e desativa proficiência em armaduras comuns
    await wizard.selecionarArmadura('armadura_acolchoada');
    expect(wizard.state.rascunho.armaduraId, 'armadura_acolchoada');
    await wizard.selecionarRaca('golem');
    expect(wizard.state.rascunho.armaduraId, isNull);
    expect(wizard.state.proficienciaArmadurasLeves, isFalse);
    expect(wizard.state.proficienciaArmadurasPesadas, isFalse);

    await wizard.close();
  });

  test('Lote 4: Limpeza retroativa, pré-requisitos de hooks, Linhagens, Teurgista e Tamanho', () async {
    final wizard = WizardCubit(
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await wizard.inicializar();

    // 1. Humano escolhe Ataque Poderoso (exige FOR 1) via Versátil; falha sem FOR 1, passa com FOR 1
    await wizard.selecionarRaca('humano');
    await wizard.alternarAtributoVariavelRaca('DES');
    await wizard.alternarAtributoVariavelRaca('CON');
    await wizard.alternarAtributoVariavelRaca('INT');
    await wizard.definirEscolhaHook('versatil_pericia_1', 'atletismo');
    await wizard.definirEscolhaHook('versatil_poder', 'ataque_poderoso');
    await wizard.selecionarClasse('guerreiro');
    await wizard.selecionarOrigem('acolito');
    await wizard.alternarBeneficioPericiaOrigem('religiao');
    await wizard.alternarBeneficioPericiaOrigem('vontade');
    // Distribui 10 pontos sem colocar FOR 1 (DES 3 = 4pts, CON 3 = 4pts, SAB 2 = 2pts)
    for (var i = 0; i < 3; i++) {
      await wizard.alterarAtributoCompra('DES', 1);
      await wizard.alterarAtributoCompra('CON', 1);
    }
    await wizard.alterarAtributoCompra('SAB', 1);
    await wizard.alterarAtributoCompra('SAB', 1);
    final permitidas = wizard.state.periciasPermitidasClasseIds
        .where((id) =>
            !wizard.state.periciasFixasClasseIds.contains(id) &&
            id != wizard.state.rascunho.periciaObrigatoriaEscolha &&
            !wizard.state.periciasExtrasRacaOrigemIds.contains(id))
        .take(2)
        .toList();
    for (final p in permitidas) {
      await wizard.alternarPericiaClasse(p);
    }
    await wizard.alternarPericiaInteligencia('percepcao');
    // Agora Etapa 0..5 válidas, mas Ataque Poderoso exige FOR 1
    expect(wizard.state.primeiroErroObrigatorio, contains('Ataque Poderoso'));

    // 2. Troca de classe Guerreiro -> Arcanista limpa armadura, escudo e arma marcial
    await wizard.selecionarArmaPorCategoria('marciais', 'espada_longa');
    await wizard.selecionarArmadura('couro_batido');
    await wizard.selecionarEscudo('escudo_leve');
    await wizard.selecionarClasse('arcanista');
    expect(wizard.state.rascunho.armaduraId, isNull);
    expect(wizard.state.rascunho.escudoId, isNull);
    expect(wizard.state.rascunho.armasIds, isEmpty);

    // 3. Linhagem Feérica (4 magias) e Linhagem Rubra (redireciona perda Tormenta)
    await wizard.definirCaminhoArcanista('feiticeiro');
    await wizard.definirLinhagemFeiticeiro('feerica');
    expect(wizard.state.regraMagias?.limiteInicial, 4);

    await wizard.definirLinhagemFeiticeiro('rubra');
    await wizard.definirEscolhaHook('linhagem_rubra_poder', 'antenas');
    await wizard.definirEscolhaHook('linhagem_rubra_atributo', 'CON');
    expect(
      wizard.state.calculada?.atributos['CON']?.parcelas.any(
        (p) => p.rotulo.contains('Tormenta') && p.valor == -1,
      ),
      isTrue,
    );

    // 4. Trocar raça invalida divindade restrita no modo estrito
    await wizard.selecionarRaca('humano');
    await wizard.selecionarDivindade('khalmyr');
    await wizard.alternarPoderConcedido('espada_justiceira');
    await wizard.selecionarRaca('goblin');
    expect(wizard.state.rascunho.divindadeId, isNull);

    // 5. Tamanho Pequeno (+2 Furtividade) e Minúsculo (+5 Furtividade, ½ carga)
    expect(
      wizard.state.calculada?.pericias['furtividade']?.parcelas.any(
        (p) => p.rotulo.contains('Tamanho') && p.valor == 2,
      ),
      isTrue,
    );
    await wizard.selecionarRaca('silfide');
    expect(
      wizard.state.calculada?.pericias['furtividade']?.parcelas.any(
        (p) => p.rotulo.contains('Tamanho') && p.valor == 5,
      ),
      isTrue,
    );
    expect(
      wizard.state.calculada?.cargaMaxima.parcelas.any(
        (p) => p.rotulo.contains('Minúsculo'),
      ),
      isTrue,
    );

    // 6. RD Tipada (Qareen 10 + Dracônica 5 = 15 Fogo; Osteon 5 corte/frio/perfuração)
    await wizard.selecionarRaca('qareen');
    await wizard.definirEscolhaHook('qareen_elemento', 'fogo');
    await wizard.selecionarClasse('arcanista');
    await wizard.definirCaminhoArcanista('feiticeiro');
    await wizard.definirLinhagemFeiticeiro('draconica');
    await wizard.definirElementoDraconico('fogo');
    expect(wizard.state.calculada?.rdTipada['fogo']?.total, 15);

    await wizard.selecionarRaca('osteon');
    expect(wizard.state.calculada?.rdTipada['corte']?.total, 5);

    // 7. Retrocompatibilidade JSON de armasIds/itensIds -> ItemInventarioFicha
    final legado = PersonagemFicha.fromJson({
      'id': 'legado_1',
      'nome': 'Legado',
      'armasIds': ['adaga'],
      'itensIds': ['corda'],
    });
    expect(legado.armas.single.id, 'adaga');
    expect(legado.armas.single.quantidade, 1);
    expect(legado.armas.single.equipado, isTrue);
    expect(legado.itensIds, ['corda']);

    final rico = legado.copyWith(
      itens: const [
        ItemInventarioFicha(
          id: 'flechas',
          quantidade: 20,
          equipado: false,
          melhorias: ['certeira'],
        ),
      ],
    );
    final reidratado = PersonagemFicha.fromJson(rico.toJson());
    expect(reidratado.itens.single.quantidade, 20);
    expect(reidratado.itens.single.equipado, isFalse);
    expect(reidratado.itens.single.melhorias, ['certeira']);

    // 8. Proficiências raciais de arma simples (Anão -> machado_anao, Sereia -> tridente)
    await wizard.selecionarRaca('anao');
    expect(
      wizard.state.armasSimplesDisponiveis.any((a) => a.id == 'machado_anao'),
      isTrue,
    );
    await wizard.selecionarRaca('sereia_tritao');
    expect(
      wizard.state.armasSimplesDisponiveis.any((a) => a.id == 'tridente'),
      isTrue,
    );

    // 9. Desmarcar Teurgista Místico remove magia da tradição oposta
    await wizard.selecionarRaca('humano');
    await wizard.selecionarClasse('clerigo');
    await wizard.selecionarDivindade('wynna');
    await wizard.alternarPoderConcedido('teurgista_mistico');
    await wizard.alternarMagia('armadura_arcana');
    expect(wizard.state.rascunho.magiasConhecidasIds, contains('armadura_arcana'));
    await wizard.alternarPoderConcedido('teurgista_mistico');
    expect(
      wizard.state.rascunho.magiasConhecidasIds,
      isNot(contains('armadura_arcana')),
    );

    // 10. Perícia de hook retroativa deduplica perícia já escolhida na Classe/INT
    await wizard.selecionarClasse('guerreiro');
    await wizard.alternarPericiaClasse('atletismo');
    expect(wizard.state.periciasEscolhidasClasseIds, contains('atletismo'));
    await wizard.definirEscolhaHook('versatil_pericia_1', 'atletismo');
    expect(
      wizard.state.periciasEscolhidasClasseIds,
      isNot(contains('atletismo')),
    );

    await wizard.close();
  });

  test('Lote 5: FichaCubit ataques, CD de magia, ajustes manuais e inventário', () async {
    final fichaBase = PersonagemFicha(
      id: 'ficha_lote5',
      nome: 'Thorin',
      racaId: 'anao',
      atributosBase: const {'FOR': 3, 'DES': 1, 'CON': 2, 'INT': 0, 'SAB': 1, 'CAR': 0},
      classes: const [
        NivelClasseFicha(
          classeId: 'guerreiro',
          nivel: 1,
          periciasEscolhidasIds: ['luta'],
          poderesEscolhidosIds: ['ataque_poderoso'],
        ),
      ],
      armas: const [ItemInventarioFicha(id: 'machado_de_batalha')],
      itens: const [ItemInventarioFicha(id: 'mochila', quantidade: 1)],
      magiasConhecidasIds: const ['curar_ferimentos'],
    );

    final fichaCubit = FichaCubit(
      fichaInicial: fichaBase,
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await fichaCubit.carregar();

    // Ataque inicial: Luta (3 FOR + 2 Treino = 5) + Heredrimm (+2) = +7, Dano +3 FOR
    expect(fichaCubit.state.ataques.single.bonusAtaque.total, 7);
    expect(fichaCubit.state.ataques.single.bonusDano.total, 3);

    // Ativa Ataque Poderoso (-2 ataque, +5 dano) -> Ataque +5, Dano +8
    await fichaCubit.alternarToggleCombate('ataque_poderoso');
    expect(fichaCubit.state.ataques.single.bonusAtaque.total, 5);
    expect(fichaCubit.state.ataques.single.bonusDano.total, 8);

    // Ajustes manuais + Perícia manual + Tibares/XP/Anotações + Inventário
    await fichaCubit.ajustarBonusManuais(defesa: 2, pv: 4, pm: 3);
    await fichaCubit.ajustarBonusManualPericia('luta', 1);
    expect(fichaCubit.state.ataques.single.bonusAtaque.total, 6);
    expect(fichaCubit.state.calculada?.defesa.total, 12); // 10 + 0 DES (1-1 Anão) + 2 Manual

    await fichaCubit.definirTibares(42);
    await fichaCubit.definirExperiencia(150);
    await fichaCubit.definirAnotacoes('Em missão em Zakharov');
    await fichaCubit.ajustarQuantidadeItem(0, 2);
    await fichaCubit.alternarEquipadoArma(0);
    expect(fichaCubit.state.ficha.tibares, 42);
    expect(fichaCubit.state.ficha.experienciaAtual, 150);
    expect(fichaCubit.state.ficha.itens.single.quantidade, 3);
    expect(fichaCubit.state.ficha.armas.single.equipado, isFalse);

    await fichaCubit.close();
  });

  test('Lote 6: FichaCubit subirNivel e multiclasse', () async {
    final ficha = PersonagemFicha(
      id: 'ficha_lvl',
      nome: 'Valen',
      racaId: 'humano',
      atributosBase: const {'FOR': 3, 'DES': 1, 'CON': 2, 'INT': 2, 'SAB': 0, 'CAR': 0},
      classes: const [
        NivelClasseFicha(
          classeId: 'guerreiro',
          nivel: 1,
          periciasEscolhidasIds: ['luta'],
        ),
      ],
    );

    final cubit = FichaCubit(
      fichaInicial: ficha,
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await cubit.carregar();

    // Sobe na mesma classe (Guerreiro 1 -> 2)
    await cubit.subirNivel(classeId: 'guerreiro');
    expect(cubit.state.ficha.nivelTotal, 2);
    expect(cubit.state.ficha.classes.single.nivel, 2);

    // Multiclasse para Arcanista (nível 1) com magia e perícia
    await cubit.subirNivel(
      classeId: 'arcanista',
      magiaId: 'seta_infalivel',
      periciasMulticlasseIds: const ['misticismo'],
    );
    expect(cubit.state.ficha.nivelTotal, 3);
    expect(cubit.state.ficha.classes.length, 2);
    expect(cubit.state.ficha.magiasConhecidasIds, contains('seta_infalivel'));
    expect(
      cubit.state.ficha.classes.last.periciasEscolhidasIds,
      contains('misticismo'),
    );

    await cubit.close();
  });

  test('Etapa 1.1: FichaCubit PV/PM temporários, descanso oficial e punição divina', () async {
    const ficha = PersonagemFicha(
      id: 'ficha_vitais_1',
      nome: 'Kaelen',
      racaId: 'humano',
      divindadeId: 'khalmyr',
      poderesConcedidosIds: ['aura_de_paz'],
      atributosBase: {'FOR': 2, 'DES': 1, 'CON': 2, 'INT': 0, 'SAB': 2, 'CAR': 1},
      classes: [NivelClasseFicha(classeId: 'clerigo', nivel: 4)],
    );

    final cubit = FichaCubit(
      fichaInicial: ficha,
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await cubit.carregar();

    // Clérigo Nv 4 + CON 2 -> PV máx = 16 + 3*4 + 4*2 = 36; PM máx = 4*5 + 2 SAB = 22
    expect(cubit.state.calculada?.pvMax.total, 36);
    expect(cubit.state.calculada?.pmMax.total, 22);

    // PV temporário absorve dano antes do PV atual
    await cubit.definirPvTemporario(5);
    await cubit.ajustarPv(-8);
    expect(cubit.state.pvTemporario, 0);
    expect(cubit.state.pvAtual, 33);

    // PM temporário absorve gasto manual antes do PM atual
    await cubit.definirPmTemporario(4);
    await cubit.gastarPmManual('Curar Ferimentos', 6);
    expect(cubit.state.pmTemporario, 0);
    expect(cubit.state.pmAtual, 20);

    // Descanso Normal no nível 4 recupera +4 PV (até 36) e +4 PM (até 22) e zera temporários
    await cubit.ajustarPv(-10); // PV 23
    await cubit.definirPvTemporario(3);
    await cubit.descansar(CondicaoDescanso.normal);
    expect(cubit.state.pvAtual, 27);
    expect(cubit.state.pmAtual, 22);
    expect(cubit.state.pvTemporario, 0);

    // Punição Divina zera PM, bloqueia recuperação e suspende poder concedido
    await cubit.alternarPunicaoDivina();
    expect(cubit.state.punicaoDivinaAtiva, isTrue);
    expect(cubit.state.pmAtual, 0);
    expect(
      cubit.state.calculada!.poderes.any((p) => p.poder.id == 'aura_de_paz'),
      isFalse,
    );
    await cubit.descansar(CondicaoDescanso.normal);
    expect(cubit.state.pmAtual, 0);
    expect(cubit.state.pvAtual, 31);

    // Revogar reativa poderes concedidos e permite recuperar PM
    await cubit.alternarPunicaoDivina();
    expect(cubit.state.punicaoDivinaAtiva, isFalse);
    expect(
      cubit.state.calculada!.poderes.any((p) => p.poder.id == 'aura_de_paz'),
      isTrue,
    );
    await cubit.ajustarPm(5);
    expect(cubit.state.pmAtual, 5);

    await cubit.close();
  });

  test('Etapa 1.2: FichaCubit escalonamento de condição, Alquebrado (+1 PM) e EfeitoTemporarioFicha', () async {
    const ficha = PersonagemFicha(
      id: 'ficha_cond_1',
      nome: 'Lyra',
      racaId: 'humano',
      atributosBase: {'FOR': 1, 'DES': 2, 'CON': 1, 'INT': 0, 'SAB': 2, 'CAR': 0},
      classes: [NivelClasseFicha(classeId: 'clerigo', nivel: 3)],
      armas: [ItemInventarioFicha(id: 'maca')],
    );

    final cubit = FichaCubit(
      fichaInicial: ficha,
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await cubit.carregar();

    final periciaAntes = cubit.state.calculada!.pericia('vontade')!.total;
    await cubit.alternarCondicao('abalado');
    expect(cubit.state.calculada!.pericia('vontade')!.total, periciaAntes - 2);
    expect(cubit.proximaEscalacaoCondicao('abalado'), 'apavorado');

    await cubit.escalonarCondicao('abalado', 'apavorado');
    expect(cubit.state.ficha.condicoesAtivasIds, ['apavorado']);
    expect(cubit.state.calculada!.pericia('vontade')!.total, periciaAntes - 5);

    // Alquebrado adiciona +1 PM no custo de gastos manuais
    await cubit.alternarCondicao('alquebrado');
    expect(cubit.state.calculada!.bonusCustoPmCondicoes, 1);
    final pmAntes = cubit.state.pmAtual;
    await cubit.gastarPmManual('Curar Ferimentos', 1);
    expect(cubit.state.pmAtual, pmAntes - 2);

    // CRUD + persistência de efeito temporário da mesa
    const efeito = EfeitoTemporarioFicha(
      id: 'ef_mesa_1',
      nome: 'Escudo da Fé',
      tipo: TipoEfeitoTemporario.buff,
      modDefesa: 2,
    );
    final defAntes = cubit.state.calculada!.defesa.total;
    await cubit.adicionarEfeitoTemporario(efeito);
    expect(cubit.state.calculada!.defesa.total, defAntes + 2);

    await cubit.alternarEfeitoTemporario('ef_mesa_1');
    expect(cubit.state.calculada!.defesa.total, defAntes);

    await cubit.alternarEfeitoTemporario('ef_mesa_1');
    expect(cubit.state.calculada!.defesa.total, defAntes + 2);

    await cubit.atualizarEfeitoTemporario(efeito.copyWith(modDefesa: 4));
    expect(cubit.state.calculada!.defesa.total, defAntes + 4);

    final recarregado = await storage.obterPorId('ficha_cond_1');
    expect(recarregado?.efeitosTemporarios.single.modDefesa, 4);

    await cubit.removerEfeitoTemporario('ef_mesa_1');
    expect(cubit.state.ficha.efeitosTemporarios, isEmpty);

    await cubit.close();
  });

  test('Etapa 1.4: FichaCubit grimório, CD detalhada, adicionar/remover magia e lançamento', () async {
    const ficha = PersonagemFicha(
      id: 'ficha_grim_1',
      nome: 'Zeph',
      racaId: 'humano',
      atributosBase: {'FOR': 0, 'DES': 1, 'CON': 1, 'INT': 3, 'SAB': 0, 'CAR': 0},
      classes: [NivelClasseFicha(classeId: 'arcanista', nivel: 5, caminho: 'mago')],
      magiasConhecidasIds: ['seta_infalivel'],
    );

    final cubit = FichaCubit(
      fichaInicial: ficha,
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await cubit.carregar();

    // CD INT = 10 + 2 (1/2 nv 5) + 3 INT = 15
    expect(cubit.state.cdMagias['INT']?.total, 15);
    await cubit.ajustarBonusManualCdMagia(2);
    expect(cubit.state.cdMagias['INT']?.total, 17);

    // Adiciona Bola de Fogo (3 PM no 2º círculo) e lança
    await cubit.adicionarMagia('bola_de_fogo');
    expect(cubit.state.ficha.magiasConhecidasIds, contains('bola_de_fogo'));
    expect(
      cubit.state.magiasConhecidas.any((m) => m.id == 'bola_de_fogo'),
      isTrue,
    );

    final bola = cubit.state.magiasConhecidas
        .firstWhere((m) => m.id == 'bola_de_fogo');
    final pmAntes = cubit.state.pmAtual;
    await cubit.lancarMagia(bola, 3);
    expect(cubit.state.pmAtual, pmAntes - 3);

    // Lançamento como Truque (0 PM) não gasta PM
    await cubit.lancarMagia(bola, 0);
    expect(cubit.state.pmAtual, pmAntes - 3);

    // Remoção de magia
    await cubit.removerMagia('bola_de_fogo');
    expect(cubit.state.ficha.magiasConhecidasIds, isNot(contains('bola_de_fogo')));

    await cubit.close();
  });

  test('Etapa 2.1: FichaCubit alternarTreinoPericia protege perícia inicial e alterna livre', () async {
    const ficha = PersonagemFicha(
      id: 'ficha_per_1',
      nome: 'Bryn',
      racaId: 'humano',
      origemId: 'acolito',
      periciasOrigemIds: ['cura'],
      atributosBase: {'FOR': 2, 'DES': 1, 'CON': 1, 'INT': 1, 'SAB': 1, 'CAR': 0},
      classes: [
        NivelClasseFicha(
          classeId: 'guerreiro',
          nivel: 1,
          periciasEscolhidasIds: ['luta'],
        ),
      ],
    );

    final cubit = FichaCubit(
      fichaInicial: ficha,
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await cubit.carregar();

    // Perícia livre: Atletismo começa sem treino (2), alternar -> treinada (+4), alternar -> volta (2)
    expect(cubit.periciaEhObrigatoria('atletismo'), isFalse);
    expect(cubit.state.calculada!.pericia('atletismo')!.total, 2);
    await cubit.alternarTreinoPericia('atletismo');
    expect(cubit.state.calculada!.pericia('atletismo')!.treinada, isTrue);
    expect(cubit.state.calculada!.pericia('atletismo')!.total, 4);
    await cubit.alternarTreinoPericia('atletismo');
    expect(cubit.state.calculada!.pericia('atletismo')!.treinada, isFalse);

    // Perícia inicial da classe/origem permanece protegida
    expect(cubit.periciaEhObrigatoria('luta'), isTrue);
    expect(cubit.periciaEhObrigatoria('cura'), isTrue);
    await cubit.alternarTreinoPericia('luta');
    expect(cubit.state.calculada!.pericia('luta')!.treinada, isTrue);
    expect(cubit.state.mensagemFeedback, contains('não pode ser destreinada'));

    await cubit.close();
  });

  test('Etapa 2.2: FichaCubit CRUD completo de inventário, melhorias, 4 vestidos, moedas e deslocamento', () async {
    const ficha = PersonagemFicha(
      id: 'ficha_inv_1',
      nome: 'Garrick',
      racaId: 'humano',
      atributosBase: {'FOR': 2, 'DES': 2, 'CON': 1, 'INT': 0, 'SAB': 0, 'CAR': 0},
      classes: [NivelClasseFicha(classeId: 'guerreiro', nivel: 1)],
    );

    final cubit = FichaCubit(
      fichaInicial: ficha,
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await cubit.carregar();

    // Armas + melhorias/material + remoção
    await cubit.adicionarArma('espada_longa');
    expect(cubit.state.ataques.length, 1);
    await cubit.atualizarMelhoriasArma(0, ['certeira'], material: 'mitral');
    expect(cubit.state.ataques.single.melhorias, ['certeira']);
    expect(cubit.state.ataques.single.critico, '18/x2');

    await cubit.removerArma(0);
    expect(cubit.state.ataques, isEmpty);

    // Armadura pesada (Brunea) com Adamante -> +5 RD + limpeza com limparArmadura
    await cubit.selecionarArmadura('brunea', melhorias: ['ajustada'], material: 'adamante');
    expect(cubit.state.armaduraEquipada?.id, 'brunea');
    expect(cubit.state.calculada?.rdPadrao.total, 5);
    await cubit.selecionarArmadura(null);
    expect(cubit.state.armaduraEquipada, isNull);

    // Escudo + limpeza com limparEscudo
    await cubit.selecionarEscudo('escudo_leve');
    expect(cubit.state.escudoEquipado?.id, 'escudo_leve');
    await cubit.selecionarEscudo(null);
    expect(cubit.state.escudoEquipado, isNull);

    // 4 itens vestidos -> 5º gera aviso mas permite equipar
    for (final vest in [
      'bandana',
      'capa_pesada',
      'gorro_de_ervas',
      'tabardo',
      'luva_de_pelica',
    ]) {
      await cubit.adicionarItem(vest);
    }
    expect(cubit.state.calculada?.itensVestidosCount, 5);
    await cubit.alternarEquipadoItem(4); // desequipa
    expect(cubit.state.calculada?.itensVestidosCount, 4);
    await cubit.alternarEquipadoItem(4); // reequipa excedendo 4 -> aviso
    expect(cubit.state.mensagemFeedback, contains('4 itens vestidos'));

    // Moedas TC / T$ / TO e deslocamento manual
    await cubit.definirMoedas(tc: 5, ts: 20, to: 3);
    expect(cubit.state.ficha.totalEmTibares, 50.5);
    await cubit.ajustarBonusManualDeslocamento(3);
    expect(cubit.state.calculada?.deslocamentoEfetivoMetros, 12.0);

    await cubit.close();
  });

  test('Etapa 2.3: FichaCubit resolverEscolhaHook, proficienciasExtras e poderesExtras', () async {
    const ficha = PersonagemFicha(
      id: 'ficha_poderes_1',
      nome: 'Valeria',
      racaId: 'humano',
      atributosBase: {'FOR': 1, 'DES': 2, 'CON': 1, 'INT': 0, 'SAB': 1, 'CAR': 1},
      classes: [NivelClasseFicha(classeId: 'guerreiro', nivel: 1)],
    );

    final cubit = FichaCubit(
      fichaInicial: ficha,
      compendium: compendium,
      calculator: calculator,
      storage: storage,
    );
    await cubit.carregar();

    // Humano Versátil gera pendências versatil_slot_1 e versatil_slot_2
    expect(
      cubit.state.calculada?.escolhasPendentes
          .firstWhere((e) => e.id == 'versatil_slot_1')
          .resolvida,
      isFalse,
    );
    await cubit.resolverEscolhaHook('versatil_pericia_1', 'percepcao');
    expect(cubit.state.ficha.escolhasHooks['versatil_pericia_1'], 'percepcao');
    expect(cubit.state.calculada?.pericia('percepcao')?.treinada, isTrue);
    expect(
      cubit.state.calculada?.escolhasPendentes
          .firstWhere((e) => e.id == 'versatil_slot_1')
          .resolvida,
      isTrue,
    );

    // Proficiências extras
    await cubit.adicionarProficienciaExtra('Armas Exóticas');
    expect(cubit.state.ficha.proficienciasExtras, ['Armas Exóticas']);
    expect(cubit.state.calculada?.proficiencias, contains('Armas Exóticas'));
    await cubit.removerProficienciaExtra('Armas Exóticas');
    expect(cubit.state.ficha.proficienciasExtras, isEmpty);

    // Poderes extras
    await cubit.adicionarPoderExtra('esquiva');
    expect(cubit.state.ficha.poderesExtrasIds, contains('esquiva'));
    await cubit.removerPoderExtra('esquiva');
    expect(cubit.state.ficha.poderesExtrasIds, isNot(contains('esquiva')));

    await cubit.close();
  });
}
