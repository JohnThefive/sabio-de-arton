import 'dart:math';

/// Modelo nativo e imutável de um personagem salvo no Sábio de Arton.
///
/// Armazena apenas escolhas (IDs canônicos do `tormenta20.sqlite3`) e estado
/// mutável de mesa — nunca duplica textos ou fórmulas do livro.
class ItemInventarioFicha {
  final String id;
  final int quantidade;
  final bool equipado;
  final List<String> melhorias;
  final String? materialEspecial;

  const ItemInventarioFicha({
    required this.id,
    this.quantidade = 1,
    this.equipado = true,
    this.melhorias = const [],
    this.materialEspecial,
  });

  ItemInventarioFicha copyWith({
    String? id,
    int? quantidade,
    bool? equipado,
    List<String>? melhorias,
    String? materialEspecial,
    bool limparMaterialEspecial = false,
  }) {
    return ItemInventarioFicha(
      id: id ?? this.id,
      quantidade: quantidade ?? this.quantidade,
      equipado: equipado ?? this.equipado,
      melhorias: melhorias ?? this.melhorias,
      materialEspecial: limparMaterialEspecial
          ? null
          : (materialEspecial ?? this.materialEspecial),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'quantidade': quantidade,
        'equipado': equipado,
        if (melhorias.isNotEmpty) 'melhorias': melhorias,
        if (materialEspecial != null) 'materialEspecial': materialEspecial,
      };

  factory ItemInventarioFicha.fromDynamic(dynamic raw) {
    if (raw is String) return ItemInventarioFicha(id: raw);
    if (raw is Map) {
      return ItemInventarioFicha(
        id: raw['id'] as String,
        quantidade: (raw['quantidade'] as num?)?.toInt() ?? 1,
        equipado: raw['equipado'] as bool? ?? true,
        melhorias: (raw['melhorias'] as List?)?.cast<String>() ?? const [],
        materialEspecial: raw['materialEspecial'] as String?,
      );
    }
    throw ArgumentError('Item de inventário inválido: $raw');
  }
}

enum TipoEfeitoTemporario {
  buff('Buff'),
  debuff('Debuff'),
  nota('Nota');

  final String rotulo;
  const TipoEfeitoTemporario(this.rotulo);

  static TipoEfeitoTemporario fromString(String? raw) {
    return switch (raw) {
      'debuff' => TipoEfeitoTemporario.debuff,
      'nota' => TipoEfeitoTemporario.nota,
      _ => TipoEfeitoTemporario.buff,
    };
  }
}

/// Buff, debuff ou lembrete temporário adicionado manualmente na mesa.
class EfeitoTemporarioFicha {
  final String id;
  final String nome;
  final String descricao;
  final TipoEfeitoTemporario tipo;
  final bool ativo;
  final int modDefesa;
  final int modAtaque;
  final int modDano;
  final int modPericias;
  final int modRd;
  final int modDeslocamento;

  const EfeitoTemporarioFicha({
    required this.id,
    required this.nome,
    this.descricao = '',
    this.tipo = TipoEfeitoTemporario.buff,
    this.ativo = true,
    this.modDefesa = 0,
    this.modAtaque = 0,
    this.modDano = 0,
    this.modPericias = 0,
    this.modRd = 0,
    this.modDeslocamento = 0,
  });

  bool get possuiModificadorNumerico =>
      modDefesa != 0 ||
      modAtaque != 0 ||
      modDano != 0 ||
      modPericias != 0 ||
      modRd != 0 ||
      modDeslocamento != 0;

  String get resumoModificadores {
    String fmt(int v) => v > 0 ? '+$v' : '$v';
    final partes = <String>[
      if (modDefesa != 0) 'Defesa ${fmt(modDefesa)}',
      if (modAtaque != 0) 'Ataque ${fmt(modAtaque)}',
      if (modDano != 0) 'Dano ${fmt(modDano)}',
      if (modPericias != 0) 'Perícias ${fmt(modPericias)}',
      if (modRd != 0) 'RD ${fmt(modRd)}',
      if (modDeslocamento != 0) 'Desl. ${fmt(modDeslocamento)}m',
    ];
    return partes.join(' • ');
  }

  EfeitoTemporarioFicha copyWith({
    String? id,
    String? nome,
    String? descricao,
    TipoEfeitoTemporario? tipo,
    bool? ativo,
    int? modDefesa,
    int? modAtaque,
    int? modDano,
    int? modPericias,
    int? modRd,
    int? modDeslocamento,
  }) {
    return EfeitoTemporarioFicha(
      id: id ?? this.id,
      nome: nome ?? this.nome,
      descricao: descricao ?? this.descricao,
      tipo: tipo ?? this.tipo,
      ativo: ativo ?? this.ativo,
      modDefesa: modDefesa ?? this.modDefesa,
      modAtaque: modAtaque ?? this.modAtaque,
      modDano: modDano ?? this.modDano,
      modPericias: modPericias ?? this.modPericias,
      modRd: modRd ?? this.modRd,
      modDeslocamento: modDeslocamento ?? this.modDeslocamento,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': nome,
        if (descricao.isNotEmpty) 'descricao': descricao,
        'tipo': tipo.name,
        'ativo': ativo,
        if (modDefesa != 0) 'modDefesa': modDefesa,
        if (modAtaque != 0) 'modAtaque': modAtaque,
        if (modDano != 0) 'modDano': modDano,
        if (modPericias != 0) 'modPericias': modPericias,
        if (modRd != 0) 'modRd': modRd,
        if (modDeslocamento != 0) 'modDeslocamento': modDeslocamento,
      };

  factory EfeitoTemporarioFicha.fromJson(Map<String, dynamic> json) {
    return EfeitoTemporarioFicha(
      id: json['id'] as String,
      nome: (json['nome'] as String?) ?? 'Efeito',
      descricao: (json['descricao'] as String?) ?? '',
      tipo: TipoEfeitoTemporario.fromString(json['tipo'] as String?),
      ativo: json['ativo'] as bool? ?? true,
      modDefesa: (json['modDefesa'] as num?)?.toInt() ?? 0,
      modAtaque: (json['modAtaque'] as num?)?.toInt() ?? 0,
      modDano: (json['modDano'] as num?)?.toInt() ?? 0,
      modPericias: (json['modPericias'] as num?)?.toInt() ?? 0,
      modRd: (json['modRd'] as num?)?.toInt() ?? 0,
      modDeslocamento: (json['modDeslocamento'] as num?)?.toInt() ?? 0,
    );
  }
}

class NivelClasseFicha {
  final String classeId;
  final int nivel;
  final String? caminho;
  final List<String> periciasEscolhidasIds;
  final List<String> poderesEscolhidosIds;

  const NivelClasseFicha({
    required this.classeId,
    this.nivel = 1,
    this.caminho,
    this.periciasEscolhidasIds = const [],
    this.poderesEscolhidosIds = const [],
  });

  NivelClasseFicha copyWith({
    String? classeId,
    int? nivel,
    String? caminho,
    List<String>? periciasEscolhidasIds,
    List<String>? poderesEscolhidosIds,
  }) {
    return NivelClasseFicha(
      classeId: classeId ?? this.classeId,
      nivel: nivel ?? this.nivel,
      caminho: caminho ?? this.caminho,
      periciasEscolhidasIds:
          periciasEscolhidasIds ?? this.periciasEscolhidasIds,
      poderesEscolhidosIds: poderesEscolhidosIds ?? this.poderesEscolhidosIds,
    );
  }

  Map<String, dynamic> toJson() => {
        'classeId': classeId,
        'nivel': nivel,
        if (caminho != null) 'caminho': caminho,
        'periciasEscolhidasIds': periciasEscolhidasIds,
        'poderesEscolhidosIds': poderesEscolhidosIds,
      };

  factory NivelClasseFicha.fromJson(Map<String, dynamic> json) {
    return NivelClasseFicha(
      classeId: json['classeId'] as String,
      nivel: (json['nivel'] as num?)?.toInt() ?? 1,
      caminho: json['caminho'] as String?,
      periciasEscolhidasIds:
          (json['periciasEscolhidasIds'] as List?)?.cast<String>() ?? const [],
      poderesEscolhidosIds:
          (json['poderesEscolhidosIds'] as List?)?.cast<String>() ?? const [],
    );
  }
}

class PersonagemFicha {
  final String id;
  final String nome;
  final String? caminhoFoto;
  final String anotacoes;
  final String idade;
  final String alinhamento;
  final String peso;
  final String altura;
  final String descricaoAparencia;

  /// Atributos base comprados ou rolados (`FOR`, `DES`, `CON`, `INT`, `SAB`, `CAR`).
  final Map<String, int> atributosBase;

  final String? racaId;

  /// Atributos livres escolhidos pela raça (ex.: Humano escolhe 3 atributos +1).
  final List<String> atributosVariaveisRaca;

  final String? origemId;
  final List<String> periciasOrigemIds;
  final List<String> poderesOrigemIds;

  final String? divindadeId;
  final List<String> poderesConcedidosIds;

  final List<NivelClasseFicha> classes;
  final String? linhagemFeiticeiro;
  final String? elementoDraconico;
  final String? periciaObrigatoriaEscolha;
  final List<String> periciasInteligenciaIds;

  /// Perícias treinadas (união de classe, inteligência, origem, raça, poderes).
  final List<String> periciasTreinadasIds;

  /// Poderes extras fora da progressão de classe (ex.: Versátil, Deformidade, gerais).
  final List<String> poderesExtrasIds;

  /// Proficiências adicionais livres (adicionadas manualmente ou por treino/poderes).
  final List<String> proficienciasExtras;

  /// Escolhas específicas de Hooks (ex.: `deformidade_pericias`, `deformidade_poder_tormenta`,
  /// `aumento_de_atributo_0`: `'FOR'`, `versatil_pericia`, `versatil_poder`).
  final Map<String, dynamic> escolhasHooks;

  final List<String> magiasConhecidasIds;

  final List<ItemInventarioFicha> armas;
  final String? armaduraId;
  final List<String> armaduraMelhorias;
  final String? armaduraMaterial;
  final String? escudoId;
  final List<String> escudoMelhorias;
  final String? escudoMaterial;
  final List<ItemInventarioFicha> itens;
  final int tibares;
  final int tibaresCobre;
  final int tibaresOuro;

  double get totalEmTibares => tibares + (tibaresCobre / 10.0) + (tibaresOuro * 10.0);

  List<String> get armasIds => armas.map((a) => a.id).toList(growable: false);
  List<String> get itensIds => itens.map((i) => i.id).toList(growable: false);

  /// Toggles ativos em combate/ficha (ex.: `'ataque_poderoso': true`, `'combate_defensivo': true`).
  final Map<String, bool> poderesAtivosToggles;

  /// Condições ativas por ID canônico da tabela `condicoes` (ex.: `'abalado'`, `'vulneravel'`).
  final List<String> condicoesAtivasIds;

  /// Quando `false` (regra oficial T20), condições com os mesmos efeitos
  /// não acumulam penalidades e aplicam apenas a mais severa.
  final bool acumularPenalidadesCondicoes;

  /// Buffs, debuffs ou notas temporárias aplicadas manualmente na mesa.
  final List<EfeitoTemporarioFicha> efeitosTemporarios;

  /// Estado atual de mesa (null = cheio / máximo).
  final int? pvAtual;
  final int? pmAtual;
  final int pvTemporario;
  final int pmTemporario;
  final bool punicaoDivinaAtiva;
  final int experienciaAtual;

  /// Ajustes manuais explícitos (usados pelo jogador para `manual_only` ou efeitos da mesa).
  final int bonusManualDefesa;
  final int bonusManualPv;
  final int bonusManualPm;
  final int bonusManualRd;
  final Map<String, int> bonusManualRdTipada;
  final Map<String, int> bonusManualAtributos;
  final Map<String, int> bonusManualPericias;
  final int bonusManualCdMagia;
  final int bonusManualDeslocamento;

  const PersonagemFicha({
    required this.id,
    required this.nome,
    this.caminhoFoto,
    this.anotacoes = '',
    this.idade = '',
    this.alinhamento = '',
    this.peso = '',
    this.altura = '',
    this.descricaoAparencia = '',
    this.atributosBase = const {
      'FOR': 0,
      'DES': 0,
      'CON': 0,
      'INT': 0,
      'SAB': 0,
      'CAR': 0,
    },
    this.racaId,
    this.atributosVariaveisRaca = const [],
    this.origemId,
    this.periciasOrigemIds = const [],
    this.poderesOrigemIds = const [],
    this.divindadeId,
    this.poderesConcedidosIds = const [],
    this.classes = const [],
    this.linhagemFeiticeiro,
    this.elementoDraconico,
    this.periciaObrigatoriaEscolha,
    this.periciasInteligenciaIds = const [],
    this.periciasTreinadasIds = const [],
    this.poderesExtrasIds = const [],
    this.proficienciasExtras = const [],
    this.escolhasHooks = const {},
    this.magiasConhecidasIds = const [],
    this.armas = const [],
    this.armaduraId,
    this.armaduraMelhorias = const [],
    this.armaduraMaterial,
    this.escudoId,
    this.escudoMelhorias = const [],
    this.escudoMaterial,
    this.itens = const [],
    this.tibares = 0,
    this.tibaresCobre = 0,
    this.tibaresOuro = 0,
    this.poderesAtivosToggles = const {},
    this.condicoesAtivasIds = const [],
    this.acumularPenalidadesCondicoes = false,
    this.efeitosTemporarios = const [],
    this.pvAtual,
    this.pmAtual,
    this.pvTemporario = 0,
    this.pmTemporario = 0,
    this.punicaoDivinaAtiva = false,
    this.experienciaAtual = 0,
    this.bonusManualDefesa = 0,
    this.bonusManualPv = 0,
    this.bonusManualPm = 0,
    this.bonusManualRd = 0,
    this.bonusManualRdTipada = const {},
    this.bonusManualAtributos = const {},
    this.bonusManualPericias = const {},
    this.bonusManualCdMagia = 0,
    this.bonusManualDeslocamento = 0,
  });

  int get nivelTotal {
    if (classes.isEmpty) return 1;
    final soma = classes.fold<int>(0, (acc, c) => acc + c.nivel);
    return soma > 0 ? soma : 1;
  }

  /// Patamar T20: 1 (Iniciante 1–4), 2 (Veterano 5–10), 3 (Campeão 11–16), 4 (Lenda 17–20).
  int get patamar {
    final n = nivelTotal;
    if (n <= 4) return 1;
    if (n <= 10) return 2;
    if (n <= 16) return 3;
    return 4;
  }

  /// Bônus de treinamento T20 JdA: +2 (1–6), +4 (7–14), +6 (15–20).
  int get bonusTreinamento {
    final n = nivelTotal;
    if (n >= 15) return 6;
    if (n >= 7) return 4;
    return 2;
  }

  /// Poderes concedidos atualmente ativos (suspensos sob Punição Divina).
  List<String> get poderesConcedidosAtivosIds =>
      punicaoDivinaAtiva ? const [] : poderesConcedidosIds;

  /// Todos os IDs de poderes escolhidos explicitamente pelo jogador (sem habilidades raciais/classe automáticas).
  List<String> get todosPoderesEscolhidosIds {
    final ids = <String>[
      ...classes.expand((c) => c.poderesEscolhidosIds),
      ...poderesOrigemIds,
      ...poderesConcedidosAtivosIds,
      ...poderesExtrasIds,
    ];
    for (final chave in const [
      'deformidade_poder_tormenta',
      'versatil_poder',
      'memoria_postuma_poder',
      'memoria_postuma_habilidade',
      'golem_proposito_poder',
      'linhagem_rubra_poder',
    ]) {
      final val = escolhasHooks[chave];
      if (val is String && val.isNotEmpty) {
        ids.add(val);
      }
    }
    return ids;
  }

  /// Magias concedidas por Raça ou Devoção antes da etapa de Magias.
  Set<String> get magiasConcedidasIds => {
        if (racaId == 'aggelus') 'luz',
        if (racaId == 'sulfure') 'escuridao',
        if (racaId == 'dahllan') 'controlar_plantas',
        if (escolhasHooks['qareen_tatuagem_magia'] is String &&
            (escolhasHooks['qareen_tatuagem_magia'] as String).isNotEmpty)
          escolhasHooks['qareen_tatuagem_magia'] as String,
        if (escolhasHooks['centelha_magica'] is String &&
            (escolhasHooks['centelha_magica'] as String).isNotEmpty)
          escolhasHooks['centelha_magica'] as String,
        if (escolhasHooks['silfide_magias'] is List)
          ...(escolhasHooks['silfide_magias'] as List)
              .map((e) => e.toString())
              .where((s) => s.isNotEmpty),
        if (escolhasHooks['sereia_magias'] is List)
          ...(escolhasHooks['sereia_magias'] as List)
              .map((e) => e.toString())
              .where((s) => s.isNotEmpty),
      };

  PersonagemFicha copyWith({
    String? nome,
    String? caminhoFoto,
    bool limparCaminhoFoto = false,
    String? anotacoes,
    String? idade,
    String? alinhamento,
    String? peso,
    String? altura,
    String? descricaoAparencia,
    Map<String, int>? atributosBase,
    String? racaId,
    List<String>? atributosVariaveisRaca,
    String? origemId,
    bool limparOrigem = false,
    List<String>? periciasOrigemIds,
    List<String>? poderesOrigemIds,
    String? divindadeId,
    bool limparDivindade = false,
    List<String>? poderesConcedidosIds,
    List<NivelClasseFicha>? classes,
    String? linhagemFeiticeiro,
    bool limparLinhagemFeiticeiro = false,
    String? elementoDraconico,
    bool limparElementoDraconico = false,
    String? periciaObrigatoriaEscolha,
    bool limparPericiaObrigatoriaEscolha = false,
    List<String>? periciasInteligenciaIds,
    List<String>? periciasTreinadasIds,
    List<String>? poderesExtrasIds,
    List<String>? proficienciasExtras,
    Map<String, dynamic>? escolhasHooks,
    List<String>? magiasConhecidasIds,
    List<ItemInventarioFicha>? armas,
    String? armaduraId,
    bool limparArmadura = false,
    List<String>? armaduraMelhorias,
    String? armaduraMaterial,
    bool limparArmaduraMaterial = false,
    String? escudoId,
    bool limparEscudo = false,
    List<String>? escudoMelhorias,
    String? escudoMaterial,
    bool limparEscudoMaterial = false,
    List<ItemInventarioFicha>? itens,
    int? tibares,
    int? tibaresCobre,
    int? tibaresOuro,
    Map<String, bool>? poderesAtivosToggles,
    List<String>? condicoesAtivasIds,
    bool? acumularPenalidadesCondicoes,
    List<EfeitoTemporarioFicha>? efeitosTemporarios,
    int? pvAtual,
    int? pmAtual,
    int? pvTemporario,
    int? pmTemporario,
    bool? punicaoDivinaAtiva,
    int? experienciaAtual,
    int? bonusManualDefesa,
    int? bonusManualPv,
    int? bonusManualPm,
    int? bonusManualRd,
    Map<String, int>? bonusManualRdTipada,
    Map<String, int>? bonusManualAtributos,
    Map<String, int>? bonusManualPericias,
    int? bonusManualCdMagia,
    int? bonusManualDeslocamento,
  }) {
    return PersonagemFicha(
      id: id,
      nome: nome ?? this.nome,
      caminhoFoto: limparCaminhoFoto ? null : (caminhoFoto ?? this.caminhoFoto),
      anotacoes: anotacoes ?? this.anotacoes,
      idade: idade ?? this.idade,
      alinhamento: alinhamento ?? this.alinhamento,
      peso: peso ?? this.peso,
      altura: altura ?? this.altura,
      descricaoAparencia: descricaoAparencia ?? this.descricaoAparencia,
      atributosBase: atributosBase ?? this.atributosBase,
      racaId: racaId ?? this.racaId,
      atributosVariaveisRaca:
          atributosVariaveisRaca ?? this.atributosVariaveisRaca,
      origemId: limparOrigem ? null : (origemId ?? this.origemId),
      periciasOrigemIds: periciasOrigemIds ?? this.periciasOrigemIds,
      poderesOrigemIds: poderesOrigemIds ?? this.poderesOrigemIds,
      divindadeId: limparDivindade ? null : (divindadeId ?? this.divindadeId),
      poderesConcedidosIds: poderesConcedidosIds ?? this.poderesConcedidosIds,
      classes: classes ?? this.classes,
      linhagemFeiticeiro: limparLinhagemFeiticeiro
          ? null
          : (linhagemFeiticeiro ?? this.linhagemFeiticeiro),
      elementoDraconico: limparElementoDraconico
          ? null
          : (elementoDraconico ?? this.elementoDraconico),
      periciaObrigatoriaEscolha: limparPericiaObrigatoriaEscolha
          ? null
          : (periciaObrigatoriaEscolha ?? this.periciaObrigatoriaEscolha),
      periciasInteligenciaIds:
          periciasInteligenciaIds ?? this.periciasInteligenciaIds,
      periciasTreinadasIds: periciasTreinadasIds ?? this.periciasTreinadasIds,
      poderesExtrasIds: poderesExtrasIds ?? this.poderesExtrasIds,
      proficienciasExtras: proficienciasExtras ?? this.proficienciasExtras,
      escolhasHooks: escolhasHooks ?? this.escolhasHooks,
      magiasConhecidasIds: magiasConhecidasIds ?? this.magiasConhecidasIds,
      armas: armas ?? this.armas,
      armaduraId: limparArmadura ? null : (armaduraId ?? this.armaduraId),
      armaduraMelhorias: armaduraMelhorias ?? this.armaduraMelhorias,
      armaduraMaterial: limparArmaduraMaterial
          ? null
          : (armaduraMaterial ?? this.armaduraMaterial),
      escudoId: limparEscudo ? null : (escudoId ?? this.escudoId),
      escudoMelhorias: escudoMelhorias ?? this.escudoMelhorias,
      escudoMaterial: limparEscudoMaterial
          ? null
          : (escudoMaterial ?? this.escudoMaterial),
      itens: itens ?? this.itens,
      tibares: tibares ?? this.tibares,
      tibaresCobre: tibaresCobre ?? this.tibaresCobre,
      tibaresOuro: tibaresOuro ?? this.tibaresOuro,
      poderesAtivosToggles: poderesAtivosToggles ?? this.poderesAtivosToggles,
      condicoesAtivasIds: condicoesAtivasIds ?? this.condicoesAtivasIds,
      acumularPenalidadesCondicoes:
          acumularPenalidadesCondicoes ?? this.acumularPenalidadesCondicoes,
      efeitosTemporarios: efeitosTemporarios ?? this.efeitosTemporarios,
      pvAtual: pvAtual ?? this.pvAtual,
      pmAtual: pmAtual ?? this.pmAtual,
      pvTemporario: pvTemporario ?? this.pvTemporario,
      pmTemporario: pmTemporario ?? this.pmTemporario,
      punicaoDivinaAtiva: punicaoDivinaAtiva ?? this.punicaoDivinaAtiva,
      experienciaAtual: experienciaAtual ?? this.experienciaAtual,
      bonusManualDefesa: bonusManualDefesa ?? this.bonusManualDefesa,
      bonusManualPv: bonusManualPv ?? this.bonusManualPv,
      bonusManualPm: bonusManualPm ?? this.bonusManualPm,
      bonusManualRd: bonusManualRd ?? this.bonusManualRd,
      bonusManualRdTipada: bonusManualRdTipada ?? this.bonusManualRdTipada,
      bonusManualAtributos: bonusManualAtributos ?? this.bonusManualAtributos,
      bonusManualPericias: bonusManualPericias ?? this.bonusManualPericias,
      bonusManualCdMagia: bonusManualCdMagia ?? this.bonusManualCdMagia,
      bonusManualDeslocamento:
          bonusManualDeslocamento ?? this.bonusManualDeslocamento,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'nome': nome,
        if (caminhoFoto != null) 'caminhoFoto': caminhoFoto,
        'anotacoes': anotacoes,
        if (idade.isNotEmpty) 'idade': idade,
        if (alinhamento.isNotEmpty) 'alinhamento': alinhamento,
        if (peso.isNotEmpty) 'peso': peso,
        if (altura.isNotEmpty) 'altura': altura,
        if (descricaoAparencia.isNotEmpty)
          'descricaoAparencia': descricaoAparencia,
        'atributosBase': atributosBase,
        if (racaId != null) 'racaId': racaId,
        'atributosVariaveisRaca': atributosVariaveisRaca,
        if (origemId != null) 'origemId': origemId,
        'periciasOrigemIds': periciasOrigemIds,
        'poderesOrigemIds': poderesOrigemIds,
        if (divindadeId != null) 'divindadeId': divindadeId,
        'poderesConcedidosIds': poderesConcedidosIds,
        'classes': classes.map((c) => c.toJson()).toList(),
        if (linhagemFeiticeiro != null)
          'linhagemFeiticeiro': linhagemFeiticeiro,
        if (elementoDraconico != null) 'elementoDraconico': elementoDraconico,
        if (periciaObrigatoriaEscolha != null)
          'periciaObrigatoriaEscolha': periciaObrigatoriaEscolha,
        'periciasInteligenciaIds': periciasInteligenciaIds,
        'periciasTreinadasIds': periciasTreinadasIds,
        'poderesExtrasIds': poderesExtrasIds,
        if (proficienciasExtras.isNotEmpty)
          'proficienciasExtras': proficienciasExtras,
        'escolhasHooks': escolhasHooks,
        'magiasConhecidasIds': magiasConhecidasIds,
        'armas': armas.map((a) => a.toJson()).toList(),
        if (armaduraId != null) 'armaduraId': armaduraId,
        if (armaduraMelhorias.isNotEmpty)
          'armaduraMelhorias': armaduraMelhorias,
        if (armaduraMaterial != null) 'armaduraMaterial': armaduraMaterial,
        if (escudoId != null) 'escudoId': escudoId,
        if (escudoMelhorias.isNotEmpty) 'escudoMelhorias': escudoMelhorias,
        if (escudoMaterial != null) 'escudoMaterial': escudoMaterial,
        'itens': itens.map((i) => i.toJson()).toList(),
        'tibares': tibares,
        if (tibaresCobre != 0) 'tibaresCobre': tibaresCobre,
        if (tibaresOuro != 0) 'tibaresOuro': tibaresOuro,
        'poderesAtivosToggles': poderesAtivosToggles,
        'condicoesAtivasIds': condicoesAtivasIds,
        if (acumularPenalidadesCondicoes)
          'acumularPenalidadesCondicoes': true,
        if (efeitosTemporarios.isNotEmpty)
          'efeitosTemporarios':
              efeitosTemporarios.map((e) => e.toJson()).toList(),
        if (pvAtual != null) 'pvAtual': pvAtual,
        if (pmAtual != null) 'pmAtual': pmAtual,
        if (pvTemporario > 0) 'pvTemporario': pvTemporario,
        if (pmTemporario > 0) 'pmTemporario': pmTemporario,
        if (punicaoDivinaAtiva) 'punicaoDivinaAtiva': true,
        'experienciaAtual': experienciaAtual,
        'bonusManualDefesa': bonusManualDefesa,
        'bonusManualPv': bonusManualPv,
        'bonusManualPm': bonusManualPm,
        if (bonusManualRd != 0) 'bonusManualRd': bonusManualRd,
        if (bonusManualRdTipada.isNotEmpty)
          'bonusManualRdTipada': bonusManualRdTipada,
        if (bonusManualAtributos.isNotEmpty)
          'bonusManualAtributos': bonusManualAtributos,
        'bonusManualPericias': bonusManualPericias,
        if (bonusManualCdMagia != 0) 'bonusManualCdMagia': bonusManualCdMagia,
        if (bonusManualDeslocamento != 0)
          'bonusManualDeslocamento': bonusManualDeslocamento,
      };

  factory PersonagemFicha.fromJson(Map<String, dynamic> json) {
    return PersonagemFicha(
      id: json['id'] as String,
      nome: (json['nome'] as String?) ?? 'Aventureiro',
      caminhoFoto: json['caminhoFoto'] as String?,
      anotacoes: (json['anotacoes'] as String?) ?? '',
      idade: (json['idade'] as String?) ?? '',
      alinhamento: (json['alinhamento'] as String?) ?? '',
      peso: (json['peso'] as String?) ?? '',
      altura: (json['altura'] as String?) ?? '',
      descricaoAparencia: (json['descricaoAparencia'] as String?) ?? '',
      atributosBase: (json['atributosBase'] as Map?)?.map(
            (k, v) => MapEntry(k.toString(), (v as num).toInt()),
          ) ??
          const {'FOR': 0, 'DES': 0, 'CON': 0, 'INT': 0, 'SAB': 0, 'CAR': 0},
      racaId: json['racaId'] as String?,
      atributosVariaveisRaca:
          (json['atributosVariaveisRaca'] as List?)?.cast<String>() ?? const [],
      origemId: json['origemId'] as String?,
      periciasOrigemIds:
          (json['periciasOrigemIds'] as List?)?.cast<String>() ?? const [],
      poderesOrigemIds:
          (json['poderesOrigemIds'] as List?)?.cast<String>() ?? const [],
      divindadeId: json['divindadeId'] as String?,
      poderesConcedidosIds:
          (json['poderesConcedidosIds'] as List?)?.cast<String>() ?? const [],
      classes: (json['classes'] as List?)
              ?.whereType<Map>()
              .map((e) => NivelClasseFicha.fromJson(Map<String, dynamic>.from(e)))
              .toList() ??
          const [],
      linhagemFeiticeiro: json['linhagemFeiticeiro'] as String?,
      elementoDraconico: json['elementoDraconico'] as String?,
      periciaObrigatoriaEscolha: json['periciaObrigatoriaEscolha'] as String?,
      periciasInteligenciaIds:
          (json['periciasInteligenciaIds'] as List?)?.cast<String>() ?? const [],
      periciasTreinadasIds:
          (json['periciasTreinadasIds'] as List?)?.cast<String>() ?? const [],
      poderesExtrasIds:
          (json['poderesExtrasIds'] as List?)?.cast<String>() ?? const [],
      proficienciasExtras:
          (json['proficienciasExtras'] as List?)?.cast<String>() ?? const [],
      escolhasHooks: (json['escolhasHooks'] as Map?) != null
          ? Map<String, dynamic>.from(json['escolhasHooks'] as Map)
          : const {},
      magiasConhecidasIds:
          (json['magiasConhecidasIds'] as List?)?.cast<String>() ?? const [],
      armas: ((json['armas'] ?? json['armasIds']) as List?)
              ?.map(ItemInventarioFicha.fromDynamic)
              .toList() ??
          const [],
      armaduraId: json['armaduraId'] as String?,
      armaduraMelhorias:
          (json['armaduraMelhorias'] as List?)?.cast<String>() ?? const [],
      armaduraMaterial: json['armaduraMaterial'] as String?,
      escudoId: json['escudoId'] as String?,
      escudoMelhorias:
          (json['escudoMelhorias'] as List?)?.cast<String>() ?? const [],
      escudoMaterial: json['escudoMaterial'] as String?,
      itens: ((json['itens'] ?? json['itensIds']) as List?)
              ?.map(ItemInventarioFicha.fromDynamic)
              .toList() ??
          const [],
      tibares: (json['tibares'] as num?)?.toInt() ?? 0,
      tibaresCobre: (json['tibaresCobre'] as num?)?.toInt() ?? 0,
      tibaresOuro: (json['tibaresOuro'] as num?)?.toInt() ?? 0,
      poderesAtivosToggles: (json['poderesAtivosToggles'] as Map?)?.map(
            (k, v) => MapEntry(k.toString(), v == true),
          ) ??
          const {},
      condicoesAtivasIds:
          (json['condicoesAtivasIds'] as List?)?.cast<String>() ?? const [],
      acumularPenalidadesCondicoes:
          json['acumularPenalidadesCondicoes'] == true ||
              json['acumularPenalidadesCondicoesDistintas'] == true,
      efeitosTemporarios: (json['efeitosTemporarios'] as List?)
              ?.whereType<Map>()
              .map(
                (e) =>
                    EfeitoTemporarioFicha.fromJson(Map<String, dynamic>.from(e)),
              )
              .toList() ??
          const [],
      pvAtual: (json['pvAtual'] as num?)?.toInt(),
      pmAtual: (json['pmAtual'] as num?)?.toInt(),
      pvTemporario: max(0, (json['pvTemporario'] as num?)?.toInt() ?? 0),
      pmTemporario: max(0, (json['pmTemporario'] as num?)?.toInt() ?? 0),
      punicaoDivinaAtiva: json['punicaoDivinaAtiva'] == true,
      experienciaAtual: (json['experienciaAtual'] as num?)?.toInt() ?? 0,
      bonusManualDefesa: (json['bonusManualDefesa'] as num?)?.toInt() ?? 0,
      bonusManualPv: (json['bonusManualPv'] as num?)?.toInt() ?? 0,
      bonusManualPm: (json['bonusManualPm'] as num?)?.toInt() ?? 0,
      bonusManualRd: (json['bonusManualRd'] as num?)?.toInt() ?? 0,
      bonusManualRdTipada: (json['bonusManualRdTipada'] as Map?)?.map(
            (k, v) => MapEntry(k.toString(), (v as num).toInt()),
          ) ??
          const {},
      bonusManualAtributos: (json['bonusManualAtributos'] as Map?)?.map(
            (k, v) => MapEntry(k.toString(), (v as num).toInt()),
          ) ??
          const {},
      bonusManualPericias: (json['bonusManualPericias'] as Map?)?.map(
            (k, v) => MapEntry(k.toString(), (v as num).toInt()),
          ) ??
          const {},
      bonusManualCdMagia: (json['bonusManualCdMagia'] as num?)?.toInt() ?? 0,
      bonusManualDeslocamento:
          (json['bonusManualDeslocamento'] as num?)?.toInt() ?? 0,
    );
  }
}
