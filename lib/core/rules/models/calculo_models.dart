import '../../../data/compendium/models/compendium_models.dart';

/// Parcela nomeada de qualquer cálculo da ficha/combate para exibição transparente na UI.
class ParcelaCalculo {
  final String rotulo;
  final int valor;
  final String? fonte;

  const ParcelaCalculo({
    required this.rotulo,
    required this.valor,
    this.fonte,
  });

  String get valorFormatado => valor >= 0 ? '+$valor' : '$valor';

  @override
  String toString() => '$rotulo $valorFormatado';
}

/// Resultado de um valor derivado (Defesa, PV, PM, Deslocamento, Carga, RD) com breakdown.
class ValorCalculado {
  final int total;
  final List<ParcelaCalculo> parcelas;

  const ValorCalculado({required this.total, required this.parcelas});

  String get totalFormatado => total >= 0 ? '+$total' : '$total';

  String get resumo => parcelas.map((p) => p.toString()).join(' • ');
}

/// Escolha pendente gerada por um Hook (ex.: Deformidade Lefou, Versátil Humano, Aumento de Atributo).
class PendingChoice {
  final String id;
  final String sourcePoderId;
  final String titulo;
  final String tipo; // 'skill' | 'skill_or_tormenta_power' | 'skill_or_general_power' | 'attribute'
  final bool resolvida;

  const PendingChoice({
    required this.id,
    required this.sourcePoderId,
    required this.titulo,
    required this.tipo,
    required this.resolvida,
  });
}

/// Ação ou toggle de combate exposto por um Hook (ex.: Ataque Poderoso, Combate Defensivo, Ataque Especial, Fúria).
class CombatToggleAction {
  final String poderId;
  final String nome;
  final int pmCost;
  final String actionType;
  final int attackBonus;
  final int damageBonus;
  final int defenseBonus;
  final int rdBonus;
  final bool ativo;
  final String? condicao;

  const CombatToggleAction({
    required this.poderId,
    required this.nome,
    this.pmCost = 0,
    this.actionType = 'livre',
    this.attackBonus = 0,
    this.damageBonus = 0,
    this.defenseBonus = 0,
    this.rdBonus = 0,
    this.ativo = false,
    this.condicao,
  });
}

/// Poder presente na ficha com sua classificação explícita nas 3 camadas.
class PoderAvaliado {
  final PoderEntry poder;
  final HookTier tier;
  final int? pmManualCost;
  final CombatToggleAction? toggleCombate;

  const PoderAvaliado({
    required this.poder,
    required this.tier,
    this.pmManualCost,
    this.toggleCombate,
  });

  bool get ehManual => tier == HookTier.manualOnly;
}

/// Perícia calculada com breakdown completo.
class PericiaCalculada {
  final PericiaEntry pericia;
  final int total;
  final bool treinada;
  final bool bloqueadaSemTreino;
  final List<ParcelaCalculo> parcelas;

  const PericiaCalculada({
    required this.pericia,
    required this.total,
    required this.treinada,
    required this.bloqueadaSemTreino,
    required this.parcelas,
  });

  String get totalFormatado => total >= 0 ? '+$total' : '$total';
}

/// Snapshot determinístico completo da ficha calculada — consumido por UI, Arena e IA.
class FichaCalculada {
  final Map<String, ValorCalculado> atributos;
  final ValorCalculado pvMax;
  final ValorCalculado pmMax;
  final ValorCalculado defesa;
  final ValorCalculado deslocamentoMetros;
  final ValorCalculado cargaMaxima;
  final ValorCalculado rdPadrao;
  final Map<String, ValorCalculado> rdTipada;
  final int penalidadeArmaduraTotal;
  final bool destrezaLimitadaPorArmaduraPesada;

  final int totalPoderesTormentaEscalonamento;
  final int perdaCarismaTormenta;

  final Map<String, PericiaCalculada> pericias;
  final List<PoderAvaliado> poderes;
  final List<PendingChoice> escolhasPendentes;
  final List<CombatToggleAction> togglesCombate;

  const FichaCalculada({
    required this.atributos,
    required this.pvMax,
    required this.pmMax,
    required this.defesa,
    required this.deslocamentoMetros,
    required this.cargaMaxima,
    required this.rdPadrao,
    this.rdTipada = const {},
    required this.penalidadeArmaduraTotal,
    required this.destrezaLimitadaPorArmaduraPesada,
    required this.totalPoderesTormentaEscalonamento,
    required this.perdaCarismaTormenta,
    required this.pericias,
    required this.poderes,
    required this.escolhasPendentes,
    required this.togglesCombate,
  });

  int atributo(String sigla) => atributos[sigla]?.total ?? 0;

  PericiaCalculada? pericia(String id) => pericias[id];
}

/// Ataque e dano calculados para uma arma equipada ou natural.
class AtaqueCalculado {
  final String armaId;
  final String nome;
  final String danoBase;
  final ValorCalculado bonusAtaque;
  final ValorCalculado bonusDano;
  final String critico;
  final String tipoDano;
  final String? alcance;
  final bool equipado;
  final List<String> melhorias;

  const AtaqueCalculado({
    required this.armaId,
    required this.nome,
    required this.danoBase,
    required this.bonusAtaque,
    required this.bonusDano,
    required this.critico,
    required this.tipoDano,
    this.alcance,
    this.equipado = true,
    this.melhorias = const [],
  });

  String get danoFormatado {
    final b = bonusDano.total;
    if (b == 0) return danoBase;
    return b > 0 ? '$danoBase + $b' : '$danoBase - ${b.abs()}';
  }
}

