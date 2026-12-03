import 'package:flutter_test/flutter_test.dart';
import 'package:sabio_de_arton/core/database/compendium_database.dart';
import 'package:sabio_de_arton/data/compendium/compendium_repository.dart';
import 'package:sabio_de_arton/data/compendium/models/compendium_models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  Database? db;
  late CompendiumRepository repo;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    db = await CompendiumDatabase.openFile('assets/db/tormenta20.sqlite3');
    repo = CompendiumRepository(db!);
  });

  tearDownAll(() async {
    await db?.close();
  });

  group('Integridade completa do Compêndio t20_eja', () {
    test('carrega 100% das tabelas principais com contagens esperadas', () async {
      final racas = await repo.listarRacas();
      final classes = await repo.listarClasses();
      final origens = await repo.listarOrigens();
      final divindades = await repo.listarDivindades();
      final pericias = await repo.listarPericias();
      final poderes = await repo.listarPoderes();
      final magias = await repo.listarMagias();
      final armas = await repo.listarArmas();
      final armaduras = await repo.listarArmaduras();
      final escudos = await repo.listarEscudos();
      final itens = await repo.listarItens();
      final melhorias = await repo.listarMelhorias();
      final encantamentos = await repo.listarEncantamentos();
      final ameacas = await repo.listarAmeacas();
      final condicoes = await repo.listarCondicoes();
      final regras = await repo.listarRegras();
      final tabelas = await repo.listarTabelas();

      expect(racas.length, 18);
      expect(classes.length, 14);
      expect(origens.length, 35);
      expect(divindades.length, 20);
      expect(pericias.length, 29);
      expect(poderes.length, 780);
      expect(magias.length, 198);
      expect(armas.length, 40);
      expect(armaduras.length, 10);
      expect(escudos.length, 2);
      expect(itens.length, 115);
      expect(melhorias.length, 29);
      expect(encantamentos.length, 53);
      expect(ameacas.length, 80);
      expect(condicoes.length, 35);
      expect(regras.length, 31);
      expect(tabelas.length, 14);
    });

    test('valida dados estruturados de raça, classe, origem e divindade', () async {
      final anao = await repo.obterRaca('anao');
      expect(anao, isNotNull);
      expect(anao!.movement, 6);
      expect(anao.attributeBonuses['constituicao'], 2);
      expect(anao.attributeBonuses['destreza'], -1);

      final guerreiro = await repo.obterClasse('guerreiro');
      expect(guerreiro, isNotNull);
      expect(guerreiro!.initialHp, 20);
      expect(guerreiro.hpPerLevel, 5);
      expect(guerreiro.pmPerLevel, 3);
      expect(guerreiro.isSpellcaster, isFalse);

      final arcanista = await repo.obterClasse('arcanista');
      expect(arcanista, isNotNull);
      expect(arcanista!.isSpellcaster, isTrue);

      final acolito = await repo.obterOrigem('acolito');
      expect(acolito, isNotNull);
      expect(acolito!.uniquePowerId, 'membro_da_igreja');
      expect(acolito.benefitSkills, isNotEmpty);

      final khalmyr = await repo.obterDivindade('khalmyr');
      expect(khalmyr, isNotNull);
      expect(khalmyr!.grantedPowers, isNotEmpty);
    });
  });

  group('Hooks em 3 camadas e Pré-requisitos JdA normalizados', () {
    test('Esquiva está em declarative com pré-requisito DES 1 (JdA)', () async {
      final esquiva = await repo.obterPoder('esquiva');
      expect(esquiva, isNotNull);
      expect(esquiva!.hookTier, HookTier.declarative);
      expect(esquiva.hooks.length, 2);

      final attrReq = esquiva.prerequisites.first as Map<String, dynamic>;
      expect(attrReq['type'], 'attr_value');
      expect(attrReq['attr'], 'des');
      expect(attrReq['value'], 1);
    });

    test('Deformidade (Lefou) e Aumento de Atributo estão em custom_handler', () async {
      final deformidade = await repo.obterPoder('deformidade');
      expect(deformidade, isNotNull);
      expect(deformidade!.hookTier, HookTier.customHandler);
      expect(deformidade.hooks.single.handler, 'deformidade_lefou');

      final aumentoGuerreiro = await repo.obterPoder('aumento_de_atributo_guerreiro');
      expect(aumentoGuerreiro, isNotNull);
      expect(aumentoGuerreiro!.hookTier, HookTier.customHandler);
      expect(aumentoGuerreiro.hooks.single.handler, 'aumento_de_atributo');
    });

    test('nenhum poder possui pré-requisito attr_value >= 10 (1ª ed.)', () async {
      final poderes = await repo.listarPoderes();
      for (final p in poderes) {
        for (final req in p.prerequisites) {
          if (req is Map && req['type'] == 'attr_value' && req['value'] is num) {
            expect(
              (req['value'] as num) < 10,
              isTrue,
              reason: 'Poder ${p.id} ainda tem attr_value legado: $req',
            );
          }
        }
      }
    });

    test('filtra poderes por hookTier corretamente', () async {
      final declarativos = await repo.listarPoderes(hookTier: HookTier.declarative);
      final custom = await repo.listarPoderes(hookTier: HookTier.customHandler);
      final manuais = await repo.listarPoderes(hookTier: HookTier.manualOnly);

      expect(declarativos.length, 9);
      expect(custom.length, 32);
      expect(manuais.length, 739);
      expect(declarativos.length + custom.length + manuais.length, 780);
    });
  });

  group('Consultas de Arena e Modo Mestre', () {
    test('filtra ameaças por ND e valida ataques/salvaguardas estruturados', () async {
      final iniciais = await repo.listarAmeacas(ndMax: 1);
      expect(iniciais, isNotEmpty);
      expect(iniciais.every((a) => a.nd <= 1), isTrue);

      final dragao = await repo.obterAmeaca('dragao_adulto');
      expect(dragao, isNotNull);
      expect(dragao!.ataques, isNotEmpty);
      expect(dragao.salvaguardas['fort'], isNotNull);
    });

    test('condições carregam escalonamento oficial (ex.: fatigado -> exausto)', () async {
      final fatigado = await repo.obterCondicao('fatigado');
      expect(fatigado, isNotNull);
      expect(fatigado!.escalatesTo, 'exausto');
    });

    test('busca no índice remissivo retorna página do livro', () async {
      final hits = await repo.buscarIndiceRemissivo('Esquiva');
      expect(hits, isNotEmpty);
      expect(hits.first.pagina, greaterThan(0));
    });

    test('filtro enabledBooks isola livros para suportar suplementos futuros', () async {
      final repoOutroLivro = CompendiumRepository(
        db!,
        enabledBooks: const {'herois_de_arton'},
      );
      expect(await repoOutroLivro.listarRacas(), isEmpty);
      expect(await repoOutroLivro.listarPoderes(), isEmpty);
    });
  });
}
