import 'dart:math';

import '../../data/compendium/compendium_repository.dart';
import '../../data/compendium/models/compendium_models.dart';
import 'effect_engine.dart';
import 'models/calculo_models.dart';
import 'models/personagem_ficha.dart';
import 'regras_atributos.dart';

/// Motor determinístico de cálculo da Ficha de Tormenta20 — Edição Jogo do Ano.
///
/// Ordem fixa do pipeline (sem mutação):
///   1. Carrega entradas do Compêndio (Raça, Classes, Poderes, Perícias, Armadura, Escudo)
///   2. Avalia Hooks via [EffectEngine]
///   3. Atributos finais (Base + Raça + Hooks + Perda de Carisma da Tormenta)
///   4. PV Máximo e PM Máximo
///   5. Defesa (10 + DES limitada em armadura pesada + Armadura + Escudo + Hooks + Condições + Manual)
///   6. Perícias (½ Nível + Atributo + Treino + Hooks + Penalidade de Armadura + Condições + Manual)
///   7. Deslocamento, Carga Máxima e RD
class CharacterCalculator {
  final CompendiumRepository compendium;
  final EffectEngine effectEngine;

  const CharacterCalculator(
    this.compendium, {
    this.effectEngine = const EffectEngine(),
  });

  Future<FichaCalculada> calcular(PersonagemFicha ficha) async {
    final raca =
        ficha.racaId != null ? await compendium.obterRaca(ficha.racaId!) : null;
    final periciasCatalogo = await compendium.listarPericias();

    final classesMap = <String, ClasseEntry>{};
    for (final c in ficha.classes) {
      final entry = await compendium.obterClasse(c.classeId);
      if (entry != null) classesMap[c.classeId] = entry;
    }

    final armadura = ficha.armaduraId != null
        ? (await compendium.listarArmaduras())
            .where((a) => a.id == ficha.armaduraId)
            .firstOrNull
        : null;
    final escudo = ficha.escudoId != null
        ? (await compendium.listarEscudos())
            .where((e) => e.id == ficha.escudoId)
            .firstOrNull
        : null;

    // 1. Reúne todos os poderes ativos (habilidades raciais + habilidades de classe por nível + escolhidos)
    final todosPoderIds = <String>{
      if (raca != null) ...raca.racialAbilities,
      ..._extrairHabilidadesDeClassePorNivel(ficha, classesMap),
      ...ficha.todosPoderesEscolhidosIds,
    };
    final poderesAtivos = await compendium.listarPoderesPorIds(todosPoderIds);

    // 2. Avalia Hooks em 3 camadas
    final hookCtx = HookEvaluationContext(
      ficha: ficha,
      poderesAtivos: poderesAtivos,
      armaduraEquipada: armadura,
      escudoEquipado: escudo,
    );
    final hookResult = effectEngine.avaliar(hookCtx);

    // 3. Calcula contagem da Tormenta e Perda de Carisma
    final poderesTormenta =
        poderesAtivos.where((p) => p.type == 'poder_tormenta').toList();
    final totalTormentaEscalonamento = poderesTormenta.length +
        hookResult.bonusContagemTormentaSemPerdaCarisma;
    final tormentaComPerdaCarisma = poderesTormenta
        .where((p) => !hookResult.poderesTormentaIsentosPerdaCarisma.contains(p.id))
        .length;
    final perdaCarisma = tormentaComPerdaCarisma <= 0
        ? 0
        : 1 + ((tormentaComPerdaCarisma - 1) ~/ 2);

    // 4. Atributos Finais
    final atributos = _calcularAtributos(
      ficha: ficha,
      raca: raca,
      hookResult: hookResult,
      perdaCarisma: perdaCarisma,
    );

    final modFor = atributos['FOR']!.total;
    final modDes = atributos['DES']!.total;
    final modCon = atributos['CON']!.total;

    // 5. PV Máximo e PM Máximo
    final pvMax = _calcularPvMax(
      ficha: ficha,
      classesMap: classesMap,
      modCon: modCon,
      hookResult: hookResult,
    );
    final pmMax = _calcularPmMax(
      ficha: ficha,
      classesMap: classesMap,
      hookResult: hookResult,
    );

    // 6. Penalidade de Armadura (armadura + escudo; valores já vêm negativos ou 0 no SQLite)
    final penArmadura = (armadura?.armorPenalty ?? 0).abs() +
        (escudo?.armorPenalty ?? 0).abs();

    // 7. Defesa
    final destrezaLimitada = armadura?.isHeavy ?? false;
    final defesa = _calcularDefesa(
      ficha: ficha,
      modDes: modDes,
      destrezaLimitada: destrezaLimitada,
      armadura: armadura,
      escudo: escudo,
      hookResult: hookResult,
    );

    // 8. Perícias
    final periciasCalculadas = _calcularPericias(
      ficha: ficha,
      periciasCatalogo: periciasCatalogo,
      atributos: atributos,
      penArmadura: penArmadura,
      hookResult: hookResult,
    );

    // 9. Deslocamento, Carga e RD
    final deslocamentoBase = raca?.movement ?? 9;
    final parcelasDesl = <ParcelaCalculo>[
      ParcelaCalculo(rotulo: 'Raça', valor: deslocamentoBase),
      ...?hookResult.bonusStats['deslocamento'],
    ];
    if (ficha.condicoesAtivasIds.contains('imovel')) {
      parcelasDesl.add(
        ParcelaCalculo(rotulo: 'Imóvel', valor: -deslocamentoBase),
      );
    }
    final deslocamento = ValorCalculado(
      total: max(0, _somar(parcelasDesl)),
      parcelas: parcelasDesl,
    );

    final cargaBase = modFor >= 0 ? 10 + (2 * modFor) : max(1, 10 + modFor);
    final parcelasCarga = <ParcelaCalculo>[
      ParcelaCalculo(rotulo: 'Base (FOR)', valor: cargaBase),
      ...?hookResult.bonusStats['carga'],
    ];
    final cargaMaxima = ValorCalculado(
      total: max(1, _somar(parcelasCarga)),
      parcelas: parcelasCarga,
    );

    final parcelasRd = <ParcelaCalculo>[...?hookResult.bonusStats['rd']];
    final rdPadrao = ValorCalculado(
      total: max(0, _somar(parcelasRd)),
      parcelas: parcelasRd,
    );

    return FichaCalculada(
      atributos: atributos,
      pvMax: pvMax,
      pmMax: pmMax,
      defesa: defesa,
      deslocamentoMetros: deslocamento,
      cargaMaxima: cargaMaxima,
      rdPadrao: rdPadrao,
      penalidadeArmaduraTotal: penArmadura,
      destrezaLimitadaPorArmaduraPesada: destrezaLimitada,
      totalPoderesTormentaEscalonamento: totalTormentaEscalonamento,
      perdaCarismaTormenta: perdaCarisma,
      pericias: periciasCalculadas,
      poderes: hookResult.poderesAvaliados,
      escolhasPendentes: hookResult.escolhasPendentes,
      togglesCombate: hookResult.togglesCombate,
    );
  }

  Set<String> _extrairHabilidadesDeClassePorNivel(
    PersonagemFicha ficha,
    Map<String, ClasseEntry> classesMap,
  ) {
    final result = <String>{};
    for (final c in ficha.classes) {
      final entry = classesMap[c.classeId];
      if (entry == null) continue;
      for (final step in entry.progression) {
        final lvl = (step['level'] as num?)?.toInt() ?? 99;
        if (lvl > c.nivel) continue;
        final abilities = (step['abilities'] as List?) ?? const [];
        for (final ab in abilities) {
          final id = ab.toString();
          if (!id.startsWith('poder_de_')) {
            result.add(id);
          }
        }
      }
    }
    return result;
  }

  Map<String, ValorCalculado> _calcularAtributos({
    required PersonagemFicha ficha,
    required RacaEntry? raca,
    required HookEvaluationResult hookResult,
    required int perdaCarisma,
  }) {
    final racaNormalizada = <String, int>{};
    if (raca != null) {
      raca.attributeBonuses.forEach((k, v) {
        final sigla = AtributosT20.normalizar(k);
        if (sigla != null) racaNormalizada[sigla] = v;
      });
    }

    final mapa = <String, ValorCalculado>{};
    for (final sigla in AtributosT20.siglas) {
      final base = ficha.atributosBase[sigla] ?? 0;
      final parcelas = <ParcelaCalculo>[
        ParcelaCalculo(rotulo: 'Base', valor: base),
      ];

      final bonusRacaFixo = racaNormalizada[sigla] ?? 0;
      if (bonusRacaFixo != 0) {
        parcelas.add(
          ParcelaCalculo(rotulo: raca?.name ?? 'Raça', valor: bonusRacaFixo),
        );
      }

      final bonusRacaVar = ficha.atributosVariaveisRaca
          .where((a) => AtributosT20.normalizar(a) == sigla)
          .length;
      if (bonusRacaVar > 0) {
        parcelas.add(
          ParcelaCalculo(
            rotulo: '${raca?.name ?? "Raça"} (Escolha)',
            valor: bonusRacaVar,
          ),
        );
      }

      final hookParcelas = hookResult.bonusAtributos[sigla];
      if (hookParcelas != null) {
        parcelas.addAll(hookParcelas);
      }

      if (sigla == 'CAR' && perdaCarisma > 0) {
        parcelas.add(
          ParcelaCalculo(
            rotulo: 'Tormenta (Perda de CAR)',
            valor: -perdaCarisma,
          ),
        );
      }

      mapa[sigla] = ValorCalculado(total: _somar(parcelas), parcelas: parcelas);
    }
    return mapa;
  }

  ValorCalculado _calcularPvMax({
    required PersonagemFicha ficha,
    required Map<String, ClasseEntry> classesMap,
    required int modCon,
    required HookEvaluationResult hookResult,
  }) {
    final parcelas = <ParcelaCalculo>[];
    final nivelTotal = ficha.nivelTotal;

    if (ficha.classes.isNotEmpty) {
      final primeira = ficha.classes.first;
      final primeiraEntry = classesMap[primeira.classeId];
      if (primeiraEntry != null) {
        parcelas.add(
          ParcelaCalculo(
            rotulo: '${primeiraEntry.name} (1º nível)',
            valor: primeiraEntry.initialHp,
          ),
        );
        if (primeira.nivel > 1) {
          parcelas.add(
            ParcelaCalculo(
              rotulo: '${primeiraEntry.name} (+${primeira.nivel - 1} níveis)',
              valor: (primeira.nivel - 1) * primeiraEntry.hpPerLevel,
            ),
          );
        }
      }
      for (final extra in ficha.classes.skip(1)) {
        final entry = classesMap[extra.classeId];
        if (entry != null) {
          parcelas.add(
            ParcelaCalculo(
              rotulo: '${entry.name} (${extra.nivel} níveis)',
              valor: extra.nivel * entry.hpPerLevel,
            ),
          );
        }
      }
    }

    if (modCon != 0) {
      parcelas.add(
        ParcelaCalculo(rotulo: 'CON × $nivelTotal', valor: modCon * nivelTotal),
      );
    }

    for (final p in hookResult.bonusStats['pv'] ?? const <ParcelaCalculo>[]) {
      parcelas.add(p);
    }
    for (final p
        in hookResult.bonusStats['pv_por_nivel'] ?? const <ParcelaCalculo>[]) {
      parcelas.add(
        ParcelaCalculo(
          rotulo: '${p.rotulo} (×$nivelTotal)',
          valor: p.valor * nivelTotal,
          fonte: p.fonte,
        ),
      );
    }

    if (ficha.bonusManualPv != 0) {
      parcelas.add(ParcelaCalculo(rotulo: 'Manual', valor: ficha.bonusManualPv));
    }

    return ValorCalculado(total: max(1, _somar(parcelas)), parcelas: parcelas);
  }

  ValorCalculado _calcularPmMax({
    required PersonagemFicha ficha,
    required Map<String, ClasseEntry> classesMap,
    required HookEvaluationResult hookResult,
  }) {
    final parcelas = <ParcelaCalculo>[];
    final nivelTotal = ficha.nivelTotal;

    for (final c in ficha.classes) {
      final entry = classesMap[c.classeId];
      if (entry != null) {
        parcelas.add(
          ParcelaCalculo(
            rotulo: '${entry.name} (${c.nivel} níveis)',
            valor: c.nivel * entry.pmPerLevel,
          ),
        );
      }
    }

    for (final p in hookResult.bonusStats['pm'] ?? const <ParcelaCalculo>[]) {
      parcelas.add(p);
    }
    for (final p in hookResult.bonusStats['pm_cada_2_niveis'] ??
        const <ParcelaCalculo>[]) {
      final ganho = (nivelTotal ~/ 2) * p.valor;
      if (ganho != 0) {
        parcelas.add(
          ParcelaCalculo(rotulo: p.rotulo, valor: ganho, fonte: p.fonte),
        );
      }
    }

    if (ficha.bonusManualPm != 0) {
      parcelas.add(ParcelaCalculo(rotulo: 'Manual', valor: ficha.bonusManualPm));
    }

    return ValorCalculado(total: max(0, _somar(parcelas)), parcelas: parcelas);
  }

  ValorCalculado _calcularDefesa({
    required PersonagemFicha ficha,
    required int modDes,
    required bool destrezaLimitada,
    required ArmaduraEntry? armadura,
    required EscudoEntry? escudo,
    required HookEvaluationResult hookResult,
  }) {
    final parcelas = <ParcelaCalculo>[
      const ParcelaCalculo(rotulo: 'Base', valor: 10),
    ];

    if (!destrezaLimitada) {
      parcelas.add(ParcelaCalculo(rotulo: 'DES', valor: modDes));
    } else {
      parcelas.add(const ParcelaCalculo(rotulo: 'DES (Armadura Pesada)', valor: 0));
    }

    if (armadura != null && armadura.defenseBonus != 0) {
      parcelas.add(
        ParcelaCalculo(rotulo: armadura.name, valor: armadura.defenseBonus),
      );
    }
    if (escudo != null && escudo.defenseBonus != 0) {
      parcelas.add(
        ParcelaCalculo(rotulo: escudo.name, valor: escudo.defenseBonus),
      );
    }

    for (final p
        in hookResult.bonusStats['defesa'] ?? const <ParcelaCalculo>[]) {
      parcelas.add(p);
    }

    // Condições oficiais que afetam Defesa
    final conds = ficha.condicoesAtivasIds.toSet();
    if (conds.contains('vulneravel')) {
      parcelas.add(const ParcelaCalculo(rotulo: 'Vulnerável', valor: -2));
    }
    if (conds.contains('desprevenido') || conds.contains('surpreendido')) {
      parcelas.add(const ParcelaCalculo(rotulo: 'Desprevenido', valor: -5));
    }
    if (conds.contains('indefeso') || conds.contains('inconsciente')) {
      parcelas.add(const ParcelaCalculo(rotulo: 'Indefeso', valor: -10));
    }

    if (ficha.bonusManualDefesa != 0) {
      parcelas.add(
        ParcelaCalculo(rotulo: 'Manual', valor: ficha.bonusManualDefesa),
      );
    }

    return ValorCalculado(total: _somar(parcelas), parcelas: parcelas);
  }

  Map<String, PericiaCalculada> _calcularPericias({
    required PersonagemFicha ficha,
    required List<PericiaEntry> periciasCatalogo,
    required Map<String, ValorCalculado> atributos,
    required int penArmadura,
    required HookEvaluationResult hookResult,
  }) {
    final metadeNivel = ficha.nivelTotal ~/ 2;
    final bonusTreino = ficha.bonusTreinamento;

    final treinadas = <String>{
      ...ficha.periciasTreinadasIds,
      ...ficha.periciasOrigemIds,
      ...ficha.classes.expand((c) => c.periciasEscolhidasIds),
      ...hookResult.periciasTreinadasPorHook,
    };

    final conds = ficha.condicoesAtivasIds.toSet();
    final penalidadeMedo = conds.contains('apavorado')
        ? -5
        : (conds.contains('abalado') ? -2 : 0);

    final resultado = <String, PericiaCalculada>{};
    for (final pericia in periciasCatalogo) {
      final ehTreinada = treinadas.contains(pericia.id);
      final siglaAtrib = AtributosT20.normalizar(pericia.atributo) ?? 'FOR';
      final modAtrib = atributos[siglaAtrib]?.total ?? 0;

      final parcelas = <ParcelaCalculo>[
        ParcelaCalculo(rotulo: '½ Nível', valor: metadeNivel),
        ParcelaCalculo(rotulo: siglaAtrib, valor: modAtrib),
      ];

      if (ehTreinada) {
        parcelas.add(ParcelaCalculo(rotulo: 'Treino', valor: bonusTreino));
      }

      for (final p
          in hookResult.bonusPericias[pericia.id] ?? const <ParcelaCalculo>[]) {
        parcelas.add(p);
      }

      if (pericia.armorPenalty && penArmadura > 0) {
        parcelas.add(
          ParcelaCalculo(rotulo: 'Pen. Armadura', valor: -penArmadura),
        );
      }

      if (penalidadeMedo != 0) {
        parcelas.add(
          ParcelaCalculo(
            rotulo: conds.contains('apavorado') ? 'Apavorado' : 'Abalado',
            valor: penalidadeMedo,
          ),
        );
      }

      final manual = ficha.bonusManualPericias[pericia.id] ?? 0;
      if (manual != 0) {
        parcelas.add(ParcelaCalculo(rotulo: 'Manual', valor: manual));
      }

      resultado[pericia.id] = PericiaCalculada(
        pericia: pericia,
        total: _somar(parcelas),
        treinada: ehTreinada,
        bloqueadaSemTreino: pericia.trainedOnly && !ehTreinada,
        parcelas: parcelas,
      );
    }
    return resultado;
  }

  static int _somar(List<ParcelaCalculo> parcelas) =>
      parcelas.fold<int>(0, (acc, p) => acc + p.valor);
}
