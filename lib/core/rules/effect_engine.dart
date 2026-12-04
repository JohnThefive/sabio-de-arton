import 'dart:math';

import '../../data/compendium/models/compendium_models.dart';
import 'models/calculo_models.dart';
import 'models/personagem_ficha.dart';
import 'regras_atributos.dart';

/// Contexto de entrada imutável avaliado pelos Hooks.
class HookEvaluationContext {
  final PersonagemFicha ficha;
  final List<PoderEntry> poderesAtivos;
  final ArmaduraEntry? armaduraEquipada;
  final EscudoEntry? escudoEquipado;

  const HookEvaluationContext({
    required this.ficha,
    required this.poderesAtivos,
    this.armaduraEquipada,
    this.escudoEquipado,
  });

  bool get usaEscudo => escudoEquipado != null;
  bool get usaArmaduraPesada => armaduraEquipada?.isHeavy ?? false;

  bool possuiPoder(String id) => poderesAtivos.any((p) => p.id == id);

  int nivelDaClasse(String classeId) => ficha.classes
      .where((c) => c.classeId == classeId)
      .fold<int>(0, (acc, c) => acc + c.nivel);
}

/// Saída padronizada de todos os Hooks avaliados — consumida pelo CharacterCalculator e pela Arena.
class HookEvaluationResult {
  final Map<String, List<ParcelaCalculo>> bonusAtributos;
  final Map<String, List<ParcelaCalculo>> bonusStats;
  final Map<String, List<ParcelaCalculo>> bonusPericias;
  final Map<String, List<ParcelaCalculo>> bonusRdTipada;
  final Set<String> periciasTreinadasPorHook;
  final List<PendingChoice> escolhasPendentes;
  final List<CombatToggleAction> togglesCombate;
  final List<PoderAvaliado> poderesAvaliados;

  /// Bônus de contagem de Poderes da Tormenta para escalonamento/pré-requisitos
  /// que NÃO contam para perda de Carisma (ex.: slots de perícia da Deformidade Lefou).
  final int bonusContagemTormentaSemPerdaCarisma;

  /// IDs de poderes da Tormenta isentos da perda de Carisma (ex.: poder escolhido via Deformidade).
  final Set<String> poderesTormentaIsentosPerdaCarisma;

  const HookEvaluationResult({
    required this.bonusAtributos,
    required this.bonusStats,
    required this.bonusPericias,
    required this.bonusRdTipada,
    required this.periciasTreinadasPorHook,
    required this.escolhasPendentes,
    required this.togglesCombate,
    required this.poderesAvaliados,
    required this.bonusContagemTormentaSemPerdaCarisma,
    required this.poderesTormentaIsentosPerdaCarisma,
  });
}

class _HookAccumulator {
  final Map<String, List<ParcelaCalculo>> bonusAtributos = {};
  final Map<String, List<ParcelaCalculo>> bonusStats = {};
  final Map<String, List<ParcelaCalculo>> bonusPericias = {};
  final Map<String, List<ParcelaCalculo>> bonusRdTipada = {};
  final Set<String> periciasTreinadasPorHook = {};
  final List<PendingChoice> escolhasPendentes = [];
  final List<CombatToggleAction> togglesCombate = [];
  final List<PoderAvaliado> poderesAvaliados = [];
  int bonusContagemTormentaSemPerdaCarisma = 0;
  final Set<String> poderesTormentaIsentosPerdaCarisma = {};

  void addAtributo(String sigla, ParcelaCalculo parcela) {
    (bonusAtributos[sigla] ??= []).add(parcela);
  }

  void addStat(String target, ParcelaCalculo parcela) {
    (bonusStats[target] ??= []).add(parcela);
  }

  void addPericia(String skillId, ParcelaCalculo parcela) {
    (bonusPericias[skillId] ??= []).add(parcela);
  }

  void addRdTipada(String tipo, ParcelaCalculo parcela) {
    (bonusRdTipada[tipo] ??= []).add(parcela);
  }
}

typedef _CustomHookHandler = void Function(
  HookEvaluationContext ctx,
  PoderEntry poder,
  Map<String, dynamic> params,
  _HookAccumulator acc,
);

/// Motor de Hooks em 3 camadas:
/// 1. `declarative` (dados puros compilados do SQLite)
/// 2. `custom_handler` (handlers Dart isolados e registrados por nome)
/// 3. `manual_only` / `pm_action_manual` (honestidade total sem contas falsas)
class EffectEngine {
  const EffectEngine();

  static final Map<String, _CustomHookHandler> _customHandlers = {
    'deformidade_lefou': _handleDeformidadeLefou,
    'versatil_humano': _handleVersatilHumano,
    'memoria_postuma_osteon': _handleMemoriaPostumaOsteon,
    'aumento_de_atributo': _handleAumentoDeAtributo,
    'poder_tormenta_escalavel': _handlePoderTormentaEscalavel,
    'linha_encouracado': _handleLinhaEncouracado,
    'ataque_especial': _handleAtaqueEspecial,
    'durao_guerreiro': _handleDuraoGuerreiro,
    'furia_barbaro': _handleFuriaBarbaro,
    'golpe_pessoal': _handleSubsistemaCustom,
    'forma_selvagem': _handleSubsistemaCustom,
    'engenhoqueiro': _handleSubsistemaCustom,
  };

  HookEvaluationResult avaliar(HookEvaluationContext ctx) {
    final acc = _HookAccumulator();

    // Pré-passagem: registra isenções e contagens extras da Tormenta (ex.: Deformidade Lefou)
    // antes de avaliar poderes escaláveis como Carapaça e Antenas.
    if (ctx.possuiPoder('deformidade')) {
      final rawPericias = ctx.ficha.escolhasHooks['deformidade_pericias'];
      final pericias = rawPericias is List
          ? rawPericias.map((e) => e.toString()).toList()
          : const <String>[];
      final poderTormentaSwap =
          ctx.ficha.escolhasHooks['deformidade_poder_tormenta'] as String?;

      if (pericias.isEmpty && (poderTormentaSwap == null || poderTormentaSwap.isEmpty)) {
        // Lefou recém-criado ainda com 2 slots abertos já conta +2 para pré-requisitos/escalonamento.
        acc.bonusContagemTormentaSemPerdaCarisma += 2;
      } else {
        acc.bonusContagemTormentaSemPerdaCarisma += pericias.length;
        if (poderTormentaSwap != null && poderTormentaSwap.isNotEmpty) {
          acc.poderesTormentaIsentosPerdaCarisma.add(poderTormentaSwap);
        }
      }
    }

    for (final poder in ctx.poderesAtivos) {
      int? pmManualCost;
      CombatToggleAction? toggleDoPoder;

      for (final hook in poder.hooks) {
        switch (hook.hook) {
          case 'stat_bonus':
            _applyStatBonus(ctx, poder, hook.data, acc);
          case 'skill_bonus':
            _applySkillBonus(poder, hook.data, acc);
          case 'attr_bonus':
            _applyAttrBonus(poder, hook.data, acc);
          case 'grant_skill_training':
            final skills = (hook.data['skills'] as List?) ?? const [];
            for (final s in skills) {
              acc.periciasTreinadasPorHook.add(s.toString());
            }
          case 'combat_toggle':
            toggleDoPoder = _applyCombatToggle(ctx, poder, hook.data, acc);
          case 'custom_handler':
            final handlerName = hook.handler;
            final params = (hook.data['params'] is Map)
                ? Map<String, dynamic>.from(hook.data['params'] as Map)
                : const <String, dynamic>{};
            final handler = _customHandlers[handlerName];
            if (handler != null) {
              final beforeToggles = acc.togglesCombate.length;
              handler(ctx, poder, params, acc);
              if (acc.togglesCombate.length > beforeToggles) {
                toggleDoPoder = acc.togglesCombate.last;
              }
            }
          case 'pm_action_manual':
            pmManualCost = hook.pmCost;
          case 'manual_only':
          default:
            break;
        }
      }

      _aplicarPassivosNativosNivel1(ctx, poder, acc);

      acc.poderesAvaliados.add(
        PoderAvaliado(
          poder: poder,
          tier: poder.hookTier,
          pmManualCost: pmManualCost,
          toggleCombate: toggleDoPoder,
        ),
      );
    }

    return HookEvaluationResult(
      bonusAtributos: acc.bonusAtributos,
      bonusStats: acc.bonusStats,
      bonusPericias: acc.bonusPericias,
      bonusRdTipada: acc.bonusRdTipada,
      periciasTreinadasPorHook: acc.periciasTreinadasPorHook,
      escolhasPendentes: acc.escolhasPendentes,
      togglesCombate: acc.togglesCombate,
      poderesAvaliados: acc.poderesAvaliados,
      bonusContagemTormentaSemPerdaCarisma:
          acc.bonusContagemTormentaSemPerdaCarisma,
      poderesTormentaIsentosPerdaCarisma: acc.poderesTormentaIsentosPerdaCarisma,
    );
  }

  /// Aplica bônus passivos de nível 1 (raças e classes) que estão como `manual_only` no compêndio.
  static void _aplicarPassivosNativosNivel1(
    HookEvaluationContext ctx,
    PoderEntry poder,
    _HookAccumulator acc,
  ) {
    switch (poder.id) {
      case 'duro_como_pedra':
        acc.addStat(
          'pv',
          ParcelaCalculo(rotulo: poder.name, valor: 2, fonte: poder.id),
        );
        acc.addStat(
          'pv_por_nivel',
          ParcelaCalculo(rotulo: poder.name, valor: 1, fonte: poder.id),
        );
      case 'ossos_frageis':
        acc.addStat(
          'pv_por_nivel',
          ParcelaCalculo(rotulo: poder.name, valor: -1, fonte: poder.id),
        );
      case 'sangue_magico':
        acc.addStat(
          'pm_por_nivel',
          ParcelaCalculo(rotulo: poder.name, valor: 1, fonte: poder.id),
        );
      case 'sentidos_elficos':
        for (final s in const ['misticismo', 'percepcao']) {
          acc.addPericia(
            s,
            ParcelaCalculo(rotulo: poder.name, valor: 2, fonte: poder.id),
          );
        }
      case 'luz_sagrada':
        for (final s in const ['diplomacia', 'intuicao']) {
          acc.addPericia(
            s,
            ParcelaCalculo(rotulo: poder.name, valor: 2, fonte: poder.id),
          );
        }
      case 'sombras_profanas':
        for (final s in const ['enganacao', 'furtividade']) {
          acc.addPericia(
            s,
            ParcelaCalculo(rotulo: poder.name, valor: 2, fonte: poder.id),
          );
        }
      case 'couro_rigido':
      case 'reptiliano':
        acc.addStat(
          'defesa',
          ParcelaCalculo(rotulo: poder.name, valor: 1, fonte: poder.id),
        );
      case 'chassi':
        acc.addStat(
          'defesa',
          ParcelaCalculo(rotulo: poder.name, valor: 2, fonte: poder.id),
        );
      case 'rato_das_ruas':
        acc.addPericia(
          'fortitude',
          ParcelaCalculo(rotulo: poder.name, valor: 2, fonte: poder.id),
        );
      case 'pequeno_e_rechonchudo':
        acc.addPericia(
          'enganacao',
          ParcelaCalculo(rotulo: poder.name, valor: 2, fonte: poder.id),
        );
      case 'hibrido':
        final p = ctx.ficha.escolhasHooks['hibrido_pericia'];
        if (p is String && p.isNotEmpty) {
          acc.periciasTreinadasPorHook.add(p);
        }
      case 'rastreador':
        acc.addPericia(
          'sobrevivencia',
          ParcelaCalculo(rotulo: poder.name, valor: 2, fonte: poder.id),
        );
      case 'caminho_do_arcanista':
        if (ctx.ficha.linhagemFeiticeiro == 'feerica') {
          acc.periciasTreinadasPorHook.add('enganacao');
        }
        final elemDrac = ctx.ficha.elementoDraconico;
        if (ctx.ficha.linhagemFeiticeiro == 'draconica' &&
            elemDrac != null &&
            elemDrac.isNotEmpty) {
          acc.addRdTipada(
            elemDrac,
            ParcelaCalculo(
              rotulo: 'Linhagem Dracônica',
              valor: 5,
              fonte: poder.id,
            ),
          );
        }
      case 'resistencia_elemental':
        final elemQareen = ctx.ficha.escolhasHooks['qareen_elemento'];
        if (elemQareen is String && elemQareen.isNotEmpty) {
          acc.addRdTipada(
            elemQareen,
            ParcelaCalculo(rotulo: poder.name, valor: 10, fonte: poder.id),
          );
        }
      case 'armadura_ossea':
        for (final tipo in const ['corte', 'frio', 'perfuracao']) {
          acc.addRdTipada(
            tipo,
            ParcelaCalculo(rotulo: poder.name, valor: 5, fonte: poder.id),
          );
        }
      case 'conhecimento_enciclopedico':
        for (final chave in const [
          'conhecimento_enciclopedico_1',
          'conhecimento_enciclopedico_2',
        ]) {
          final pericia = ctx.ficha.escolhasHooks[chave];
          if (pericia is String && pericia.isNotEmpty) {
            acc.periciasTreinadasPorHook.add(pericia);
          }
        }
    }
  }

  static bool _condicaoAtendida(HookEvaluationContext ctx, String? condicao) {
    if (condicao == null || condicao.isEmpty) return true;
    switch (condicao) {
      case 'escudo_equipado':
        return ctx.usaEscudo;
      case 'armadura_pesada':
        return ctx.usaArmaduraPesada;
      default:
        return true;
    }
  }

  static void _applyStatBonus(
    HookEvaluationContext ctx,
    PoderEntry poder,
    Map<String, dynamic> data,
    _HookAccumulator acc,
  ) {
    final target = data['target'] as String?;
    final value = (data['value'] as num?)?.toInt();
    final condicao = data['condition'] as String?;
    if (target == null || value == null || value == 0) return;
    if (!_condicaoAtendida(ctx, condicao)) return;

    acc.addStat(
      target,
      ParcelaCalculo(rotulo: poder.name, valor: value, fonte: poder.id),
    );
  }

  static void _applySkillBonus(
    PoderEntry poder,
    Map<String, dynamic> data,
    _HookAccumulator acc,
  ) {
    final skills = (data['skills'] as List?) ?? const [];
    final value = (data['value'] as num?)?.toInt();
    if (value == null || value == 0) return;
    for (final s in skills) {
      acc.addPericia(
        s.toString(),
        ParcelaCalculo(rotulo: poder.name, valor: value, fonte: poder.id),
      );
    }
  }

  static void _applyAttrBonus(
    PoderEntry poder,
    Map<String, dynamic> data,
    _HookAccumulator acc,
  ) {
    final sigla = AtributosT20.normalizar(data['attr'] as String?);
    final value = (data['value'] as num?)?.toInt();
    if (sigla == null || value == null || value == 0) return;
    acc.addAtributo(
      sigla,
      ParcelaCalculo(rotulo: poder.name, valor: value, fonte: poder.id),
    );
  }

  static CombatToggleAction _applyCombatToggle(
    HookEvaluationContext ctx,
    PoderEntry poder,
    Map<String, dynamic> data,
    _HookAccumulator acc,
  ) {
    final ativo = ctx.ficha.poderesAtivosToggles[poder.id] == true;
    final defBonus = (data['defenseBonus'] as num?)?.toInt() ?? 0;
    final rdBonus = (data['rdBonus'] as num?)?.toInt() ?? 0;

    final toggle = CombatToggleAction(
      poderId: poder.id,
      nome: poder.name,
      pmCost: (data['pmCost'] as num?)?.toInt() ?? 0,
      actionType: (data['action'] as String?) ?? 'livre',
      attackBonus: (data['attackBonus'] as num?)?.toInt() ?? 0,
      damageBonus: (data['damageBonus'] as num?)?.toInt() ?? 0,
      defenseBonus: defBonus,
      rdBonus: rdBonus,
      ativo: ativo,
      condicao: data['condition'] as String?,
    );
    acc.togglesCombate.add(toggle);

    if (ativo && defBonus != 0) {
      acc.addStat(
        'defesa',
        ParcelaCalculo(rotulo: '${poder.name} (Ativo)', valor: defBonus, fonte: poder.id),
      );
    }
    if (ativo && rdBonus != 0) {
      acc.addStat(
        'rd',
        ParcelaCalculo(rotulo: '${poder.name} (Ativo)', valor: rdBonus, fonte: poder.id),
      );
    }
    return toggle;
  }

  // --- CUSTOM HANDLERS (Camada 2) ---

  /// Deformidade (Lefou): +2 em 2 perícias OU +2 em 1 perícia e 1 poder da Tormenta.
  /// Ambos contam como poder da Tormenta para escalonamento/pré-requisitos,
  /// mas NENHUM conta para perda de Carisma.
  static void _handleDeformidadeLefou(
    HookEvaluationContext ctx,
    PoderEntry poder,
    Map<String, dynamic> params,
    _HookAccumulator acc,
  ) {
    final rawPericias = ctx.ficha.escolhasHooks['deformidade_pericias'];
    final pericias = rawPericias is List
        ? rawPericias.map((e) => e.toString()).toList()
        : const <String>[];
    final poderSwap =
        ctx.ficha.escolhasHooks['deformidade_poder_tormenta'] as String?;

    final bonus = (params['skill_bonus'] as num?)?.toInt() ?? 2;
    for (final pId in pericias.take(2)) {
      acc.addPericia(
        pId,
        ParcelaCalculo(rotulo: 'Deformidade', valor: bonus, fonte: poder.id),
      );
    }

    final slot1Resolvido = pericias.isNotEmpty;
    final slot2Resolvido =
        pericias.length >= 2 || (poderSwap != null && poderSwap.isNotEmpty);

    acc.escolhasPendentes.add(
      PendingChoice(
        id: 'deformidade_slot_1',
        sourcePoderId: poder.id,
        titulo: 'Deformidade (1º bônus): +2 em uma perícia',
        tipo: 'skill',
        resolvida: slot1Resolvido,
      ),
    );
    acc.escolhasPendentes.add(
      PendingChoice(
        id: 'deformidade_slot_2',
        sourcePoderId: poder.id,
        titulo: 'Deformidade (2º bônus): +2 em outra perícia ou 1 Poder da Tormenta',
        tipo: 'skill_or_tormenta_power',
        resolvida: slot2Resolvido,
      ),
    );
  }

  /// Versátil (Humano): treinamento em 2 perícias OU 1 perícia e 1 poder geral.
  static void _handleVersatilHumano(
    HookEvaluationContext ctx,
    PoderEntry poder,
    Map<String, dynamic> params,
    _HookAccumulator acc,
  ) {
    final pericia1 = ctx.ficha.escolhasHooks['versatil_pericia_1'] as String?;
    final pericia2 = ctx.ficha.escolhasHooks['versatil_pericia_2'] as String?;
    final poderGeral = ctx.ficha.escolhasHooks['versatil_poder'] as String?;

    if (pericia1 != null && pericia1.isNotEmpty) {
      acc.periciasTreinadasPorHook.add(pericia1);
    }
    if (pericia2 != null && pericia2.isNotEmpty) {
      acc.periciasTreinadasPorHook.add(pericia2);
    }

    acc.escolhasPendentes.add(
      PendingChoice(
        id: 'versatil_slot_1',
        sourcePoderId: poder.id,
        titulo: 'Versátil (1ª escolha): treinamento em 1 perícia',
        tipo: 'skill',
        resolvida: pericia1 != null && pericia1.isNotEmpty,
      ),
    );
    acc.escolhasPendentes.add(
      PendingChoice(
        id: 'versatil_slot_2',
        sourcePoderId: poder.id,
        titulo: 'Versátil (2ª escolha): treinamento em 1 perícia ou 1 Poder Geral',
        tipo: 'skill_or_general_power',
        resolvida: (pericia2 != null && pericia2.isNotEmpty) ||
            (poderGeral != null && poderGeral.isNotEmpty),
      ),
    );
  }

  /// Memória Póstuma (Osteon): 1 perícia, 1 poder geral ou 1 habilidade racial antiga.
  static void _handleMemoriaPostumaOsteon(
    HookEvaluationContext ctx,
    PoderEntry poder,
    Map<String, dynamic> params,
    _HookAccumulator acc,
  ) {
    final pericia = ctx.ficha.escolhasHooks['memoria_postuma_pericia'] as String?;
    final poderGeral = ctx.ficha.escolhasHooks['memoria_postuma_poder'] as String?;
    final habRacial =
        ctx.ficha.escolhasHooks['memoria_postuma_habilidade'] as String?;
    final legado = ctx.ficha.escolhasHooks['memoria_postuma'] as String?;

    if (pericia != null && pericia.isNotEmpty) {
      acc.periciasTreinadasPorHook.add(pericia);
    }

    final resolvida = (pericia != null && pericia.isNotEmpty) ||
        (poderGeral != null && poderGeral.isNotEmpty) ||
        (habRacial != null && habRacial.isNotEmpty) ||
        (legado != null && legado.isNotEmpty);

    acc.escolhasPendentes.add(
      PendingChoice(
        id: 'memoria_postuma_slot',
        sourcePoderId: poder.id,
        titulo: 'Memória Póstuma: 1 perícia, 1 poder geral ou habilidade racial',
        tipo: 'skill_or_general_power',
        resolvida: resolvida,
      ),
    );
  }

  /// Aumento de Atributo: +1 em um atributo escolhido por instância.
  static void _handleAumentoDeAtributo(
    HookEvaluationContext ctx,
    PoderEntry poder,
    Map<String, dynamic> params,
    _HookAccumulator acc,
  ) {
    final valor = (params['value'] as num?)?.toInt() ?? 1;
    final raw = ctx.ficha.escolhasHooks[poder.id];
    final escolhas = raw is List
        ? raw.map((e) => e.toString()).toList()
        : (raw is String && raw.isNotEmpty ? [raw] : const <String>[]);

    if (escolhas.isEmpty) {
      acc.escolhasPendentes.add(
        PendingChoice(
          id: 'attr_${poder.id}',
          sourcePoderId: poder.id,
          titulo: '${poder.name}: escolha +$valor em um atributo',
          tipo: 'attribute',
          resolvida: false,
        ),
      );
      return;
    }

    for (final rawAttr in escolhas) {
      final sigla = AtributosT20.normalizar(rawAttr);
      if (sigla != null) {
        acc.addAtributo(
          sigla,
          ParcelaCalculo(rotulo: poder.name, valor: valor, fonte: poder.id),
        );
      }
    }
  }

  /// Poderes da Tormenta escaláveis (Carapaça, Antenas, Articulações Flexíveis, etc.):
  /// base + 1 para cada 2 outros poderes da Tormenta (incluindo Deformidade Lefou!).
  static void _handlePoderTormentaEscalavel(
    HookEvaluationContext ctx,
    PoderEntry poder,
    Map<String, dynamic> params,
    _HookAccumulator acc,
  ) {
    final poderesTormentaReais =
        ctx.poderesAtivos.where((p) => p.type == 'poder_tormenta').length;
    final totalTormenta =
        poderesTormentaReais + acc.bonusContagemTormentaSemPerdaCarisma;
    final outros = max(0, totalTormenta - 1);
    final base = (params['base'] as num?)?.toInt() ?? 1;
    final step = (params['step_every_two_others'] as num?)?.toInt() ?? 1;
    final bonus = base + (outros ~/ 2) * step;

    final target = params['target'] as String?;
    if (target != null) {
      acc.addStat(
        target,
        ParcelaCalculo(rotulo: poder.name, valor: bonus, fonte: poder.id),
      );
    }

    final skills = (params['skills'] as List?) ?? const [];
    for (final s in skills) {
      acc.addPericia(
        s.toString(),
        ParcelaCalculo(rotulo: poder.name, valor: bonus, fonte: poder.id),
      );
    }
  }

  /// Linha Encouraçado (+2 Defesa em armadura pesada; +2 com Inexpugnável; +2 com Fanático).
  static void _handleLinhaEncouracado(
    HookEvaluationContext ctx,
    PoderEntry poder,
    Map<String, dynamic> params,
    _HookAccumulator acc,
  ) {
    if (!ctx.usaArmaduraPesada) return;
    final role = params['role'] as String?;
    if (role == 'base') {
      acc.addStat(
        'defesa',
        ParcelaCalculo(rotulo: 'Encouraçado', valor: 2, fonte: poder.id),
      );
    } else if (role == 'inexpugnavel' && ctx.possuiPoder('encouracado')) {
      acc.addStat(
        'defesa',
        ParcelaCalculo(rotulo: 'Inexpugnável', valor: 2, fonte: poder.id),
      );
      acc.addPericia(
        'fortitude',
        ParcelaCalculo(rotulo: 'Inexpugnável', valor: 2, fonte: poder.id),
      );
      acc.addPericia(
        'reflexos',
        ParcelaCalculo(rotulo: 'Inexpugnável', valor: 2, fonte: poder.id),
      );
      acc.addPericia(
        'vontade',
        ParcelaCalculo(rotulo: 'Inexpugnável', valor: 2, fonte: poder.id),
      );
    } else if (role == 'fanatico' && ctx.possuiPoder('encouracado')) {
      acc.addStat(
        'defesa',
        ParcelaCalculo(rotulo: 'Fanático', valor: 2, fonte: poder.id),
      );
    }
  }

  /// Ataque Especial (Guerreiro): 1 PM por +4 (até 5 PM / +20 no nível 17).
  static void _handleAtaqueEspecial(
    HookEvaluationContext ctx,
    PoderEntry poder,
    Map<String, dynamic> params,
    _HookAccumulator acc,
  ) {
    final nivelGuerreiro = max(1, ctx.nivelDaClasse('guerreiro'));
    final degraus = 1 + ((nivelGuerreiro - 1) ~/ 4);
    final ativo = ctx.ficha.poderesAtivosToggles[poder.id] == true;
    acc.togglesCombate.add(
      CombatToggleAction(
        poderId: poder.id,
        nome: '${poder.name} (até +${degraus * 4})',
        pmCost: 1,
        actionType: 'livre',
        attackBonus: 4,
        damageBonus: 0,
        ativo: ativo,
      ),
    );
  }

  /// Durão (Guerreiro): reação, 3 PM, reduz dano à metade.
  static void _handleDuraoGuerreiro(
    HookEvaluationContext ctx,
    PoderEntry poder,
    Map<String, dynamic> params,
    _HookAccumulator acc,
  ) {
    acc.togglesCombate.add(
      CombatToggleAction(
        poderId: poder.id,
        nome: '${poder.name} (½ dano)',
        pmCost: (params['pm_cost'] as num?)?.toInt() ?? 3,
        actionType: 'reacao',
        ativo: ctx.ficha.poderesAtivosToggles[poder.id] == true,
      ),
    );
  }

  /// Fúria (Bárbaro): 2 PM, +2 ataque/dano (+1 nos níveis 6, 11, 16).
  static void _handleFuriaBarbaro(
    HookEvaluationContext ctx,
    PoderEntry poder,
    Map<String, dynamic> params,
    _HookAccumulator acc,
  ) {
    final nivelBarbaro = max(1, ctx.nivelDaClasse('barbaro'));
    var bonus = 2;
    if (nivelBarbaro >= 6) bonus += 1;
    if (nivelBarbaro >= 11) bonus += 1;
    if (nivelBarbaro >= 16) bonus += 1;

    acc.togglesCombate.add(
      CombatToggleAction(
        poderId: poder.id,
        nome: '${poder.name} (+$bonus atk/dano)',
        pmCost: (params['pm_cost'] as num?)?.toInt() ?? 2,
        actionType: 'livre',
        attackBonus: bonus,
        damageBonus: bonus,
        ativo: ctx.ficha.poderesAtivosToggles[poder.id] == true,
      ),
    );
  }

  /// Marcador de subsistemas dedicados (Golpe Pessoal, Forma Selvagem, Engenhoqueiro).
  static void _handleSubsistemaCustom(
    HookEvaluationContext ctx,
    PoderEntry poder,
    Map<String, dynamic> params,
    _HookAccumulator acc,
  ) {
    // Subsistemas próprios têm tela/estado dedicado; aqui apenas sinalizamos que o poder é reconhecido.
  }
}
