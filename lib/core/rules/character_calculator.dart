import 'dart:math';

import '../../data/compendium/compendium_repository.dart';
import '../../data/compendium/models/compendium_models.dart';
import 'aprendizado_magia_service.dart';
import 'condition_engine.dart';
import 'dice_roll_service.dart';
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
  final ConditionEngine conditionEngine;

  const CharacterCalculator(
    this.compendium, {
    this.effectEngine = const EffectEngine(),
    this.conditionEngine = const ConditionEngine(),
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

    final todasArmas = await compendium.listarArmas();
    final armasMap = {for (final a in todasArmas) a.id: a};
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
    final todosItens = await compendium.listarItens();
    final itensMap = {for (final i in todosItens) i.id: i};

    // Calcula carga atual e itens vestidos diretamente no domínio
    var cargaAtual = 0.0;
    for (final item in ficha.armas) {
      final base = armasMap[item.id]?.weight ?? 1.0;
      final pesoUnit = item.melhorias.contains('discreto')
          ? max(1.0, base - 1.0)
          : base;
      cargaAtual += pesoUnit * item.quantidade;
    }
    if (armadura != null) {
      final base = armadura.weight ?? 2.0;
      cargaAtual += ficha.armaduraMelhorias.contains('discreto')
          ? max(1.0, base - 1.0)
          : base;
    }
    if (escudo != null) {
      final base = escudo.weight ?? 1.0;
      cargaAtual += ficha.escudoMelhorias.contains('discreto')
          ? max(1.0, base - 1.0)
          : base;
    }
    var itensVestidosCount = 0;
    for (final item in ficha.itens) {
      final entry = itensMap[item.id];
      final pesoUnit = item.id == 'sela' ? 0.0 : (entry?.weight ?? 0.5);
      cargaAtual += pesoUnit * item.quantidade;
      if (item.equipado && entry?.category == 'vestuario') {
        itensVestidosCount += 1;
      }
    }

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

    // 4b. Carga máxima & Sobrecarga automática -> alimenta ConditionEngine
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
    final sobrecarregadoPorCarga = cargaAtual > cargaMaxima.total;

    final condicoesLista = await compendium.listarCondicoes();
    final condicoesMap = {for (final c in condicoesLista) c.id: c};
    final imuneReducaoDesl = raca?.id == 'anao' || raca?.id == 'golem';
    final condResult = conditionEngine.avaliar(
      condicoesAtivasIds: [
        ...ficha.condicoesAtivasIds,
        if (sobrecarregadoPorCarga &&
            !ficha.condicoesAtivasIds.contains('sobrecarregado'))
          'sobrecarregado',
      ],
      catalogo: condicoesMap,
      efeitosTemporarios: ficha.efeitosTemporarios,
      imuneReducaoDeslocamento: imuneReducaoDesl,
      acumularPenalidadesMesmoEfeito: ficha.acumularPenalidadesCondicoes,
    );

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

    // 6. Penalidade de Armadura (armadura/escudo com melhorias/mitral + Chassi de Golem + Casaco Longo + Sobrecarregado)
    var penArm = armadura?.armorPenalty.abs() ?? 0;
    if (armadura != null) {
      if (ficha.armaduraMelhorias.contains('reforcada')) penArm += 1;
      if (ficha.armaduraMelhorias.contains('ajustada')) penArm -= 1;
      if (ficha.armaduraMelhorias.contains('sob_medida') ||
          ficha.armaduraMaterial == 'mitral') {
        penArm -= 2;
      }
      penArm = max(0, penArm);
    }
    var penEsc = escudo?.armorPenalty.abs() ?? 0;
    if (escudo != null) {
      if (ficha.escudoMelhorias.contains('reforcada')) penEsc += 1;
      if (ficha.escudoMelhorias.contains('ajustada')) penEsc -= 1;
      if (ficha.escudoMelhorias.contains('sob_medida') ||
          ficha.escudoMaterial == 'mitral') {
        penEsc -= 2;
      }
      penEsc = max(0, penEsc);
    }
    final penCasaco = ficha.itens.any((i) => i.equipado && i.id == 'casaco_longo')
        ? 2
        : 0;
    final penArmadura = penArm +
        penEsc +
        (raca?.id == 'golem' ? 2 : 0) +
        penCasaco +
        condResult.bonusPenalidadeArmadura;

    final primeiraClasse = ficha.classes.isNotEmpty
        ? classesMap[ficha.classes.first.classeId]
        : null;
    final temPoderProf = todosPoderIds.contains('proficiencia');
    final armorsProf = primeiraClasse?.proficiencies['armors'];
    final profArmaduraLeve =
        temPoderProf || (primeiraClasse != null && primeiraClasse.id != 'arcanista');
    final profArmaduraPesada = temPoderProf ||
        (armorsProf is List && armorsProf.contains('pesadas'));
    final profEscudo =
        temPoderProf || (primeiraClasse?.proficiencies['shields'] == true);

    var penArmaduraSemProf = 0;
    if (armadura != null) {
      final proficiente =
          armadura.isHeavy ? profArmaduraPesada : profArmaduraLeve;
      if (!proficiente) {
        penArmaduraSemProf += penArm;
      }
    }
    if (escudo != null && !profEscudo) {
      penArmaduraSemProf += penEsc;
    }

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
      condResult: condResult,
    );

    // 8. Perícias
    final periciasCalculadas = _calcularPericias(
      ficha: ficha,
      raca: raca,
      periciasCatalogo: periciasCatalogo,
      atributos: atributos,
      penArmadura: penArmadura,
      penArmaduraSemProficiencia: penArmaduraSemProf,
      armadura: armadura,
      escudo: escudo,
      hookResult: hookResult,
      condResult: condResult,
    );

    // 9. Deslocamento e RD
    final deslocamentoBase = raca?.movement ?? 9;
    final parcelasDesl = <ParcelaCalculo>[
      ParcelaCalculo(rotulo: 'Raça', valor: deslocamentoBase),
      if (destrezaLimitada && !imuneReducaoDesl)
        const ParcelaCalculo(rotulo: 'Armadura Pesada', valor: -3),
      ...?hookResult.bonusStats['deslocamento'],
      ...condResult.parcelasDeslocamento,
      if (ficha.bonusManualDeslocamento != 0)
        ParcelaCalculo(rotulo: 'Manual', valor: ficha.bonusManualDeslocamento),
    ];
    final deslAntesFixo = max(0, _somar(parcelasDesl));
    final double deslocamentoEfetivo;
    if (condResult.deslocamentoFixo != null) {
      deslocamentoEfetivo = condResult.deslocamentoFixo!;
      if (deslocamentoEfetivo == 0.0 && deslAntesFixo > 0) {
        parcelasDesl.add(
          ParcelaCalculo(rotulo: 'Imóvel', valor: -deslAntesFixo),
        );
      }
    } else {
      deslocamentoEfetivo =
          deslAntesFixo * condResult.deslocamentoMultiplicador;
    }
    final deslocamento = ValorCalculado(
      total: max(0, _somar(parcelasDesl)),
      parcelas: parcelasDesl,
    );

    final parcelasRd = <ParcelaCalculo>[
      ...?hookResult.bonusStats['rd'],
      ...condResult.parcelasRd,
      if (armadura != null && ficha.armaduraMaterial == 'adamante')
        ParcelaCalculo(
          rotulo: '${armadura.name} (Adamante)',
          valor: armadura.isHeavy ? 5 : 2,
        ),
      if (escudo != null && ficha.escudoMaterial == 'adamante')
        ParcelaCalculo(rotulo: '${escudo.name} (Adamante)', valor: 2),
      if (ficha.bonusManualRd != 0)
        ParcelaCalculo(rotulo: 'Manual', valor: ficha.bonusManualRd),
    ];
    final rdPadrao = ValorCalculado(
      total: max(0, _somar(parcelasRd)),
      parcelas: parcelasRd,
    );
    final rdTipadaBruta = <String, List<ParcelaCalculo>>{
      for (final entry in hookResult.bonusRdTipada.entries)
        entry.key: [...entry.value],
    };
    if (armadura != null && ficha.armaduraMaterial == 'gelo_eterno') {
      rdTipadaBruta
          .putIfAbsent('fogo', () => <ParcelaCalculo>[])
          .add(
            ParcelaCalculo(
              rotulo: '${armadura.name} (Gelo Eterno)',
              valor: armadura.isHeavy ? 10 : 5,
            ),
          );
    }
    if (escudo != null && ficha.escudoMaterial == 'gelo_eterno') {
      rdTipadaBruta
          .putIfAbsent('fogo', () => <ParcelaCalculo>[])
          .add(ParcelaCalculo(rotulo: '${escudo.name} (Gelo Eterno)', valor: 5));
    }
    for (final entry in ficha.bonusManualRdTipada.entries) {
      if (entry.value == 0) continue;
      rdTipadaBruta
          .putIfAbsent(entry.key, () => <ParcelaCalculo>[])
          .add(ParcelaCalculo(rotulo: 'Manual', valor: entry.value));
    }
    final rdTipada = <String, ValorCalculado>{
      for (final entry in rdTipadaBruta.entries)
        if (_somar(entry.value) > 0)
          entry.key: ValorCalculado(
            total: max(0, _somar(entry.value)),
            parcelas: entry.value,
          ),
    };

    // Proficiências de armas e resumo legível (exclusivamente da classe inicial + poder + extras)
    final proficienciasArmas = <String>{'simples'};
    final proficiencias = <String>{'Armas Simples'};
    final weapons = primeiraClasse?.proficiencies['weapons'];
    if (weapons is List) {
      for (final w in weapons) {
        final low = w.toString().toLowerCase();
        proficienciasArmas.add(low);
        if (low == 'marciais') proficiencias.add('Armas Marciais');
        if (low == 'exoticas') proficiencias.add('Armas Exóticas');
        if (low == 'fogo') proficiencias.add('Armas de Fogo');
      }
    }
    if (profArmaduraLeve && raca?.id != 'golem') {
      proficiencias.add('Armaduras Leves');
    }
    if (profArmaduraPesada) proficiencias.add('Armaduras Pesadas');
    if (profEscudo) proficiencias.add('Escudos');
    if (temPoderProf) {
      // ponytail: poder proficiencia libera categorias até seleção granular.
      proficienciasArmas.addAll(const {'marciais', 'exoticas', 'fogo'});
      proficiencias.add('Proficiência (Poder)');
    }
    if (raca?.id == 'anao') {
      proficienciasArmas.add('machado_anao');
      proficiencias.add('Machado Anão (Simples)');
    }
    if (raca?.id == 'sereia_tritao') {
      proficienciasArmas.add('tridente');
      proficiencias.add('Tridente (Simples)');
    }
    for (final extra in ficha.proficienciasExtras) {
      final limpo = extra.trim();
      if (limpo.isEmpty) continue;
      proficiencias.add(limpo);
      final norm = ConditionEngine.normalizarBusca(limpo);
      if (norm.contains('marcia')) proficienciasArmas.add('marciais');
      if (norm.contains('exotic')) proficienciasArmas.add('exoticas');
      if (norm.contains('fogo')) proficienciasArmas.add('fogo');
    }

    // Sentidos a partir da raça e poderes ativos
    final sentidos = <String>[];
    if (raca != null) {
      final rangeSuffix =
          raca.visionRange != null ? ' (${raca.visionRange}m)' : '';
      final visaoLabel = switch (raca.vision) {
        'visao_no_escuro' => 'Visão no escuro$rangeSuffix',
        'baixa_luminosidade' => 'Visão na penumbra$rangeSuffix',
        _ => 'Visão normal',
      };
      sentidos.add(visaoLabel);
    } else {
      sentidos.add('Visão normal');
    }
    const nomesSentidosPoder = {
      'faro': 'Faro',
      'sentidos_agucados': 'Sentidos Aguçados',
      'percepcao_as_cegas': 'Percepção às Cegas',
      'visao_no_escuro': 'Visão no escuro',
      'visao_na_penumbra': 'Visão na penumbra',
    };
    for (final p in poderesAtivos) {
      final nomeSentido = nomesSentidosPoder[p.id];
      if (nomeSentido != null &&
          !sentidos.any((s) => s.toLowerCase().startsWith(nomeSentido.toLowerCase()))) {
        sentidos.add(nomeSentido);
      }
    }

    return FichaCalculada(
      atributos: atributos,
      pvMax: pvMax,
      pmMax: pmMax,
      defesa: defesa,
      deslocamentoMetros: deslocamento,
      deslocamentoEfetivoMetros: deslocamentoEfetivo,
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
      avisosAtivos: condResult.avisosSituacionais,
      bonusCustoPmCondicoes: condResult.custoPmExtra,
      defesaCondicional: condResult.defesaCondicional,
      condicoesEfetivasIds: condResult.condicoesEfetivasIds,
      bonusAtaqueCondicoes: condResult.parcelasAtaque,
      bonusAtaqueCorpoACorpoCondicoes: condResult.parcelasAtaqueCorpoACorpo,
      bonusDanoEfeitos: condResult.parcelasDano,
      proficienciasArmas: proficienciasArmas,
      cargaAtual: cargaAtual,
      sobrecarregadoPorCarga: sobrecarregadoPorCarga,
      itensVestidosCount: itensVestidosCount,
      proficiencias: proficiencias,
      sentidos: sentidos,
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

      final manual = ficha.bonusManualAtributos[sigla] ?? 0;
      if (manual != 0) {
        parcelas.add(ParcelaCalculo(rotulo: 'Manual', valor: manual));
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
    final atributosSomadosPm = <String>{};

    for (final c in ficha.classes) {
      final entry = classesMap[c.classeId];
      if (entry != null) {
        parcelas.add(
          ParcelaCalculo(
            rotulo: '${entry.name} (${c.nivel} níveis)',
            valor: c.nivel * entry.pmPerLevel,
          ),
        );
        // Soma atributo-chave no total de PM (sem acumular o mesmo atributo duas vezes em multiclasse).
        final chaveAtrib = c.classeId == 'paladino'
            ? 'CAR'
            : AprendizadoMagiaService.regraParaClasse(
                classeId: c.classeId,
                caminhoArcanista: c.caminho,
              )?.atributoChave;
        if (chaveAtrib != null && atributosSomadosPm.add(chaveAtrib)) {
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
    required ConditionEvaluationResult condResult,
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
    } else if (ficha.armaduraMaterial == 'mitral' && modDes > 0) {
      parcelas.add(
        ParcelaCalculo(rotulo: 'DES (Mitral)', valor: min(modDes, 2)),
      );
    } else if (ficha.armaduraMelhorias.contains('delicada') && modDes > 0) {
      parcelas.add(
        ParcelaCalculo(rotulo: 'DES (Delicada)', valor: min(modDes, 1)),
      );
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
    if (armadura != null && ficha.armaduraMelhorias.contains('reforcada')) {
      parcelas.add(const ParcelaCalculo(rotulo: 'Armadura Reforçada', valor: 1));
    }
    if (escudo != null && escudo.defenseBonus != 0) {
      parcelas.add(
        ParcelaCalculo(rotulo: escudo.name, valor: escudo.defenseBonus),
      );
    }
    if (escudo != null && ficha.escudoMelhorias.contains('reforcada')) {
      parcelas.add(const ParcelaCalculo(rotulo: 'Escudo Reforçado', valor: 1));
    }
    if (ficha.itens.any((i) => i.equipado && i.melhorias.contains('vigilante'))) {
      parcelas.add(const ParcelaCalculo(rotulo: 'Esotérico Vigilante', valor: 2));
    }

    for (final p
        in hookResult.bonusStats['defesa'] ?? const <ParcelaCalculo>[]) {
      parcelas.add(p);
    }

    // Condições oficiais e efeitos temporários (ConditionEngine)
    parcelas.addAll(condResult.parcelasDefesa);

    if (ficha.bonusManualDefesa != 0) {
      parcelas.add(
        ParcelaCalculo(rotulo: 'Manual', valor: ficha.bonusManualDefesa),
      );
    }

    return ValorCalculado(total: _somar(parcelas), parcelas: parcelas);
  }

  static const Map<String, List<(String rotulo, String periciaId, int bonus)>>
      _bonusPericiasItens = {
    'bandana': [('Bandana', 'intimidacao', 1)],
    'camisa_bufante': [('Camisa Bufante', 'atuacao', 1)],
    'capa_esvoacante': [('Capa Esvoaçante', 'enganacao', 1)],
    'capa_pesada': [('Capa Pesada', 'fortitude', 1)],
    'farrapos_de_ermitao': [
      ('Farrapos de Ermitão', 'adestramento', 2),
      ('Farrapos de Ermitão', 'diplomacia', -2),
    ],
    'gorro_de_ervas': [('Gorro de Ervas', 'vontade', 1)],
    'luva_de_pelica': [('Luva de Pelica', 'ladinagem', 1)],
    'manto_eclesiastico': [('Manto Eclesiástico', 'religiao', 1)],
    'robe_mistico': [('Robe Místico', 'misticismo', 1)],
    'sapatos_de_camurca': [('Sapatos de Camurça', 'acrobacia', 1)],
    'tabardo': [('Tabardo', 'diplomacia', 1)],
    'veste_de_seda': [('Veste de Seda', 'reflexos', 1)],
  };

  Map<String, PericiaCalculada> _calcularPericias({
    required PersonagemFicha ficha,
    required RacaEntry? raca,
    required List<PericiaEntry> periciasCatalogo,
    required Map<String, ValorCalculado> atributos,
    required int penArmadura,
    required int penArmaduraSemProficiencia,
    required ArmaduraEntry? armadura,
    required EscudoEntry? escudo,
    required HookEvaluationResult hookResult,
    required ConditionEvaluationResult condResult,
  }) {
    final metadeNivel = ficha.nivelTotal ~/ 2;
    final bonusTreino = ficha.bonusTreinamento;
    final bonusTamanhoFurtividade = switch (raca?.size) {
      'pequeno' => 2,
      'minúsculo' => 5,
      _ => 0,
    };

    final bonusItensPorPericia = <String, List<ParcelaCalculo>>{};
    void addItemBonus(String periciaId, String rotulo, int valor) {
      bonusItensPorPericia
          .putIfAbsent(periciaId, () => <ParcelaCalculo>[])
          .add(ParcelaCalculo(rotulo: rotulo, valor: valor));
    }

    void aplicarMelhoriasEquipadas(List<String> melhorias) {
      if (melhorias.contains('banhado_a_ouro')) {
        addItemBonus('diplomacia', 'Banhado a Ouro', 2);
      }
      if (melhorias.contains('cravejado_de_gemas')) {
        addItemBonus('enganacao', 'Cravejado de Gemas', 2);
      }
      if (melhorias.contains('macabro')) {
        addItemBonus('intimidacao', 'Macabro', 2);
        addItemBonus('diplomacia', 'Macabro', -2);
      }
    }

    if (armadura != null) {
      aplicarMelhoriasEquipadas(ficha.armaduraMelhorias);
      if (ficha.armaduraMelhorias.contains('selada')) {
        addItemBonus('fortitude', 'Armadura Selada', 1);
        addItemBonus('reflexos', 'Armadura Selada', 1);
        addItemBonus('vontade', 'Armadura Selada', 1);
      }
    }
    if (escudo != null) aplicarMelhoriasEquipadas(ficha.escudoMelhorias);
    for (final a in ficha.armas.where((w) => w.equipado)) {
      aplicarMelhoriasEquipadas(a.melhorias);
    }
    for (final item in ficha.itens) {
      if (!item.equipado) continue;
      aplicarMelhoriasEquipadas(item.melhorias);
      final regras = _bonusPericiasItens[item.id];
      if (regras == null) continue;
      for (final (rotulo, periciaId, valor) in regras) {
        addItemBonus(periciaId, rotulo, valor);
      }
    }

    final treinadas = <String>{
      ...ficha.periciasTreinadasIds,
      ...ficha.periciasOrigemIds,
      ...ficha.classes.expand((c) => c.periciasEscolhidasIds),
      ...hookResult.periciasTreinadasPorHook,
    };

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

      for (final p
          in bonusItensPorPericia[pericia.id] ?? const <ParcelaCalculo>[]) {
        parcelas.add(p);
      }

      if (pericia.armorPenalty && penArmadura > 0) {
        parcelas.add(
          ParcelaCalculo(rotulo: 'Pen. Armadura', valor: -penArmadura),
        );
      } else if (!pericia.armorPenalty &&
          penArmaduraSemProficiencia > 0 &&
          (siglaAtrib == 'FOR' || siglaAtrib == 'DES')) {
        parcelas.add(
          ParcelaCalculo(
            rotulo: 'Pen. Armadura (sem prof.)',
            valor: -penArmaduraSemProficiencia,
          ),
        );
      }

      parcelas.addAll(condResult.parcelasPericiasGlobais);
      parcelas.addAll(
        condResult.parcelasPericiasPorAtributo[siglaAtrib] ??
            const <ParcelaCalculo>[],
      );
      parcelas.addAll(
        condResult.parcelasPericiasEspecificas[pericia.id] ??
            const <ParcelaCalculo>[],
      );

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

  static const Set<String> _armasLeves = {
    'adaga',
    'espada_curta',
    'foice',
    'machadinha',
    'manopla',
    'ataque_desarmado',
    'escudo_leve',
  };

  /// Calcula bônus de ataque e dano de uma arma considerando perícia, atributo, toggles, proficiência e Acuidade.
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
    final modDes = calc.atributo('DES');
    final temAcuidade =
        calc.poderes.any((p) => p.poder.id == 'acuidade_com_arma');
    final usaAcuidade = !distancia &&
        temAcuidade &&
        (arma.isAgil || _armasLeves.contains(arma.id)) &&
        modDes > modFor;

    if (usaAcuidade) {
      parcelasAtk.add(
        ParcelaCalculo(
          rotulo: 'Acuidade com Arma (DES)',
          valor: modDes - modFor,
        ),
      );
    }

    final cat = arma.category.toLowerCase();
    final proficiente = cat == 'simples' ||
        calc.proficienciasArmas.contains(cat) ||
        calc.proficienciasArmas.contains(arma.id);
    if (!proficiente) {
      parcelasAtk.add(
        const ParcelaCalculo(rotulo: 'Sem proficiência', valor: -2),
      );
    }

    final parcelasDano = <ParcelaCalculo>[];
    if (usaAcuidade) {
      if (modDes != 0) {
        parcelasDano.add(ParcelaCalculo(rotulo: 'DES (Acuidade)', valor: modDes));
      }
    } else if ((!distancia || arma.usaForcaDano) && modFor != 0) {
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

    parcelasAtk.addAll(calc.bonusAtaqueCondicoes);
    if (!distancia) {
      parcelasAtk.addAll(calc.bonusAtaqueCorpoACorpoCondicoes);
    }
    parcelasDano.addAll(calc.bonusDanoEfeitos);

    var critParsed = DiceRollService.parsearCritico(arma.critical);
    var margem = critParsed.margem;
    var mult = critParsed.multiplicador;
    if (item != null) {
      if (item.melhorias.contains('certeira')) {
        parcelasAtk.add(const ParcelaCalculo(rotulo: 'Certeira', valor: 1));
      }
      if (item.melhorias.contains('pungente')) {
        parcelasAtk.add(const ParcelaCalculo(rotulo: 'Pungente', valor: 2));
      }
      if (item.melhorias.contains('cruel')) {
        parcelasDano.add(const ParcelaCalculo(rotulo: 'Cruel', valor: 1));
      }
      if (item.melhorias.contains('atroz')) {
        parcelasDano.add(const ParcelaCalculo(rotulo: 'Atroz', valor: 2));
      }
      if (item.materialEspecial == 'gelo_eterno') {
        parcelasDano.add(
          const ParcelaCalculo(rotulo: 'Gelo Eterno (Frio)', valor: 2),
        );
      }
      if (item.melhorias.contains('precisa') ||
          item.materialEspecial == 'mitral') {
        margem = max(1, margem - 1);
      }
      if (item.melhorias.contains('macica')) {
        mult += 1;
      }
    }
    final criticoFormatado = '${margem < 20 ? '$margem/' : ''}x$mult';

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
      critico: criticoFormatado,
      tipoDano: arma.damageType ?? '',
      alcance: arma.range,
      equipado: item?.equipado ?? true,
      melhorias: item?.melhorias ?? const [],
    );
  }

  /// CD de magias em T20 com breakdown: 10 + ½ nível + atributo-chave + esotéricos + poderes + manual.
  ValorCalculado calcularCdMagia(
    PersonagemFicha ficha,
    FichaCalculada calc,
    String atributoChave,
  ) {
    final parcelas = <ParcelaCalculo>[
      const ParcelaCalculo(rotulo: 'Base', valor: 10),
      ParcelaCalculo(rotulo: '½ Nível', valor: ficha.nivelTotal ~/ 2),
      ParcelaCalculo(
        rotulo: atributoChave,
        valor: calc.atributo(atributoChave),
      ),
    ];

    for (final item in ficha.itens) {
      if (!item.equipado) continue;
      if (item.id == 'varinha_arcana') {
        parcelas.add(
          const ParcelaCalculo(rotulo: 'Varinha Arcana', valor: 1),
        );
      } else if (item.id == 'cajado_arcano') {
        parcelas.add(
          const ParcelaCalculo(rotulo: 'Cajado Arcano', valor: 1),
        );
      } else if (item.id == 'tomo_hermetico') {
        // ponytail: +2 CD geral até seleção de escola do Tomo Hermético na Etapa 2.2.
        parcelas.add(
          const ParcelaCalculo(rotulo: 'Tomo Hermético', valor: 2),
        );
      }
      if (item.melhorias.contains('poderoso')) {
        parcelas.add(
          const ParcelaCalculo(rotulo: 'Esotérico Poderoso', valor: 1),
        );
      }
      if (item.materialEspecial == 'mitral') {
        parcelas.add(
          const ParcelaCalculo(rotulo: 'Esotérico de Mitral', valor: 2),
        );
      }
    }

    if (calc.poderes.any((p) => p.poder.id == 'fortalecimento_arcano')) {
      final nivelArcanista = ficha.classes
          .where((c) => c.classeId == 'arcanista')
          .fold<int>(0, (acc, c) => acc + c.nivel);
      final pode4Circulo =
          AprendizadoMagiaService.circuloMaximoClasse('arcanista', nivelArcanista) >= 4;
      parcelas.add(
        ParcelaCalculo(
          rotulo: 'Fortalecimento Arcano',
          valor: pode4Circulo ? 2 : 1,
        ),
      );
    }

    if (ficha.bonusManualCdMagia != 0) {
      parcelas.add(
        ParcelaCalculo(rotulo: 'Manual', valor: ficha.bonusManualCdMagia),
      );
    }

    return ValorCalculado(total: _somar(parcelas), parcelas: parcelas);
  }

  static int _somar(List<ParcelaCalculo> parcelas) =>
      parcelas.fold<int>(0, (acc, p) => acc + p.valor);
}
