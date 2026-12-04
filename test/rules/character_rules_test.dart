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
      expect(restored.pvTemporario, 0);
      expect(restored.pmTemporario, 0);
      expect(restored.punicaoDivinaAtiva, isFalse);

      final comVitais = original.copyWith(
        pvTemporario: 8,
        pmTemporario: 3,
        punicaoDivinaAtiva: true,
        efeitosTemporarios: const [
          EfeitoTemporarioFicha(
            id: 'ef_1',
            nome: 'Inspiração',
            tipo: TipoEfeitoTemporario.buff,
            modAtaque: 2,
            modDano: 2,
            modPericias: 2,
          ),
        ],
      );
      final restoredVitais = PersonagemFicha.fromJson(comVitais.toJson());
      expect(restoredVitais.pvTemporario, 8);
      expect(restoredVitais.pmTemporario, 3);
      expect(restoredVitais.punicaoDivinaAtiva, isTrue);
      expect(restoredVitais.efeitosTemporarios.single.nome, 'Inspiração');
      expect(restoredVitais.efeitosTemporarios.single.modAtaque, 2);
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

    test('Etapa 1.1: multiclasse não duplica atributo-chave em PM e Punição Divina suspende concedidos', () async {
      // Bardo 1 (4 PM + CAR 3) + Paladino 1 (3 PM, mesmo CAR não soma 2x) = 10 PM
      const bardoPaladino = PersonagemFicha(
        id: 'bardo_paladino',
        nome: 'Solarius',
        racaId: 'humano',
        divindadeId: 'marah',
        poderesConcedidosIds: ['aura_de_paz'],
        atributosBase: {'FOR': 1, 'DES': 1, 'CON': 1, 'INT': 0, 'SAB': 0, 'CAR': 3},
        classes: [
          NivelClasseFicha(classeId: 'bardo', nivel: 1),
          NivelClasseFicha(classeId: 'paladino', nivel: 1),
        ],
      );
      final calcNormal = await calculator.calcular(bardoPaladino);
      expect(calcNormal.pmMax.total, 10);
      expect(
        calcNormal.poderes.any((p) => p.poder.id == 'aura_de_paz'),
        isTrue,
      );

      final calcPunido = await calculator.calcular(
        bardoPaladino.copyWith(punicaoDivinaAtiva: true),
      );
      expect(
        calcPunido.poderes.any((p) => p.poder.id == 'aura_de_paz'),
        isFalse,
      );
    });

    test('Etapa 1.2: Caído, Petrificado, Sobrecarregado e Efeitos Temporários integrados', () async {
      final espadas = (await compendium.listarArmas())
          .firstWhere((a) => a.id == 'espada_longa');
      final arco = (await compendium.listarArmas())
          .firstWhere((a) => a.id == 'arco_curto');

      const humanoCaido = PersonagemFicha(
        id: 'humano_caido',
        nome: 'Valeros',
        racaId: 'humano',
        atributosBase: {'FOR': 3, 'DES': 2, 'CON': 1, 'INT': 0, 'SAB': 0, 'CAR': 0},
        classes: [
          NivelClasseFicha(
            classeId: 'guerreiro',
            nivel: 1,
            periciasEscolhidasIds: ['luta', 'pontaria'],
          ),
        ],
        condicoesAtivasIds: ['caido'],
      );
      final calcCaido = await calculator.calcular(humanoCaido);
      expect(calcCaido.defesa.total, 12); // Caído não altera Defesa base
      expect(calcCaido.defesaCondicional['Corpo a corpo'], -5);
      expect(calcCaido.defesaCondicional['À distância'], 5);
      expect(calcCaido.deslocamentoEfetivoMetros, 1.5);

      final atkEspada = calculator.calcularAtaqueArma(
        humanoCaido,
        calcCaido,
        espadas,
      );
      final atkArco = calculator.calcularAtaqueArma(
        humanoCaido,
        calcCaido,
        arco,
      );
      // Luta (3 + 2 = 5) - 5 Caído CaC = 0
      expect(atkEspada.bonusAtaque.total, 0);
      // Pontaria (2 + 2 = 4), sem penalidade de Caído
      expect(atkArco.bonusAtaque.total, 4);

      // Petrificado soma RD +8 e Sobrecarregado aplica +5 pen. armadura e -3m em Humano
      final calcSobre = await calculator.calcular(
        humanoCaido.copyWith(
          condicoesAtivasIds: const ['petrificado', 'sobrecarregado'],
          efeitosTemporarios: const [
            EfeitoTemporarioFicha(
              id: 'bencao',
              nome: 'Bênção',
              modAtaque: 2,
              modDano: 3,
              modDefesa: 2,
              modRd: 2,
            ),
          ],
        ),
      );
      expect(calcSobre.rdPadrao.total, 10); // +8 Petrificado + 2 Bênção
      expect(calcSobre.penalidadeArmaduraTotal, 5);
      expect(calcSobre.deslocamentoEfetivoMetros, 6.0); // 9 - 3 Sobrecarregado
      // Defesa: 10 + 2 DES - 10 Indefeso (Petrificado) + 2 Bênção = 4
      expect(calcSobre.defesa.total, 4);

      final atkComBuff = calculator.calcularAtaqueArma(
        humanoCaido,
        calcSobre,
        espadas,
      );
      expect(atkComBuff.bonusAtaque.total, 7); // 5 Luta + 2 Bênção
      expect(atkComBuff.bonusDano.total, 6); // 3 FOR + 3 Bênção

      // Anão é imune à redução de deslocamento de Sobrecarregado
      final calcAnaoSobre = await calculator.calcular(
        humanoCaido.copyWith(
          racaId: 'anao',
          condicoesAtivasIds: const ['sobrecarregado'],
        ),
      );
      expect(calcAnaoSobre.deslocamentoEfetivoMetros, 6.0);
    });

    test('Etapa 1.3: Acuidade com Arma, penalidade -2 sem proficiência, atributo e RD manuais', () async {
      final florete = (await compendium.listarArmas())
          .firstWhere((a) => a.id == 'florete');
      final espadaLonga = (await compendium.listarArmas())
          .firstWhere((a) => a.id == 'espada_longa');

      const ladino = PersonagemFicha(
        id: 'ladino_acuidade',
        nome: 'Vax',
        racaId: 'humano',
        atributosBase: {'FOR': 0, 'DES': 4, 'CON': 1, 'INT': 1, 'SAB': 0, 'CAR': 0},
        classes: [
          NivelClasseFicha(
            classeId: 'ladino',
            nivel: 1,
            periciasEscolhidasIds: ['luta'],
            poderesEscolhidosIds: ['acuidade_com_arma'],
          ),
        ],
        bonusManualAtributos: {'DES': 1},
        bonusManualRd: 3,
        bonusManualRdTipada: {'fogo': 5},
      );
      final calcLadino = await calculator.calcular(ladino);
      expect(calcLadino.atributo('DES'), 5);
      expect(calcLadino.rdPadrao.total, 3);
      expect(calcLadino.rdTipada['fogo']?.total, 5);

      // Ladino NÃO tem proficiência com armas marciais (florete/espada longa): -2 sem proficiência
      // Florete (ágil) com Acuidade: Luta (0 FOR + 2 Treino = 2) + 5 (DES-FOR) - 2 (sem prof) = 5; Dano +5 DES
      final atkFlorete = calculator.calcularAtaqueArma(ladino, calcLadino, florete);
      expect(atkFlorete.bonusAtaque.total, 5);
      expect(atkFlorete.bonusDano.total, 5);

      // Arcanista com Espada Longa (não ágil, sem proficiência): Luta 2 - 2 (sem prof) = 0
      const mago = PersonagemFicha(
        id: 'mago_sem_prof',
        nome: 'Zed',
        racaId: 'humano',
        atributosBase: {'FOR': 0, 'DES': 4, 'CON': 0, 'INT': 3, 'SAB': 0, 'CAR': 0},
        classes: [
          NivelClasseFicha(
            classeId: 'arcanista',
            nivel: 1,
            caminho: 'mago',
            periciasEscolhidasIds: ['luta'],
          ),
        ],
      );
      final calcMago = await calculator.calcular(mago);
      final atkEspadaMago = calculator.calcularAtaqueArma(mago, calcMago, espadaLonga);
      expect(atkEspadaMago.bonusAtaque.total, 0);
      expect(
        atkEspadaMago.bonusAtaque.parcelas.any((p) => p.rotulo == 'Sem proficiência' && p.valor == -2),
        isTrue,
      );
    });

    test('Etapa 1.4: calcularCdMagia retorna ValorCalculado com esotéricos, Fortalecimento Arcano e manual', () async {
      final mago = const PersonagemFicha(
        id: 'mago_cd',
        nome: 'Aelar',
        racaId: 'humano',
        atributosBase: {'FOR': 0, 'DES': 1, 'CON': 1, 'INT': 4, 'SAB': 0, 'CAR': 0},
        classes: [
          NivelClasseFicha(
            classeId: 'arcanista',
            nivel: 4,
            caminho: 'mago',
            poderesEscolhidosIds: ['fortalecimento_arcano'],
          ),
        ],
        itens: [
          ItemInventarioFicha(id: 'varinha_arcana', equipado: true),
          ItemInventarioFicha(id: 'tomo_hermetico', equipado: true),
        ],
        bonusManualCdMagia: 1,
      );
      final calc = await calculator.calcular(mago);
      final cd = calculator.calcularCdMagia(mago, calc, 'INT');
      // 10 + 2 (1/2 nv 4) + 4 (INT) + 1 (Varinha) + 2 (Tomo) + 1 (Fortalecimento Arcano) + 1 (Manual) = 21
      expect(cd.total, 21);
      expect(cd.parcelas.any((p) => p.rotulo == 'Varinha Arcana' && p.valor == 1), isTrue);
      expect(cd.parcelas.any((p) => p.rotulo == 'Tomo Hermético' && p.valor == 2), isTrue);
      expect(cd.parcelas.any((p) => p.rotulo == 'Fortalecimento Arcano' && p.valor == 1), isTrue);
      expect(cd.parcelas.any((p) => p.rotulo == 'Manual' && p.valor == 1), isTrue);
    });

    test('Etapa 2.1: penalidade sem proficiência em FOR/DES e bônus de itens equipados', () async {
      // Arcanista NÃO tem proficiência com armadura leve (`couro_batido` pen -1)
      // Furtividade sofre -1 (Pen. Armadura), Atletismo/Reflexos sofrem -1 (sem prof.), Vontade não sofre.
      const magoArmado = PersonagemFicha(
        id: 'mago_armado',
        nome: 'Kael',
        racaId: 'humano',
        atributosBase: {'FOR': 1, 'DES': 2, 'CON': 0, 'INT': 3, 'SAB': 1, 'CAR': 0},
        classes: [NivelClasseFicha(classeId: 'arcanista', nivel: 1, caminho: 'mago')],
        armaduraId: 'couro_batido',
        itens: [
          ItemInventarioFicha(id: 'bandana', equipado: true),
          ItemInventarioFicha(id: 'farrapos_de_ermitao', equipado: true),
          ItemInventarioFicha(id: 'casaco_longo', equipado: true),
        ],
      );
      final calc = await calculator.calcular(magoArmado);
      // Furtividade: 2 DES - 3 (1 couro + 2 casaco longo) = -1 (sem duplicar sem prof.)
      expect(calc.pericia('furtividade')!.total, -1);
      // Atletismo (FOR 1): 1 - 1 sem prof = 0 (Casaco Longo só afeta perícias armorPenalty)
      expect(calc.pericia('atletismo')!.total, 0);
      // Reflexos (DES 2): 2 - 1 sem prof = 1
      expect(calc.pericia('reflexos')!.total, 1);
      // Vontade (SAB 1): sem penalidade
      expect(calc.pericia('vontade')!.total, 1);
      // Itens: Bandana (+1 Intimidação), Farrapos (+2 Adestramento, -2 Diplomacia)
      expect(calc.pericia('intimidacao')!.total, 1);
      expect(calc.pericia('adestramento')!.total, 2);
      expect(calc.pericia('diplomacia')!.total, -2);
    });

    test('Etapa 2.2: carga automática, sobrecarga + armadura pesada, melhorias, materiais e Tibares', () async {
      final espadaLonga = (await compendium.listarArmas())
          .firstWhere((a) => a.id == 'espada_longa');

      // 1. Humano FOR 0 (carga max 10) com armadura completa (5 esp.) + mochila com 6 cordas (1 esp cada = 6 -> 11 total)
      // Deslocamento: 9 - 3 (Armadura Pesada) - 3 (Sobrecarregado) = 3m!
      const tanqueSobrecarregado = PersonagemFicha(
        id: 'tanque_carga',
        nome: 'Balthazar',
        racaId: 'humano',
        atributosBase: {'FOR': 0, 'DES': 3, 'CON': 1, 'INT': 0, 'SAB': 0, 'CAR': 0},
        classes: [
          NivelClasseFicha(
            classeId: 'guerreiro',
            nivel: 1,
            periciasEscolhidasIds: ['luta'],
          ),
        ],
        armaduraId: 'armadura_completa',
        armaduraMelhorias: ['reforcada'],
        armaduraMaterial: 'mitral',
        escudoId: 'escudo_pesado',
        escudoMaterial: 'adamante',
        armas: [
          ItemInventarioFicha(
            id: 'espada_longa',
            melhorias: ['certeira', 'cruel', 'precisa', 'macica'],
            materialEspecial: 'gelo_eterno',
          ),
        ],
        itens: [
          ItemInventarioFicha(id: 'corda', quantidade: 6, equipado: false),
          ItemInventarioFicha(
            id: 'varinha_arcana',
            equipado: true,
            melhorias: ['poderoso', 'vigilante', 'canalizador'],
          ),
        ],
        tibaresCobre: 15,
        tibares: 10,
        tibaresOuro: 2,
      );

      final calc = await calculator.calcular(tanqueSobrecarregado);
      expect(calc.sobrecarregadoPorCarga, isTrue);
      expect(calc.deslocamentoEfetivoMetros, 3.0);
      // Defesa: 10 + 2 (DES limitado a +2 pelo Mitral!) + 10 Completa + 1 Reforçada + 2 Escudo Pesado + 2 Vigilante = 27
      expect(calc.defesa.total, 27);
      // RD: +2 Adamante do escudo
      expect(calc.rdPadrao.total, 2);
      // Tibares: 10 + 1.5 + 20 = 31.5
      expect(tanqueSobrecarregado.totalEmTibares, 31.5);

      // Ataque com melhorias: Luta (0 FOR + 2 treino) + 1 Certeira = 3; Dano +1 Cruel + 2 Gelo Eterno = +3; Crítico 19/x2 -> 18/x3
      final atk = calculator.calcularAtaqueArma(
        tanqueSobrecarregado,
        calc,
        espadaLonga,
        item: tanqueSobrecarregado.armas.single,
      );
      expect(atk.bonusAtaque.total, 3);
      expect(atk.bonusDano.total, 3);
      expect(atk.critico, '18/x3');

      // CD de magia com Varinha (+1) + Poderoso (+1) = +2 sobre 10
      final cd = calculator.calcularCdMagia(tanqueSobrecarregado, calc, 'INT');
      expect(cd.total, 12);

      // Anão sobrecarregado com armadura completa mantém deslocamento 6m (imune)
      final calcAnao = await calculator.calcular(
        tanqueSobrecarregado.copyWith(racaId: 'anao'),
      );
      expect(calcAnao.deslocamentoEfetivoMetros, 6.0);
    });

    test('Etapa 2.3: proficiências apenas da classe inicial + extras, e sentidos raciais/poderes', () async {
      final espadaLonga = (await compendium.listarArmas())
          .firstWhere((a) => a.id == 'espada_longa');

      // Arcanista (inicial) + Guerreiro (multiclasse): não ganha Armaduras Leves, Marciais nem Escudos
      const arcanistaMulti = PersonagemFicha(
        id: 'multi_arcanista',
        nome: 'Zeldris',
        racaId: 'humano',
        atributosBase: {'FOR': 2, 'DES': 1, 'CON': 0, 'INT': 3, 'SAB': 0, 'CAR': 0},
        classes: [
          NivelClasseFicha(classeId: 'arcanista', nivel: 1),
          NivelClasseFicha(classeId: 'guerreiro', nivel: 1, periciasEscolhidasIds: ['luta']),
        ],
      );

      final calcArc = await calculator.calcular(arcanistaMulti);
      expect(calcArc.proficiencias, contains('Armas Simples'));
      expect(calcArc.proficiencias, isNot(contains('Armaduras Leves')));
      expect(calcArc.proficiencias, isNot(contains('Armas Marciais')));
      expect(calcArc.proficiencias, isNot(contains('Escudos')));
      expect(calcArc.sentidos, contains('Visão normal'));

      final atkSemProf = calculator.calcularAtaqueArma(arcanistaMulti, calcArc, espadaLonga);
      expect(atkSemProf.bonusAtaque.total, 3); // FOR 2 + 1/2 Nível(2)=1 + Luta 2 - 2 não proficiente

      // Proficiência extra em Armas Marciais remove penalidade de ataque
      final comExtra = arcanistaMulti.copyWith(proficienciasExtras: ['Armas Marciais']);
      final calcComExtra = await calculator.calcular(comExtra);
      expect(calcComExtra.proficiencias, contains('Armas Marciais'));
      expect(calculator.calcularAtaqueArma(comExtra, calcComExtra, espadaLonga).bonusAtaque.total, 5);

      // Guerreiro (inicial) + Arcanista: mantém proficiências de Guerreiro
      const guerreiroMulti = PersonagemFicha(
        id: 'multi_guerreiro',
        nome: 'Kael',
        racaId: 'anao',
        atributosBase: {'FOR': 2, 'DES': 0, 'CON': 2, 'INT': 1, 'SAB': 0, 'CAR': 0},
        classes: [
          NivelClasseFicha(classeId: 'guerreiro', nivel: 1),
          NivelClasseFicha(classeId: 'arcanista', nivel: 1),
        ],
      );
      final calcGuerreiro = await calculator.calcular(guerreiroMulti);
      expect(calcGuerreiro.proficiencias, containsAll(['Armas Marciais', 'Armaduras Pesadas', 'Escudos']));
      expect(calcGuerreiro.sentidos, contains('Visão no escuro'));

      // Elfo -> Visão na penumbra; poder Faro -> sentido Faro
      final calcElfo = await calculator.calcular(
        arcanistaMulti.copyWith(racaId: 'elfo', poderesExtrasIds: ['faro']),
      );
      expect(calcElfo.sentidos, containsAll(['Visão na penumbra', 'Faro']));
    });
  });
}
