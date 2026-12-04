import '../../data/compendium/models/compendium_models.dart';
import 'models/calculo_models.dart';
import 'models/personagem_ficha.dart';

/// Resultado determinístico da avaliação das condições T20 JdA e efeitos temporários da mesa.
class ConditionEvaluationResult {
  final Set<String> condicoesDiretasIds;
  final Set<String> condicoesEfetivasIds;
  final Set<String> condicoesImplicadasIds;

  final List<ParcelaCalculo> parcelasDefesa;
  final int bonusDefesa;
  final List<ParcelaCalculo> parcelasPericiasGlobais;
  final Map<String, List<ParcelaCalculo>> parcelasPericiasPorAtributo;
  final Map<String, List<ParcelaCalculo>> parcelasPericiasEspecificas;
  final List<ParcelaCalculo> parcelasAtaque;
  final List<ParcelaCalculo> parcelasAtaqueCorpoACorpo;
  final List<ParcelaCalculo> parcelasDano;
  final List<ParcelaCalculo> parcelasRd;
  final List<ParcelaCalculo> parcelasDeslocamento;

  final int bonusPenalidadeArmadura;
  final int custoPmExtra;
  final double deslocamentoMultiplicador;
  final double? deslocamentoFixo;
  final Map<String, int> defesaCondicional;
  final List<AvisoSituacional> avisosSituacionais;

  const ConditionEvaluationResult({
    this.condicoesDiretasIds = const {},
    this.condicoesEfetivasIds = const {},
    this.condicoesImplicadasIds = const {},
    this.parcelasDefesa = const [],
    this.bonusDefesa = 0,
    this.parcelasPericiasGlobais = const [],
    this.parcelasPericiasPorAtributo = const {},
    this.parcelasPericiasEspecificas = const {},
    this.parcelasAtaque = const [],
    this.parcelasAtaqueCorpoACorpo = const [],
    this.parcelasDano = const [],
    this.parcelasRd = const [],
    this.parcelasDeslocamento = const [],
    this.bonusPenalidadeArmadura = 0,
    this.custoPmExtra = 0,
    this.deslocamentoMultiplicador = 1.0,
    this.deslocamentoFixo,
    this.defesaCondicional = const {},
    this.avisosSituacionais = const [],
  });
}

/// Motor puro das 35 condições oficiais de Tormenta 20 (JdA) e efeitos temporários da mesa.
class ConditionEngine {
  const ConditionEngine();

  /// Mapa de condições que implicam outras condições no T20 JdA.
  static const Map<String, List<String>> condicoesImplicadasPorId = {
    'agarrado': ['desprevenido', 'imovel'],
    'atordoado': ['desprevenido'],
    'cego': ['desprevenido', 'lento'],
    'enredado': ['lento', 'vulneravel'],
    'exausto': ['debilitado', 'lento', 'vulneravel'],
    'fatigado': ['fraco', 'vulneravel'],
    'inconsciente': ['indefeso'],
    'indefeso': ['desprevenido'],
    'paralisado': ['imovel', 'indefeso'],
    'petrificado': ['inconsciente'],
    'surpreendido': ['desprevenido'],
  };

  /// Escalonamentos canônicos T20 JdA (cobre inclusive `abalado -> apavorado`).
  static const Map<String, String> _escalonamentosCanonicos = {
    'abalado': 'apavorado',
    'fraco': 'debilitado',
    'debilitado': 'inconsciente',
    'fatigado': 'exausto',
    'exausto': 'inconsciente',
    'frustrado': 'esmorecido',
  };

  static const Map<String, String> _nomesFallback = {
    'abalado': 'Abalado',
    'agarrado': 'Agarrado',
    'alquebrado': 'Alquebrado',
    'apavorado': 'Apavorado',
    'atordoado': 'Atordoado',
    'caido': 'Caído',
    'cego': 'Cego',
    'confuso': 'Confuso',
    'debilitado': 'Debilitado',
    'desprevenido': 'Desprevenido',
    'doente': 'Doente',
    'em_chamas': 'Em Chamas',
    'enfeiticado': 'Enfeitiçado',
    'enjoado': 'Enjoado',
    'enredado': 'Enredado',
    'envenenado': 'Envenenado',
    'esmorecido': 'Esmorecido',
    'exausto': 'Exausto',
    'fascinado': 'Fascinado',
    'fatigado': 'Fatigado',
    'fraco': 'Fraco',
    'frustrado': 'Frustrado',
    'imovel': 'Imóvel',
    'inconsciente': 'Inconsciente',
    'indefeso': 'Indefeso',
    'lento': 'Lento',
    'ofuscado': 'Ofuscado',
    'paralisado': 'Paralisado',
    'pasmo': 'Pasmo',
    'petrificado': 'Petrificado',
    'sangrando': 'Sangrando',
    'sobrecarregado': 'Sobrecarregado',
    'surdo': 'Surdo',
    'surpreendido': 'Surpreendido',
    'vulneravel': 'Vulnerável',
  };

  /// Retorna o ID da condição para a qual [condicaoId] escalona, se houver.
  static String? escalonaPara(String condicaoId, {CondicaoEntry? entry}) {
    final doBanco = entry?.escalatesTo?.trim();
    if (doBanco != null && doBanco.isNotEmpty) return doBanco;
    return _escalonamentosCanonicos[condicaoId];
  }

  /// Retorna o nome legível da condição a partir do catálogo ou fallback canônico.
  static String nomeCondicao(
    String condicaoId, {
    Map<String, CondicaoEntry> catalogo = const {},
  }) {
    return catalogo[condicaoId]?.name ??
        _nomesFallback[condicaoId] ??
        condicaoId;
  }

  /// Expande recursivamente as condições diretas com todas as implicadas (sem duplicatas).
  static Set<String> expandirImplicadas(Iterable<String> condicoesDiretasIds) {
    final efetivas = <String>{};
    final fila = <String>[...condicoesDiretasIds];
    while (fila.isNotEmpty) {
      final atual = fila.removeAt(0);
      if (!efetivas.add(atual)) continue;
      final implicadas = condicoesImplicadasPorId[atual];
      if (implicadas != null) {
        fila.addAll(implicadas);
      }
    }
    return efetivas;
  }

  ConditionEvaluationResult avaliar({
    required List<String> condicoesAtivasIds,
    Map<String, CondicaoEntry> catalogo = const {},
    List<EfeitoTemporarioFicha> efeitosTemporarios = const [],
    bool imuneReducaoDeslocamento = false,
    bool acumularPenalidadesMesmoEfeito = false,
  }) {
    final diretas = condicoesAtivasIds.where((id) => id.isNotEmpty).toSet();
    final efetivas = expandirImplicadas(diretas);
    final implicadas = efetivas.difference(diretas);

    final parcelasDefesa = <ParcelaCalculo>[];
    final parcelasPericiasGlobais = <ParcelaCalculo>[];
    final porAtrib = <String, List<ParcelaCalculo>>{
      for (final sigla in const ['FOR', 'DES', 'CON', 'INT', 'SAB', 'CAR'])
        sigla: <ParcelaCalculo>[],
    };
    final especificas = <String, List<ParcelaCalculo>>{};
    final parcelasAtaque = <ParcelaCalculo>[];
    final parcelasAtaqueCaC = <ParcelaCalculo>[];
    final parcelasDano = <ParcelaCalculo>[];
    final parcelasRd = <ParcelaCalculo>[];
    final parcelasDesl = <ParcelaCalculo>[];
    final defesaCondicional = <String, int>{};
    final avisos = <AvisoSituacional>[];

    void addEspecifica(String periciaId, ParcelaCalculo parcela) {
      especificas.putIfAbsent(periciaId, () => <ParcelaCalculo>[]).add(parcela);
    }

    // 1. Defesa (Indefeso -10 substitui Desprevenido -5; Vulnerável -2 acumula)
    if (efetivas.contains('indefeso')) {
      parcelasDefesa.add(
        const ParcelaCalculo(rotulo: 'Indefeso', valor: -10, fonte: 'indefeso'),
      );
    } else if (efetivas.contains('desprevenido')) {
      parcelasDefesa.add(
        const ParcelaCalculo(
          rotulo: 'Desprevenido',
          valor: -5,
          fonte: 'desprevenido',
        ),
      );
    }
    if (efetivas.contains('vulneravel')) {
      parcelasDefesa.add(
        const ParcelaCalculo(
          rotulo: 'Vulnerável',
          valor: -2,
          fonte: 'vulneravel',
        ),
      );
    }
    if (efetivas.contains('caido')) {
      defesaCondicional['Corpo a corpo'] = -5;
      defesaCondicional['À distância'] = 5;
    }

    // 2. Perícias globais (Medo: Apavorado -5 substitui Abalado -2)
    if (efetivas.contains('apavorado')) {
      parcelasPericiasGlobais.add(
        const ParcelaCalculo(
          rotulo: 'Apavorado',
          valor: -5,
          fonte: 'apavorado',
        ),
      );
    } else if (efetivas.contains('abalado')) {
      parcelasPericiasGlobais.add(
        const ParcelaCalculo(rotulo: 'Abalado', valor: -2, fonte: 'abalado'),
      );
    }

    // 3. Perícias por atributo físico (FOR/DES/CON: Debilitado -5 substitui Fraco -2; Cego -5 FOR/DES)
    if (efetivas.contains('debilitado')) {
      const p = ParcelaCalculo(
        rotulo: 'Debilitado',
        valor: -5,
        fonte: 'debilitado',
      );
      porAtrib['FOR']!.add(p);
      porAtrib['DES']!.add(p);
      porAtrib['CON']!.add(p);
    } else if (efetivas.contains('fraco')) {
      const p = ParcelaCalculo(rotulo: 'Fraco', valor: -2, fonte: 'fraco');
      porAtrib['FOR']!.add(p);
      porAtrib['DES']!.add(p);
      porAtrib['CON']!.add(p);
    }
    if (efetivas.contains('cego')) {
      const p = ParcelaCalculo(rotulo: 'Cego', valor: -5, fonte: 'cego');
      porAtrib['FOR']!.add(p);
      porAtrib['DES']!.add(p);
    }

    // 4. Perícias por atributo mental (INT/SAB/CAR: Esmorecido -5 substitui Frustrado -2)
    if (efetivas.contains('esmorecido')) {
      const p = ParcelaCalculo(
        rotulo: 'Esmorecido',
        valor: -5,
        fonte: 'esmorecido',
      );
      porAtrib['INT']!.add(p);
      porAtrib['SAB']!.add(p);
      porAtrib['CAR']!.add(p);
    } else if (efetivas.contains('frustrado')) {
      const p = ParcelaCalculo(
        rotulo: 'Frustrado',
        valor: -2,
        fonte: 'frustrado',
      );
      porAtrib['INT']!.add(p);
      porAtrib['SAB']!.add(p);
      porAtrib['CAR']!.add(p);
    }

    // 5. Perícias específicas
    if (efetivas.contains('desprevenido')) {
      addEspecifica(
        'reflexos',
        const ParcelaCalculo(
          rotulo: 'Desprevenido',
          valor: -5,
          fonte: 'desprevenido',
        ),
      );
    }
    if (efetivas.contains('ofuscado')) {
      addEspecifica(
        'percepcao',
        const ParcelaCalculo(rotulo: 'Ofuscado', valor: -2, fonte: 'ofuscado'),
      );
    }
    if (efetivas.contains('fascinado')) {
      addEspecifica(
        'percepcao',
        const ParcelaCalculo(
          rotulo: 'Fascinado',
          valor: -5,
          fonte: 'fascinado',
        ),
      );
    }
    if (efetivas.contains('surdo')) {
      addEspecifica(
        'iniciativa',
        const ParcelaCalculo(rotulo: 'Surdo', valor: -5, fonte: 'surdo'),
      );
    }

    // 6. Modificadores específicos de ataque (não duplica penalidade que já afeta Luta/Pontaria)
    if (efetivas.contains('agarrado')) {
      parcelasAtaque.add(
        const ParcelaCalculo(rotulo: 'Agarrado', valor: -2, fonte: 'agarrado'),
      );
    }
    if (efetivas.contains('enredado')) {
      parcelasAtaque.add(
        const ParcelaCalculo(rotulo: 'Enredado', valor: -2, fonte: 'enredado'),
      );
    }
    if (efetivas.contains('ofuscado')) {
      parcelasAtaque.add(
        const ParcelaCalculo(rotulo: 'Ofuscado', valor: -2, fonte: 'ofuscado'),
      );
    }
    if (efetivas.contains('caido')) {
      parcelasAtaqueCaC.add(
        const ParcelaCalculo(
          rotulo: 'Caído (CaC)',
          valor: -5,
          fonte: 'caido',
        ),
      );
    }

    // 7. RD
    if (efetivas.contains('petrificado')) {
      parcelasRd.add(
        const ParcelaCalculo(
          rotulo: 'Petrificado',
          valor: 8,
          fonte: 'petrificado',
        ),
      );
    }

    // 8. Penalidade de armadura & PM extra
    final bonusPenArmadura = efetivas.contains('sobrecarregado') ? 5 : 0;
    final custoPmExtra = efetivas.contains('alquebrado') ? 1 : 0;

    // 9. Deslocamento
    if (efetivas.contains('sobrecarregado') && !imuneReducaoDeslocamento) {
      parcelasDesl.add(
        const ParcelaCalculo(
          rotulo: 'Sobrecarregado',
          valor: -3,
          fonte: 'sobrecarregado',
        ),
      );
    }
    final deslMultiplicador = efetivas.contains('lento') ? 0.5 : 1.0;
    final double? deslFixo = efetivas.contains('imovel')
        ? 0.0
        : (efetivas.contains('caido') ? 1.5 : null);

    // 10. Regra geral de condições: sem acúmulo aplica apenas a penalidade mais severa por alvo.
    void aplicarMaisSevera(List<ParcelaCalculo> lista) {
      if (acumularPenalidadesMesmoEfeito || lista.length <= 1) return;
      final pior = lista.reduce((a, b) => a.valor <= b.valor ? a : b);
      lista
        ..clear()
        ..add(pior);
    }

    aplicarMaisSevera(parcelasDefesa);
    aplicarMaisSevera(parcelasPericiasGlobais);
    for (final lista in porAtrib.values) {
      aplicarMaisSevera(lista);
    }
    for (final lista in especificas.values) {
      aplicarMaisSevera(lista);
    }
    aplicarMaisSevera(parcelasAtaque);
    aplicarMaisSevera(parcelasAtaqueCaC);

    // 11. Avisos situacionais das condições efetivas
    for (final cId in efetivas) {
      final aviso = _criarAvisoCondicao(cId, catalogo: catalogo);
      if (aviso != null) {
        avisos.add(aviso);
      }
    }

    // 12. Efeitos temporários ativos da mesa (sempre somam por cima das condições)
    for (final efeito in efeitosTemporarios) {
      if (!efeito.ativo) continue;
      final fonte = 'efeito:${efeito.id}';
      if (efeito.modDefesa != 0) {
        parcelasDefesa.add(
          ParcelaCalculo(
            rotulo: efeito.nome,
            valor: efeito.modDefesa,
            fonte: fonte,
          ),
        );
      }
      if (efeito.modAtaque != 0) {
        parcelasAtaque.add(
          ParcelaCalculo(
            rotulo: efeito.nome,
            valor: efeito.modAtaque,
            fonte: fonte,
          ),
        );
      }
      if (efeito.modDano != 0) {
        parcelasDano.add(
          ParcelaCalculo(
            rotulo: efeito.nome,
            valor: efeito.modDano,
            fonte: fonte,
          ),
        );
      }
      if (efeito.modPericias != 0) {
        parcelasPericiasGlobais.add(
          ParcelaCalculo(
            rotulo: efeito.nome,
            valor: efeito.modPericias,
            fonte: fonte,
          ),
        );
      }
      if (efeito.modRd != 0) {
        parcelasRd.add(
          ParcelaCalculo(
            rotulo: efeito.nome,
            valor: efeito.modRd,
            fonte: fonte,
          ),
        );
      }
      if (efeito.modDeslocamento != 0) {
        parcelasDesl.add(
          ParcelaCalculo(
            rotulo: efeito.nome,
            valor: efeito.modDeslocamento,
            fonte: fonte,
          ),
        );
      }
      if (efeito.tipo == TipoEfeitoTemporario.nota ||
          (!efeito.possuiModificadorNumerico &&
              efeito.descricao.trim().isNotEmpty)) {
        avisos.add(
          AvisoSituacional(
            origemId: fonte,
            titulo: efeito.nome,
            resumo: efeito.descricao.trim().isNotEmpty
                ? efeito.descricao.trim()
                : 'Lembrete ativo na mesa.',
            categoria: 'efeito',
          ),
        );
      }
    }

    final bonusDefesa = parcelasDefesa.fold<int>(0, (acc, p) => acc + p.valor);

    return ConditionEvaluationResult(
      condicoesDiretasIds: diretas,
      condicoesEfetivasIds: efetivas,
      condicoesImplicadasIds: implicadas,
      parcelasDefesa: parcelasDefesa,
      bonusDefesa: bonusDefesa,
      parcelasPericiasGlobais: parcelasPericiasGlobais,
      parcelasPericiasPorAtributo: porAtrib,
      parcelasPericiasEspecificas: especificas,
      parcelasAtaque: parcelasAtaque,
      parcelasAtaqueCorpoACorpo: parcelasAtaqueCaC,
      parcelasDano: parcelasDano,
      parcelasRd: parcelasRd,
      parcelasDeslocamento: parcelasDesl,
      bonusPenalidadeArmadura: bonusPenArmadura,
      custoPmExtra: custoPmExtra,
      deslocamentoMultiplicador: deslMultiplicador,
      deslocamentoFixo: deslFixo,
      defesaCondicional: defesaCondicional,
      avisosSituacionais: avisos,
    );
  }

  static AvisoSituacional? _criarAvisoCondicao(
    String condicaoId, {
    Map<String, CondicaoEntry> catalogo = const {},
  }) {
    final titulo = nomeCondicao(condicaoId, catalogo: catalogo);
    return switch (condicaoId) {
      'caido' => AvisoSituacional(
          origemId: 'caido',
          titulo: titulo,
          resumo:
              '-5 em ataques corpo a corpo; Defesa -5 vs CaC, +5 vs distância; Desl. 1,5m.',
          defesaCondicional: const {'Corpo a corpo': -5, 'À distância': 5},
        ),
      'sangrando' => AvisoSituacional(
          origemId: 'sangrando',
          titulo: titulo,
          resumo:
              'Início do turno: teste de Constituição (CD 15) ou perde 1d6 PV.',
        ),
      'em_chamas' => AvisoSituacional(
          origemId: 'em_chamas',
          titulo: titulo,
          resumo:
              'Início do turno: sofre 1d6 de dano de fogo (ação padrão para apagar).',
        ),
      'alquebrado' => AvisoSituacional(
          origemId: 'alquebrado',
          titulo: titulo,
          resumo: 'Custo de habilidades e magias aumentado em +1 PM.',
        ),
      'agarrado' => AvisoSituacional(
          origemId: 'agarrado',
          titulo: titulo,
          resumo: 'Só pode atacar com armas leves ou naturais.',
        ),
      'apavorado' => AvisoSituacional(
          origemId: 'apavorado',
          titulo: titulo,
          resumo: 'Não pode se aproximar voluntariamente da fonte do medo.',
        ),
      'atordoado' => AvisoSituacional(
          origemId: 'atordoado',
          titulo: titulo,
          resumo: 'Não pode fazer ações (além de ficar desprevenido).',
        ),
      'cego' => AvisoSituacional(
          origemId: 'cego',
          titulo: titulo,
          resumo: 'Alvos têm camuflagem total (50% de falha); teste sem visão.',
        ),
      'confuso' => AvisoSituacional(
          origemId: 'confuso',
          titulo: titulo,
          resumo: 'Início do turno role 1d6: 1-2 normal, 3-4 pasmo, 5-6 ataca o mais próximo.',
        ),
      'doente' => AvisoSituacional(
          origemId: 'doente',
          titulo: titulo,
          resumo: 'Sob efeito de doença; consulte a descrição específica.',
        ),
      'enfeiticado' => AvisoSituacional(
          origemId: 'enfeiticado',
          titulo: titulo,
          resumo: 'Trata a fonte como aliado (+10 em Diplomacia para a fonte).',
        ),
      'enjoado' => AvisoSituacional(
          origemId: 'enjoado',
          titulo: titulo,
          resumo: 'Só pode fazer uma ação padrão OU de movimento por rodada.',
        ),
      'envenenado' => AvisoSituacional(
          origemId: 'envenenado',
          titulo: titulo,
          resumo: 'Sob efeito de veneno; aplique dano ou penalidade do veneno.',
        ),
      'fascinado' => AvisoSituacional(
          origemId: 'fascinado',
          titulo: titulo,
          resumo: 'Só observa a fonte; não pode agir nem se mover.',
        ),
      'inconsciente' => AvisoSituacional(
          origemId: 'inconsciente',
          titulo: titulo,
          resumo: 'Não pode fazer ações nem reações; está caído e indefeso.',
        ),
      'indefeso' => AvisoSituacional(
          origemId: 'indefeso',
          titulo: titulo,
          resumo: 'Falha automática em Reflexos; sujeito a golpe de misericórdia.',
        ),
      'lento' => AvisoSituacional(
          origemId: 'lento',
          titulo: titulo,
          resumo: 'Deslocamento reduzido à metade; não pode correr nem investir.',
        ),
      'paralisado' => AvisoSituacional(
          origemId: 'paralisado',
          titulo: titulo,
          resumo: 'Só pode fazer ações puramente mentais.',
        ),
      'pasmo' => AvisoSituacional(
          origemId: 'pasmo',
          titulo: titulo,
          resumo: 'Não pode fazer ações neste turno.',
        ),
      'petrificado' => AvisoSituacional(
          origemId: 'petrificado',
          titulo: titulo,
          resumo: 'Transformado em pedra (RD +8, inconsciente).',
        ),
      'surdo' => AvisoSituacional(
          origemId: 'surdo',
          titulo: titulo,
          resumo: 'Falha automática em Percepção para ouvir; chance de falha em magias.',
        ),
      'surpreendido' => AvisoSituacional(
          origemId: 'surpreendido',
          titulo: titulo,
          resumo: 'Não age na rodada de surpresa.',
        ),
      _ => null,
    };
  }

  /// Resumo curto dos efeitos automáticos e lembretes de uma condição para exibição na UI.
  static List<String> resumoCurtoCondicao(
    String condicaoId, {
    Map<String, CondicaoEntry> catalogo = const {},
  }) {
    final res = <String>[];
    switch (condicaoId) {
      case 'abalado':
        res.add('Perícias -2');
      case 'agarrado':
        res.addAll(['Ataque -2', 'Só armas leves/naturais']);
      case 'alquebrado':
        res.add('Custo de habilidades/magias +1 PM');
      case 'apavorado':
        res.addAll(['Perícias -5', 'Não se aproxima da fonte']);
      case 'atordoado':
        res.add('Sem ações');
      case 'caido':
        res.addAll([
          'Defesa -5 CaC / +5 distância',
          'Ataque CaC -5',
          'Desl. 1,5m',
        ]);
      case 'cego':
        res.addAll(['FOR/DES -5', 'Alvos têm camuflagem total']);
      case 'confuso':
        res.add('Role 1d6 no início do turno');
      case 'debilitado':
        res.add('Testes/perícias FOR, DES e CON -5');
      case 'desprevenido':
        res.addAll(['Defesa -5', 'Reflexos -5']);
      case 'doente':
        res.add('Efeito varia conforme a doença');
      case 'em_chamas':
        res.add('1d6 fogo por turno (ação padrão apaga)');
      case 'enfeiticado':
        res.add('Prestativo com a fonte');
      case 'enjoado':
        res.add('Apenas 1 ação (padrão ou mov.)');
      case 'enredado':
        res.add('Ataque -2');
      case 'envenenado':
        res.add('Efeito varia conforme o veneno');
      case 'esmorecido':
        res.add('Testes/perícias INT, SAB e CAR -5');
      case 'exausto':
        res.add('Acúmulo de Fatigado');
      case 'fascinado':
        res.addAll(['Percepção -5', 'Não age nem se move']);
      case 'fatigado':
        res.add('Escala para Exausto');
      case 'fraco':
        res.add('Testes/perícias FOR, DES e CON -2');
      case 'frustrado':
        res.add('Testes/perícias INT, SAB e CAR -2');
      case 'imovel':
        res.add('Deslocamento 0m');
      case 'inconsciente':
        res.add('Sem ações');
      case 'indefeso':
        res.addAll(['Defesa -10', 'Falha auto em Reflexos']);
      case 'lento':
        res.addAll(['Deslocamento ½', 'Sem correr/investir']);
      case 'ofuscado':
        res.addAll(['Ataque -2', 'Percepção -2']);
      case 'paralisado':
        res.add('Apenas ações mentais');
      case 'pasmo':
        res.add('Sem ações');
      case 'petrificado':
        res.add('RD +8');
      case 'sangrando':
        res.add('CON CD 15/turno ou 1d6 PV');
      case 'sobrecarregado':
        res.addAll(['Pen. Armadura -5', 'Deslocamento -3m']);
      case 'surdo':
        res.addAll(['Iniciativa -5', 'Falha em ouvir']);
      case 'surpreendido':
        res.add('Sem ações na surpresa');
      case 'vulneravel':
        res.add('Defesa -2');
    }

    final implicadas = condicoesImplicadasPorId[condicaoId];
    if (implicadas != null && implicadas.isNotEmpty) {
      final nomes = implicadas
          .map((id) => nomeCondicao(id, catalogo: catalogo))
          .join(', ');
      res.add('Implica: $nomes');
    }
    return res;
  }

  /// Formata deslocamento em metros preservando frações como `1,5m` e `4,5m`.
  static String formatarDeslocamento(double metros) {
    if ((metros - metros.roundToDouble()).abs() < 0.001) {
      return '${metros.round()}m';
    }
    return '${metros.toStringAsFixed(1).replaceAll('.', ',')}m';
  }

  /// Normaliza strings pt-BR para busca sem diferenciar acentos ou caixa.
  static String normalizarBusca(String texto) {
    const acentos = 'áàâãäéèêëíìîïóòôõöúùûüçñ';
    const sem = 'aaaaaeeeeiiiiooooouuuucn';
    final lower = texto.trim().toLowerCase();
    final buffer = StringBuffer();
    for (var i = 0; i < lower.length; i++) {
      final ch = lower[i];
      final idx = acentos.indexOf(ch);
      buffer.write(idx >= 0 ? sem[idx] : ch);
    }
    return buffer.toString();
  }
}
