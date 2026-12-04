import 'package:flutter_test/flutter_test.dart';
import 'package:sabio_de_arton/core/rules/aprendizado_magia_service.dart';
import 'package:sabio_de_arton/core/rules/models/personagem_ficha.dart';
import 'package:sabio_de_arton/data/compendium/models/magia_entry.dart';

void main() {
  group('AprendizadoMagiaService — custos, limite PM e progressão', () {
    test('custoBaseCirculo segue tabela oficial 1, 3, 6, 10, 15', () {
      expect(AprendizadoMagiaService.custoBaseCirculo(1), 1);
      expect(AprendizadoMagiaService.custoBaseCirculo(2), 3);
      expect(AprendizadoMagiaService.custoBaseCirculo(3), 6);
      expect(AprendizadoMagiaService.custoBaseCirculo(4), 10);
      expect(AprendizadoMagiaService.custoBaseCirculo(5), 15);
    });

    test('calcularCustoLancamento suporta Truque, multiplicidade, redução (min 1), Alquebrado e limite PM', () {
      const magia = MagiaEntry(
        id: 'curar_ferimentos',
        name: 'Curar Ferimentos',
        type: 'divina',
        circle: '1',
        school: 'evoc',
        execution: 'padrao',
        range: 'pessoal',
        duration: 'instantanea',
        description: 'Cura PV.',
        targetUpTo: false,
        enhancements: [
          {'cost': 0, 'type': 'outro', 'description': 'estabiliza criatura'},
          {'cost': 1, 'type': 'aumenta', 'description': '+1d8+1 PV'},
          {'cost': 2, 'type': 'muda', 'description': 'alcance curto'},
        ],
        effects: [],
        livroId: 't20_eja',
      );

      // Truque custa 0 PM normalmente, e 1 PM sob Alquebrado (regra RAW)
      final truque = AprendizadoMagiaService.calcularCustoLancamento(
        magia: magia,
        aprimoramentosQtd: const {0: 1},
        limitePmConjurador: 3,
      );
      expect(truque.ehTruque, isTrue);
      expect(truque.custoFinal, 0);
      expect(truque.excedeLimitePm, isFalse);

      final truqueAlquebrado = AprendizadoMagiaService.calcularCustoLancamento(
        magia: magia,
        aprimoramentosQtd: const {0: 1},
        limitePmConjurador: 3,
        custoExtraCondicao: 1,
      );
      expect(truqueAlquebrado.ehTruque, isTrue);
      expect(truqueAlquebrado.custoFinal, 1);

      // Lançamento normal 1 (base) + 2*1 (repetível) + 2 (muda) = 5 PM > limite 3
      final normal = AprendizadoMagiaService.calcularCustoLancamento(
        magia: magia,
        aprimoramentosQtd: const {1: 2, 2: 1},
        limitePmConjurador: 3,
        custoExtraCondicao: 1,
      );
      expect(normal.ehTruque, isFalse);
      expect(normal.custoFinal, 6);
      expect(normal.excedeLimitePm, isTrue);

      // Redução nunca baixa custo pago abaixo de 1 PM antes de Alquebrado
      final reduzido = AprendizadoMagiaService.calcularCustoLancamento(
        magia: magia,
        aprimoramentosQtd: const {},
        limitePmConjurador: 3,
        reducaoCustoPm: 2,
      );
      expect(reduzido.custoFinal, 1);
    });

    test('calcularLimitePm e reducaoCustoEsotericos consideram esotéricos equipados', () {
      const ficha = PersonagemFicha(
        id: 'arc_1',
        nome: 'Aelar',
        classes: [NivelClasseFicha(classeId: 'arcanista', nivel: 4, caminho: 'mago')],
        itens: [
          ItemInventarioFicha(id: 'cajado_arcano', equipado: true),
          ItemInventarioFicha(id: 'orbe_cristalino', equipado: true),
          ItemInventarioFicha(id: 'medalhao_de_prata', equipado: true),
        ],
      );
      expect(AprendizadoMagiaService.calcularLimitePm(ficha), 6); // 4 + 1 + 1

      const pessoal = MagiaEntry(
        id: 'armadura_arcana',
        name: 'Armadura Arcana',
        type: 'arcana',
        circle: '1',
        school: 'abjur',
        execution: 'padrao',
        range: 'pessoal',
        duration: 'cena',
        description: '',
        targetUpTo: false,
        enhancements: [],
        effects: [],
        livroId: 't20_eja',
      );
      expect(AprendizadoMagiaService.reducaoCustoEsotericos(ficha, pessoal), 1);
    });

    test('magiasGanhasNoNivel diferencia Mago (+1 em 5/9/13/17), Feiticeiro (ímpares) e Bardo/Druida (pares)', () {
      expect(AprendizadoMagiaService.magiasGanhasNoNivel('arcanista', 5, caminhoArcanista: 'mago'), 2);
      expect(AprendizadoMagiaService.magiasGanhasNoNivel('arcanista', 6, caminhoArcanista: 'mago'), 1);
      expect(AprendizadoMagiaService.magiasGanhasNoNivel('arcanista', 2, caminhoArcanista: 'feiticeiro'), 0);
      expect(AprendizadoMagiaService.magiasGanhasNoNivel('arcanista', 3, caminhoArcanista: 'feiticeiro'), 1);
      expect(AprendizadoMagiaService.magiasGanhasNoNivel('bardo', 2), 1);
      expect(AprendizadoMagiaService.magiasGanhasNoNivel('bardo', 3), 0);
    });

    test('tiposPermitidosParaFicha libera arcana e divina com Teurgista Místico', () {
      const semTeurgista = PersonagemFicha(
        id: 'c1',
        nome: 'Kaelen',
        classes: [NivelClasseFicha(classeId: 'clerigo', nivel: 1)],
      );
      expect(
        AprendizadoMagiaService.tiposPermitidosParaFicha(semTeurgista),
        {'divina', 'universal'},
      );

      final comTeurgista = semTeurgista.copyWith(
        poderesConcedidosIds: const ['teurgista_mistico'],
      );
      expect(
        AprendizadoMagiaService.tiposPermitidosParaFicha(comTeurgista),
        {'divina', 'arcana', 'universal'},
      );
    });
  });
}
