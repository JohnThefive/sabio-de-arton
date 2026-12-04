import 'package:flutter_test/flutter_test.dart';
import 'package:sabio_de_arton/core/rules/condition_engine.dart';
import 'package:sabio_de_arton/core/rules/models/personagem_ficha.dart';

void main() {
  const engine = ConditionEngine();

  int somarParcelas(List<dynamic> parcelas) =>
      parcelas.fold<int>(0, (acc, p) => acc + (p.valor as int));

  group('ConditionEngine — 35 condições T20 JdA', () {
    test('medo: Abalado (-2) e Apavorado (-5) substituem em vez de acumular', () {
      final abalado = engine.avaliar(condicoesAtivasIds: const ['abalado']);
      expect(somarParcelas(abalado.parcelasPericiasGlobais), -2);
      expect(ConditionEngine.escalonaPara('abalado'), 'apavorado');

      final ambos = engine.avaliar(
        condicoesAtivasIds: const ['abalado', 'apavorado'],
      );
      expect(somarParcelas(ambos.parcelasPericiasGlobais), -5);
      expect(
        ambos.avisosSituacionais.any((a) => a.origemId == 'apavorado'),
        isTrue,
      );
    });

    test('Indefeso (-10) implica Desprevenido mas NÃO empilha -5 na Defesa', () {
      final res = engine.avaliar(condicoesAtivasIds: const ['indefeso']);
      expect(res.condicoesEfetivasIds, containsAll(['indefeso', 'desprevenido']));
      expect(res.bonusDefesa, -10);
      expect(somarParcelas(res.parcelasPericiasEspecificas['reflexos']!), -5);
      expect(
        res.avisosSituacionais.any((a) => a.origemId == 'indefeso'),
        isTrue,
      );
    });

    test('Paralisado e Petrificado expandem cadeia sem duplicar Defesa ou atributos', () {
      final paralisado = engine.avaliar(condicoesAtivasIds: const ['paralisado']);
      expect(
        paralisado.condicoesEfetivasIds,
        containsAll(['paralisado', 'imovel', 'indefeso', 'desprevenido']),
      );
      expect(paralisado.bonusDefesa, -10);
      expect(paralisado.deslocamentoFixo, 0.0);

      final petrificado = engine.avaliar(condicoesAtivasIds: const ['petrificado']);
      expect(
        petrificado.condicoesEfetivasIds,
        containsAll(['petrificado', 'inconsciente', 'indefeso', 'desprevenido']),
      );
      expect(petrificado.bonusDefesa, -10);
      expect(somarParcelas(petrificado.parcelasRd), 8);
    });

    test('Enredado + Fatigado compartilham Vulnerável sem dobrar -2 na Defesa', () {
      final res = engine.avaliar(
        condicoesAtivasIds: const ['enredado', 'fatigado'],
      );
      expect(
        res.condicoesEfetivasIds,
        containsAll(['enredado', 'fatigado', 'lento', 'vulneravel', 'fraco']),
      );
      expect(res.bonusDefesa, -2);
      expect(res.deslocamentoMultiplicador, 0.5);
      expect(somarParcelas(res.parcelasAtaque), -2);
      expect(somarParcelas(res.parcelasPericiasPorAtributo['FOR']!), -2);
      expect(somarParcelas(res.parcelasPericiasPorAtributo['DES']!), -2);
      expect(somarParcelas(res.parcelasPericiasPorAtributo['CON']!), -2);
    });

    test('Exausto + Fatigado usa Debilitado (-5) sem acumular Fraco (-2)', () {
      final res = engine.avaliar(
        condicoesAtivasIds: const ['exausto', 'fatigado'],
      );
      expect(somarParcelas(res.parcelasPericiasPorAtributo['FOR']!), -5);
      expect(res.bonusDefesa, -2);
      expect(res.deslocamentoMultiplicador, 0.5);
    });

    test('Frustrado (-2) vs Esmorecido (-5) em INT, SAB e CAR', () {
      final frustrado = engine.avaliar(condicoesAtivasIds: const ['frustrado']);
      expect(somarParcelas(frustrado.parcelasPericiasPorAtributo['INT']!), -2);
      expect(somarParcelas(frustrado.parcelasPericiasPorAtributo['SAB']!), -2);
      expect(somarParcelas(frustrado.parcelasPericiasPorAtributo['CAR']!), -2);

      final esmorecido = engine.avaliar(
        condicoesAtivasIds: const ['frustrado', 'esmorecido'],
      );
      expect(somarParcelas(esmorecido.parcelasPericiasPorAtributo['INT']!), -5);
      expect(somarParcelas(esmorecido.parcelasPericiasPorAtributo['SAB']!), -5);
      expect(somarParcelas(esmorecido.parcelasPericiasPorAtributo['CAR']!), -5);
    });

    test('Cego + Fraco: padrão T20 aplica só -5 em FOR/DES (customizável para -7)', () {
      final padrao = engine.avaliar(condicoesAtivasIds: const ['cego', 'fraco']);
      expect(padrao.bonusDefesa, -5);
      expect(padrao.deslocamentoMultiplicador, 0.5);
      expect(somarParcelas(padrao.parcelasPericiasPorAtributo['FOR']!), -5);
      expect(somarParcelas(padrao.parcelasPericiasPorAtributo['DES']!), -5);
      expect(somarParcelas(padrao.parcelasPericiasPorAtributo['CON']!), -2);

      final acumulando = engine.avaliar(
        condicoesAtivasIds: const ['cego', 'fraco'],
        acumularPenalidadesMesmoEfeito: true,
      );
      expect(somarParcelas(acumulando.parcelasPericiasPorAtributo['FOR']!), -7);
      expect(somarParcelas(acumulando.parcelasPericiasPorAtributo['DES']!), -7);
      expect(somarParcelas(acumulando.parcelasPericiasPorAtributo['CON']!), -2);
    });

    test('Caído não altera Defesa base, reduz CaC -5, Desl 1,5m e cria Defesa condicional', () {
      final res = engine.avaliar(condicoesAtivasIds: const ['caido']);
      expect(res.bonusDefesa, 0);
      expect(res.defesaCondicional['Corpo a corpo'], -5);
      expect(res.defesaCondicional['À distância'], 5);
      expect(somarParcelas(res.parcelasAtaque), 0);
      expect(somarParcelas(res.parcelasAtaqueCorpoACorpo), -5);
      expect(res.deslocamentoFixo, 1.5);
      expect(res.avisosSituacionais.any((a) => a.origemId == 'caido'), isTrue);
    });

    test('Agarrado, Ofuscado, Fascinado, Surdo e Alquebrado (padrão vs acumulativo)', () {
      final padrao = engine.avaliar(
        condicoesAtivasIds: const [
          'agarrado',
          'ofuscado',
          'fascinado',
          'surdo',
          'alquebrado',
        ],
      );
      expect(padrao.deslocamentoFixo, 0.0);
      expect(padrao.bonusDefesa, -5); // Desprevenido implicado por Agarrado
      expect(somarParcelas(padrao.parcelasAtaque), -2); // Apenas a mais severa (-2)
      expect(
        somarParcelas(padrao.parcelasPericiasEspecificas['percepcao']!),
        -5, // Fascinado (-5) substitui Ofuscado (-2)
      );
      expect(somarParcelas(padrao.parcelasPericiasEspecificas['iniciativa']!), -5);
      expect(padrao.custoPmExtra, 1);

      final acumulando = engine.avaliar(
        condicoesAtivasIds: const [
          'agarrado',
          'ofuscado',
          'fascinado',
        ],
        acumularPenalidadesMesmoEfeito: true,
      );
      expect(somarParcelas(acumulando.parcelasAtaque), -4);
      expect(
        somarParcelas(acumulando.parcelasPericiasEspecificas['percepcao']!),
        -7,
      );
    });

    test('Sobrecarregado aplica +5 pen. armadura e -3m exceto imunes (Anão/Golem)', () {
      final normal = engine.avaliar(
        condicoesAtivasIds: const ['sobrecarregado'],
        imuneReducaoDeslocamento: false,
      );
      expect(normal.bonusPenalidadeArmadura, 5);
      expect(somarParcelas(normal.parcelasDeslocamento), -3);

      final anao = engine.avaliar(
        condicoesAtivasIds: const ['sobrecarregado'],
        imuneReducaoDeslocamento: true,
      );
      expect(anao.bonusPenalidadeArmadura, 5);
      expect(somarParcelas(anao.parcelasDeslocamento), 0);
    });

    test('condições situacionais geram avisos concisos sem duplicar', () {
      final res = engine.avaliar(
        condicoesAtivasIds: const [
          'sangrando',
          'em_chamas',
          'enjoado',
          'confuso',
          'pasmo',
          'doente',
          'envenenado',
          'enfeiticado',
          'atordoado',
          'surpreendido',
        ],
      );
      final origens = res.avisosSituacionais.map((a) => a.origemId).toSet();
      expect(
        origens,
        containsAll([
          'sangrando',
          'em_chamas',
          'enjoado',
          'confuso',
          'pasmo',
          'doente',
          'envenenado',
          'enfeiticado',
          'atordoado',
          'surpreendido',
        ]),
      );
      expect(res.bonusDefesa, -5); // Desprevenido implicado por Atordoado + Surpreendido (sem empilhar)
    });

    test('EfeitoTemporarioFicha aplica modificadores ativos e ignora inativos', () {
      final res = engine.avaliar(
        condicoesAtivasIds: const [],
        efeitosTemporarios: const [
          EfeitoTemporarioFicha(
            id: 'ef1',
            nome: 'Bênção',
            tipo: TipoEfeitoTemporario.buff,
            ativo: true,
            modAtaque: 1,
            modDano: 1,
          ),
          EfeitoTemporarioFicha(
            id: 'ef2',
            nome: 'Escudo da Fé',
            tipo: TipoEfeitoTemporario.buff,
            ativo: true,
            modDefesa: 2,
            modRd: 5,
            modDeslocamento: 3,
            modPericias: 1,
          ),
          EfeitoTemporarioFicha(
            id: 'ef3',
            nome: 'Inativo',
            ativo: false,
            modDefesa: 99,
          ),
          EfeitoTemporarioFicha(
            id: 'ef4',
            nome: 'Furtivo no mato',
            descricao: 'Camuflagem leve enquanto imóvel',
            tipo: TipoEfeitoTemporario.nota,
            ativo: true,
          ),
        ],
      );

      expect(res.bonusDefesa, 2);
      expect(somarParcelas(res.parcelasAtaque), 1);
      expect(somarParcelas(res.parcelasDano), 1);
      expect(somarParcelas(res.parcelasRd), 5);
      expect(somarParcelas(res.parcelasDeslocamento), 3);
      expect(somarParcelas(res.parcelasPericiasGlobais), 1);
      expect(
        res.avisosSituacionais.any((a) => a.origemId == 'efeito:ef4'),
        isTrue,
      );
    });

    test('helpers formatarDeslocamento e normalizarBusca', () {
      expect(ConditionEngine.formatarDeslocamento(9.0), '9m');
      expect(ConditionEngine.formatarDeslocamento(1.5), '1,5m');
      expect(ConditionEngine.formatarDeslocamento(4.5), '4,5m');
      expect(ConditionEngine.normalizarBusca('Caído / Imóvel'), 'caido / imovel');
    });
  });
}
