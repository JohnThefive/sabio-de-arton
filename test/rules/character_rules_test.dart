import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:sabio_de_arton/core/database/compendium_database.dart';
import 'package:sabio_de_arton/core/rules/character_calculator.dart';
import 'package:sabio_de_arton/core/rules/models/personagem_ficha.dart';
import 'package:sabio_de_arton/core/rules/prerequisite_validator.dart';
import 'package:sabio_de_arton/core/rules/regras_atributos.dart';
import 'package:sabio_de_arton/data/compendium/compendium_repository.dart';
import 'package:sabio_de_arton/data/compendium/models/compendium_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  Database? db;
  late CompendiumRepository compendium;
  late CharacterCalculator calculator;
  const validator = PrerequisiteValidator();

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    db = await CompendiumDatabase.openFile('assets/db/tormenta20.sqlite3');
    compendium = CompendiumRepository(db!);
    calculator = CharacterCalculator(compendium);
  });

  tearDownAll(() async {
    await db?.close();
  });

  group('RegrasAtributos (Tormenta20 JdA)', () {
    test('compra de 10 pontos calcula custos e devolução de -1 corretamente', () {
      // FOR 3 (4), DES 2 (2), CON 2 (2), INT 0 (0), SAB 2 (2), CAR -1 (-1) => total 9, sobra 1
      final dist = {
        'FOR': 3,
        'DES': 2,
        'CON': 2,
        'INT': 0,
        'SAB': 2,
        'CAR': -1,
      };
      expect(RegrasAtributos.calcularCustoTotal(dist), 9);
      expect(RegrasAtributos.pontosRestantes(dist), 1);
      expect(RegrasAtributos.compraEhValida(dist), isTrue);

      final estourado = {
        'FOR': 4, // 7
        'DES': 3, // 4 -> total 11 (estoura 10)
        'CON': 0,
        'INT': 0,
        'SAB': 0,
        'CAR': 0,
      };
      expect(RegrasAtributos.pontosRestantes(estourado), -1);
      expect(RegrasAtributos.compraEhValida(estourado), isFalse);
    });

    test('rolagem 4d6 drop menor sempre garante soma >= 6', () {
      for (var seed = 0; seed < 50; seed++) {
        final kit = RegrasAtributos.gerarKitRolagem(random: Random(seed));
        expect(kit.length, 6);
        expect(kit.reduce((a, b) => a + b), greaterThanOrEqualTo(6));
      }
    });
  });

  group('PersonagemFicha JSON round-trip', () {
    test('serializa e desserializa preservando escolhas e estado de mesa', () {
      const original = PersonagemFicha(
        id: 'char_1',
        nome: 'Thordek',
        racaId: 'anao',
        origemId: 'acolito',
        classes: [
          NivelClasseFicha(
            classeId: 'guerreiro',
            nivel: 2,
            periciasEscolhidasIds: ['luta', 'fortitude'],
            poderesEscolhidosIds: ['esquiva'],
          ),
        ],
        atributosBase: {'FOR': 3, 'DES': 2, 'CON': 2, 'INT': 0, 'SAB': 1, 'CAR': -1},
        escolhasHooks: {'deformidade_pericias': ['furtividade']},
        poderesAtivosToggles: {'ataque_poderoso': true},
        condicoesAtivasIds: ['abalado'],
      );

      final restored = PersonagemFicha.fromJson(original.toJson());
      expect(restored.id, original.id);
      expect(restored.nome, original.nome);
      expect(restored.racaId, 'anao');
      expect(restored.classes.single.nivel, 2);
      expect(restored.escolhasHooks['deformidade_pericias'], ['furtividade']);
      expect(restored.poderesAtivosToggles['ataque_poderoso'], isTrue);
      expect(restored.condicoesAtivasIds, ['abalado']);
    });
  });

  group('Fichas reais do livro T20 JdA', () {
    test('Anão Guerreiro Nível 1 com Esquiva e pré-requisito DES 1', () async {
      final ficha = const PersonagemFicha(
        id: 'anao_guerreiro',
        nome: 'Thordek',
        racaId: 'anao',
        classes: [
          NivelClasseFicha(
            classeId: 'guerreiro',
            nivel: 1,
            periciasEscolhidasIds: ['luta', 'fortitude'],
          ),
        ],
        // DES base 2 - 1 (Anão) = 1 -> atende Esquiva (DES 1)!
        // CON base 2 + 2 (Anão) = 4
        atributosBase: {'FOR': 3, 'DES': 2, 'CON': 2, 'INT': 0, 'SAB': 1, 'CAR': -1},
        poderesExtrasIds: ['esquiva'],
        armaduraId: 'armadura_acolchoada', // +1 Defesa, 0 penalidade
        escudoId: 'escudo_leve', // +1 Defesa, -1 penalidade
      );

      final calc = await calculator.calcular(ficha);

      expect(calc.atributo('FOR'), 3);
      expect(calc.atributo('DES'), 1);
      expect(calc.atributo('CON'), 4);
      expect(calc.atributo('SAB'), 2);
      expect(calc.deslocamentoMetros.total, 6);

      // PV: 20 (Guerreiro nv1) + 4 (CON) + 3 (Duro como Pedra) = 27
      expect(calc.pvMax.total, 27);
      // PM: 3 (Guerreiro nv1)
      expect(calc.pmMax.total, 3);
      // Defesa: 10 + 1 (DES) + 1 (Armadura) + 1 (Escudo) + 2 (Esquiva) = 15
      expect(calc.defesa.total, 15);
      // Reflexos: 0 (½ nv) + 1 (DES) + 2 (Esquiva) = 3
      expect(calc.pericia('reflexos')!.total, 3);
      // Luta (treinada): 0 + 3 (FOR) + 2 (treino) = 5
      expect(calc.pericia('luta')!.total, 5);
      // Furtividade (penalidade de armadura -1 do escudo leve): 0 + 1 (DES) - 1 = 0
      expect(calc.pericia('furtividade')!.total, 0);

      // Ataque Especial vem automaticamente no nível 1 de Guerreiro!
      expect(
        calc.togglesCombate.any((t) => t.poderId == 'ataque_especial'),
        isTrue,
      );

      // Pré-requisito de Esquiva (DES 1) rejeita se DES base cair para 1 (DES final = 0)
      final semDes = ficha.copyWith(
        atributosBase: {'FOR': 3, 'DES': 1, 'CON': 2, 'INT': 0, 'SAB': 1, 'CAR': -1},
        poderesExtrasIds: const [],
      );
      final calcSemDes = await calculator.calcular(semDes);
      final esquivaEntry = (await compendium.obterPoder('esquiva'))!;
      final eleg = validator.validar(
        ficha: semDes,
        calculada: calcSemDes,
        poder: esquivaEntry,
      );
      expect(eleg.ehElegivel, isFalse);
      expect(eleg.pendencias.single.descricao, 'DES 1');
    });

    test('Lefou com Deformidade: escalona Carapaça sem perder Carisma na troca', () async {
      // Caso 1: Deformidade escolhe +2 em furtividade + troca 2º bônus por Carapaça
      final lefouBase = const PersonagemFicha(
        id: 'lefou_1',
        nome: 'Kael',
        racaId: 'lefou',
        classes: [NivelClasseFicha(classeId: 'guerreiro', nivel: 1)],
        atributosBase: {'FOR': 2, 'DES': 2, 'CON': 1, 'INT': 0, 'SAB': 0, 'CAR': 1},
        escolhasHooks: {
          'deformidade_pericias': ['furtividade'],
          'deformidade_poder_tormenta': 'carapaca',
        },
      );

      final calc1 = await calculator.calcular(lefouBase);
      // 1 poder da Tormenta (carapaca) + 1 bônus de perícia da Deformidade = 2
      expect(calc1.totalPoderesTormentaEscalonamento, 2);
      // Carapaça veio via Deformidade -> isenta de perda de Carisma!
      expect(calc1.perdaCarismaTormenta, 0);
      // CAR base 1 + (-1 Lefou) - 0 perda = 0
      expect(calc1.atributo('CAR'), 0);
      // Furtividade: 0 + 2 (DES) + 2 (Deformidade) = 4
      expect(calc1.pericia('furtividade')!.total, 4);
      // Defesa: 10 + 2 (DES) + 1 (Carapaça: 1 + (2-1)~/2 = 1) = 13
      expect(calc1.defesa.total, 13);
      // Ambos os slots da Deformidade estão resolvidos
      expect(calc1.escolhasPendentes.every((e) => e.resolvida), isTrue);

      // Caso 2: Adiciona Antenas como poder normal -> agora são 3 poderes da Tormenta!
      final lefouComAntenas = lefouBase.copyWith(
        poderesExtrasIds: ['antenas'],
      );
      final calc2 = await calculator.calcular(lefouComAntenas);
      expect(calc2.totalPoderesTormentaEscalonamento, 3);
      // Apenas Antenas conta para perda de CAR -> perde 1 de Carisma
      expect(calc2.perdaCarismaTormenta, 1);
      expect(calc2.atributo('CAR'), -1);
      // Carapaça escala para +2 Defesa (1 + (3-1)~/2 = 2) -> Defesa 14
      expect(calc2.defesa.total, 14);
      // Antenas escala para +2 em Iniciativa, Percepção e Vontade
      expect(calc2.pericia('percepcao')!.total, 2);
    });

    test('Humano com Versátil: +1 em 3 atributos livres e slots de escolha', () async {
      final humano = const PersonagemFicha(
        id: 'humano_1',
        nome: 'Alden',
        racaId: 'humano',
        atributosVariaveisRaca: ['FOR', 'CON', 'SAB'],
        classes: [NivelClasseFicha(classeId: 'guerreiro', nivel: 1)],
        atributosBase: {'FOR': 2, 'DES': 1, 'CON': 1, 'INT': 0, 'SAB': 1, 'CAR': 0},
        escolhasHooks: {
          'versatil_pericia_1': 'atletismo',
          'versatil_poder': 'esquiva',
        },
      );

      final calc = await calculator.calcular(humano);
      expect(calc.atributo('FOR'), 3);
      expect(calc.atributo('CON'), 2);
      expect(calc.atributo('SAB'), 2);
      expect(calc.pericia('atletismo')!.treinada, isTrue);
      // Esquiva veio pelo slot 2 de Versátil -> +2 Defesa (10 + 1 DES + 2 Esquiva = 13)
      expect(calc.defesa.total, 13);
      expect(calc.escolhasPendentes.every((e) => e.resolvida), isTrue);
    });

    test('Armadura Pesada + Linha Encouraçado + Toggles + Condições Oficiais', () async {
      final tanque = const PersonagemFicha(
        id: 'tanque_1',
        nome: 'Balthazar',
        racaId: 'humano',
        classes: [
          NivelClasseFicha(
            classeId: 'guerreiro',
            nivel: 6,
            poderesEscolhidosIds: [
              'encouracado',
              'inexpugnavel',
              'estilo_de_arma_e_escudo',
              'combate_defensivo',
              'vitalidade',
            ],
          ),
        ],
        atributosBase: {'FOR': 3, 'DES': 3, 'CON': 2, 'INT': 1, 'SAB': 0, 'CAR': 0},
        armaduraId: 'armadura_completa', // pesada: +10 Defesa
        escudoId: 'escudo_pesado', // +2 Defesa
        poderesAtivosToggles: {'combate_defensivo': true},
        condicoesAtivasIds: ['vulneravel', 'abalado'],
      );

      final calc = await calculator.calcular(tanque);
      expect(calc.destrezaLimitadaPorArmaduraPesada, isTrue);

      // Defesa: 10 (base) + 0 (DES bloqueada) + 10 (Completa) + 2 (Escudo Pesado)
      //       + 2 (Encouraçado) + 2 (Inexpugnável) + 2 (Estilo Arma e Escudo)
      //       + 5 (Combate Defensivo ativo) - 2 (Vulnerável) = 31
      expect(calc.defesa.total, 31);

      // PV: 20 + 5*5 (Guerreiro nv6 = 45) + 2*6 (CON = 12) + 1*6 (Vitalidade = 6) = 63
      expect(calc.pvMax.total, 63);

      // Fortitude: 3 (½ nv) + 2 (CON) + 2 (Inexpugnável) + 2 (Vitalidade) - 2 (Abalado) = 7
      expect(calc.pericia('fortitude')!.total, 7);

      // Verifica classificação explícita de um poder manual com PM
      final poderManualPm = await compendium.obterPoder('ataque_extra');
      expect(poderManualPm, isNotNull);
      expect(poderManualPm!.hookTier, HookTier.manualOnly);
    });

    test('Lote 1: PM atributo-chave, passivos raciais/classe de nível 1 e Briga do Lutador', () async {
      // Elfo Arcanista (Mago) INT 3 (+2 Elfo = 5) -> PM = 6 + 5 (INT) + 1 (Sangue Mágico) = 12
      final elfoMago = const PersonagemFicha(
        id: 'elfo_mago',
        nome: 'Aelar',
        racaId: 'elfo',
        classes: [NivelClasseFicha(classeId: 'arcanista', nivel: 1, caminho: 'mago')],
        atributosBase: {'FOR': 0, 'DES': 1, 'CON': 0, 'INT': 3, 'SAB': 1, 'CAR': 0},
      );
      final calcElfo = await calculator.calcular(elfoMago);
      expect(calcElfo.pmMax.total, 12);
      expect(calcElfo.pericia('percepcao')!.total, 3); // SAB 1 + 2 Sentidos Élficos

      // Feiticeiro Dracônico CAR 3 -> PV = 8 + 0 CON + 3 CAR = 11; PM = 6 + 3 CAR = 9
      final feiticeiro = const PersonagemFicha(
        id: 'feiticeiro_drac',
        nome: 'Ignis',
        racaId: 'humano',
        classes: [NivelClasseFicha(classeId: 'arcanista', nivel: 1, caminho: 'feiticeiro')],
        linhagemFeiticeiro: 'draconica',
        elementoDraconico: 'fogo',
        atributosBase: {'FOR': 0, 'DES': 1, 'CON': 0, 'INT': 0, 'SAB': 0, 'CAR': 3},
      );
      final calcFeit = await calculator.calcular(feiticeiro);
      expect(calcFeit.pvMax.total, 11);
      expect(calcFeit.pmMax.total, 9);

      // Nobre (Autoconfiança CAR 3 > DES 1) + Golem (Chassi +2 Def, -2 pen armadura)
      final nobreGolem = const PersonagemFicha(
        id: 'nobre_golem',
        nome: 'Aurelius',
        racaId: 'golem',
        classes: [NivelClasseFicha(classeId: 'nobre', nivel: 1)],
        atributosBase: {'FOR': 0, 'DES': 1, 'CON': 0, 'INT': 0, 'SAB': 0, 'CAR': 4}, // CAR 4 - 1 Golem = 3
      );
      final calcNobre = await calculator.calcular(nobreGolem);
      expect(calcNobre.defesa.total, 15); // 10 + 3 CAR (Autoconfiança) + 2 Chassi
      expect(calcNobre.penalidadeArmaduraTotal, 2);

      // Lutador nível 1 recebe habilidade Briga na ficha
      final lutador = const PersonagemFicha(
        id: 'lutador_1',
        nome: 'Ryu',
        racaId: 'humano',
        classes: [NivelClasseFicha(classeId: 'lutador', nivel: 1)],
      );
      final calcLutador = await calculator.calcular(lutador);
      expect(calcLutador.poderes.any((p) => p.poder.id == 'briga'), isTrue);
    });
  });
}
