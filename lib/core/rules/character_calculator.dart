import 'dart:math';

import '../../data/compendium/compendium_repository.dart';
import '../../data/compendium/models/compendium_models.dart';
import 'aprendizado_magia_service.dart';
import 'effect_engine.dart';
import 'models/calculo_models.dart';
import 'models/personagem_ficha.dart';
import 'regras_atributos.dart';

/// Fallback para `briga` (Lutador nível 1), ausente na tabela `poderes` do compêndio.
const PoderEntry _poderBrigaLutador = PoderEntry(
  id: 'briga',
  name: 'Briga',
  type: 'habilidade_classe',
  description:
      'Seus ataques desarmados causam 1d6 pontos de dano e podem causar dano letal ou não letal (sem penalidades). A cada quatro níveis, seu dano desarmado aumenta (1d8 no 5º, 1d10 no 9º, 2d6 no 13º, 2d8 no 17º e 2d10 no 20º).',
  effects: [],
  costs: [],
  prerequisites: [],
  classId: 'lutador',
  deities: [],
  hookTier: HookTier.manualOnly,
  hooks: [PoderHook(hook: 'manual_only', data: {'hook': 'manual_only'})],
  livroId: 't20_eja',
);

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
    final poderesCarregados = await compendium.listarPoderesPorIds(todosPoderIds);
    final poderesAtivos = <PoderEntry>[
      ...poderesCarregados,
      if (todosPoderIds.contains('briga') &&
          !poderesCarregados.any((p) => p.id == 'briga'))
        _poderBrigaLutador,
    ];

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
    final modCar = atributos['CAR']!.total;

    // 5. PV Máximo e PM Máximo
    final pvMax = _calcularPvMax(
      ficha: ficha,
      classesMap: classesMap,
      modCon: modCon,
      modCar: modCar,
      hookResult: hookResult,
    );
    final pmMax = _calcularPmMax(
      ficha: ficha,
      classesMap: classesMap,
      atributos: atributos,
      hookResult: hookResult,
    );

    // 6. Penalidade de Armadura (armadura + escudo + Chassi de Golem)
    final penArmadura = (armadura?.armorPenalty ?? 0).abs() +
        (escudo?.armorPenalty ?? 0).abs() +
        (raca?.id == 'golem' ? 2 : 0);

    // 7. Defesa
    final destrezaLimitada = armadura?.isHeavy ?? false;
    final defesa = _calcularDefesa(
      ficha: ficha,
      modDes: modDes,
      modCar: modCar,
      destrezaLimitada: destrezaLimitada,
      armadura: armadura,
      escudo: escudo,
      hookResult: hookResult,
    );

    // 8. Perícias
    final periciasCalculadas = _calcularPericias(
      ficha: ficha,
      raca: raca,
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

    final cargaBruta = modFor >= 0 ? 10 + (2 * modFor) : max(1, 10 + modFor);
    final cargaBase =
        raca?.size == 'minúsculo' ? max(1, cargaBruta ~/ 2) : cargaBruta;
    final parcelasCarga = <ParcelaCalculo>[
      ParcelaCalculo(
        rotulo: raca?.size == 'minúsculo'
            ? 'Base (FOR, Minúsculo ½)'
            : 'Base (FOR)',
        valor: cargaBase,
      ),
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
    final rdTipada = <String, ValorCalculado>{
      for (final entry in hookResult.bonusRdTipada.entries)
        entry.key: ValorCalculado(
          total: max(0, _somar(entry.value)),
          parcelas: entry.value,
        ),
    };

    return FichaCalculada(
      atributos: atributos,
      pvMax: pvMax,
      pmMax: pmMax,
      defesa: defesa,
      deslocamentoMetros: deslocamento,
      cargaMaxima: cargaMaxima,
      rdPadrao: rdPadrao,
      rdTipada: rdTipada,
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

      final attrPerdaTormenta = (ficha.linhagemFeiticeiro == 'rubra'
              ? AtributosT20.normalizar(
                  ficha.escolhasHooks['linhagem_rubra_atributo'] as String?,
                )
              : null) ??
          'CAR';
      if (sigla == attrPerdaTormenta && perdaCarisma > 0) {
        parcelas.add(
          ParcelaCalculo(
            rotulo: 'Tormenta (Perda de $attrPerdaTormenta)',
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
    required int modCar,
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

    // Feiticeiro Dracônico: soma Carisma nos PV iniciais.
    if (ficha.linhagemFeiticeiro == 'draconica' &&
        modCar > 0 &&
        ficha.classes.any(
          (c) => c.classeId == 'arcanista' && c.caminho == 'feiticeiro',
        )) {
      parcelas.add(
        ParcelaCalculo(rotulo: 'Linhagem Dracônica (CAR)', valor: modCar),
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
    required Map<String, ValorCalculado> atributos,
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
        // Soma atributo-chave no total de PM (conjuradores via AprendizadoMagiaService + Paladino Abençoado).
        final chaveAtrib = c.classeId == 'paladino'
            ? 'CAR'
            : AprendizadoMagiaService.regraParaClasse(
                classeId: c.classeId,
                caminhoArcanista: c.caminho,
              )?.atributoChave;
        if (chaveAtrib != null) {
          final mod = atributos[chaveAtrib]?.total ?? 0;
          if (mod > 0) {
            parcelas.add(
              ParcelaCalculo(
                rotulo: '${entry.name} ($chaveAtrib)',
                valor: mod,
              ),
            );
          }
        }
      }
    }

    for (final p in hookResult.bonusStats['pm'] ?? const <ParcelaCalculo>[]) {
      parcelas.add(p);
    }
    for (final p
        in hookResult.bonusStats['pm_por_nivel'] ?? const <ParcelaCalculo>[]) {
      parcelas.add(
        ParcelaCalculo(
          rotulo: '${p.rotulo} (×$nivelTotal)',
          valor: p.valor * nivelTotal,
          fonte: p.fonte,
        ),
      );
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
    required int modCar,
    required bool destrezaLimitada,
    required ArmaduraEntry? armadura,
    required EscudoEntry? escudo,
    required HookEvaluationResult hookResult,
  }) {
    final parcelas = <ParcelaCalculo>[
      const ParcelaCalculo(rotulo: 'Base', valor: 10),
    ];

    final temAutoconfianca = ficha.classes.any((c) => c.classeId == 'nobre');
    if (!destrezaLimitada) {
      if (temAutoconfianca && modCar > modDes) {
        parcelas.add(ParcelaCalculo(rotulo: 'CAR (Autoconfiança)', valor: modCar));
      } else {
        parcelas.add(ParcelaCalculo(rotulo: 'DES', valor: modDes));
      }
    } else {
      parcelas.add(const ParcelaCalculo(rotulo: 'DES (Armadura Pesada)', valor: 0));
    }

    // Bucaneiro (Insolência): soma CAR na Defesa, limitado pelo nível de Bucaneiro, sem armadura pesada.
    final nivelBucaneiro = ficha.classes
        .where((c) => c.classeId == 'bucaneiro')
        .fold<int>(0, (acc, c) => acc + c.nivel);
    if (nivelBucaneiro > 0 && !destrezaLimitada && modCar > 0) {
      parcelas.add(
        ParcelaCalculo(
          rotulo: 'Insolência (CAR)',
          valor: min(modCar, nivelBucaneiro),
          fonte: 'insolencia',
        ),
      );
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
    required RacaEntry? raca,
    required List<PericiaEntry> periciasCatalogo,
    required Map<String, ValorCalculado> atributos,
    required int penArmadura,
    required HookEvaluationResult hookResult,
  }) {
    final metadeNivel = ficha.nivelTotal ~/ 2;
    final bonusTreino = ficha.bonusTreinamento;
    final bonusTamanhoFurtividade = switch (raca?.size) {
      'pequeno' => 2,
      'minúsculo' => 5,
      _ => 0,
    };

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

      if (pericia.id == 'furtividade' && bonusTamanhoFurtividade != 0) {
        parcelas.add(
          ParcelaCalculo(
            rotulo: 'Tamanho (${raca!.size})',
            valor: bonusTamanhoFurtividade,
          ),
        );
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

  static const Set<String> _armasHeredrimm = {
    'machadinha',
    'machado_de_batalha',
    'machado_de_guerra',
    'marreta',
    'martelo_de_guerra',
    'picareta',
    'machado_anao',
  };

  /// Calcula bônus de ataque e dano de uma arma considerando perícia, atributo, toggles e raça.
  AtaqueCalculado calcularAtaqueArma(
    PersonagemFicha ficha,
    FichaCalculada calc,
    ArmaEntry arma, {
    ItemInventarioFicha? item,
  }) {
    final distancia = arma.usaDestrezaAtaque ||
        (arma.range != null && arma.range!.isNotEmpty && !arma.isArremessavel);
    final periciaBaseId = distancia ? 'pontaria' : 'luta';
    final periciaBase = calc.pericia(periciaBaseId);
    final parcelasAtk = <ParcelaCalculo>[
      ParcelaCalculo(
        rotulo: periciaBase?.pericia.name ?? (distancia ? 'Pontaria' : 'Luta'),
        valor: periciaBase?.total ?? 0,
      ),
    ];

    final modFor = calc.atributo('FOR');
    final parcelasDano = <ParcelaCalculo>[];
    if ((!distancia || arma.usaForcaDano) && modFor != 0) {
      parcelasDano.add(ParcelaCalculo(rotulo: 'FOR', valor: modFor));
    }

    if (ficha.racaId == 'anao' && _armasHeredrimm.contains(arma.id)) {
      parcelasAtk.add(
        const ParcelaCalculo(rotulo: 'Tradição de Heredrimm', valor: 2),
      );
    }
    if (ficha.racaId == 'sereia_tritao' &&
        const {'tridente', 'azagaia', 'lanca'}.contains(arma.id)) {
      parcelasDano.add(
        const ParcelaCalculo(rotulo: 'Mestre do Tridente', valor: 2),
      );
    }

    for (final t in calc.togglesCombate.where((t) => t.ativo)) {
      if (t.attackBonus != 0) {
        parcelasAtk.add(ParcelaCalculo(rotulo: t.nome, valor: t.attackBonus));
      }
      if (t.damageBonus != 0 && (!distancia || arma.isArremessavel)) {
        parcelasDano.add(ParcelaCalculo(rotulo: t.nome, valor: t.damageBonus));
      }
    }

    return AtaqueCalculado(
      armaId: arma.id,
      nome: arma.name,
      danoBase: arma.damage ?? '1d4',
      bonusAtaque: ValorCalculado(
        total: _somar(parcelasAtk),
        parcelas: parcelasAtk,
      ),
      bonusDano: ValorCalculado(
        total: _somar(parcelasDano),
        parcelas: parcelasDano,
      ),
      critico: arma.critical ?? 'x2',
      tipoDano: arma.damageType ?? '',
      alcance: arma.range,
      equipado: item?.equipado ?? true,
      melhorias: item?.melhorias ?? const [],
    );
  }

  /// CD padrão de magias em T20: 10 + ½ nível + modificador do atributo-chave.
  int calcularCdMagia(
    PersonagemFicha ficha,
    FichaCalculada calc,
    String atributoChave,
  ) =>
      10 + (ficha.nivelTotal ~/ 2) + calc.atributo(atributoChave);

  static int _somar(List<ParcelaCalculo> parcelas) =>
      parcelas.fold<int>(0, (acc, p) => acc + p.valor);
}
