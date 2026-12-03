import 'json_parse_helpers.dart';

class ArmaEntry {
  final String id;
  final String name;
  final String category;
  final int? price;
  final String? damage;
  final String? damageType;
  final String? critical;
  final String? range;
  final double? weight;
  final List<dynamic> properties;
  final String description;
  final String livroId;

  const ArmaEntry({
    required this.id,
    required this.name,
    required this.category,
    this.price,
    this.damage,
    this.damageType,
    this.critical,
    this.range,
    this.weight,
    required this.properties,
    required this.description,
    required this.livroId,
  });

  Set<String> get tracos =>
      properties.whereType<String>().map((s) => s.toLowerCase()).toSet();

  Map<String, dynamic> get hooksCombate {
    final merged = <String, dynamic>{};
    for (final p in properties) {
      if (p is Map) {
        for (final e in p.entries) {
          merged[e.key.toString()] = e.value;
        }
      }
    }
    return merged;
  }

  bool get isAgil => tracos.contains('agil');
  bool get isAdaptavel => tracos.contains('adaptavel');
  bool get isAlongada => tracos.contains('alongada');
  bool get isDesbalanceada => tracos.contains('desbalanceada');
  bool get isDupla => tracos.contains('dupla');
  bool get isVersatil => tracos.contains('versatil');
  bool get isArremessavel => hooksCombate['arremessavel'] == true;
  bool get usaDestrezaAtaque => hooksCombate['usa_destreza_ataque'] == true;
  bool get usaForcaDano => hooksCombate['usa_forca_dano'] == true;
  bool get usaMarcialDuasMaos => hooksCombate['uso_marcial_duas_maos'] == true;
  double? get alcanceAtaqueMetros =>
      (hooksCombate['alcance_ataque'] as num?)?.toDouble();
  String? get recarregarAcao => hooksCombate['recarregar'] as String?;

  List<String> get etiquetasCombate {
    final out = <String>[];
    const nomesTracos = {
      'agil': 'Ágil',
      'adaptavel': 'Adaptável',
      'alongada': 'Alongada',
      'desbalanceada': 'Desbalanceada',
      'dupla': 'Dupla',
      'versatil': 'Versátil',
    };
    for (final t in tracos) {
      out.add(nomesTracos[t] ?? t);
    }
    final h = hooksCombate;
    if (h['arremessavel'] == true) out.add('Arremessável');
    if (h['alcance_ataque'] is num) {
      out.add('Alcance ${h['alcance_ataque']}m');
    }
    if (h['usa_destreza_ataque'] == true) out.add('Usa DES no ataque');
    if (h['usa_forca_dano'] == true) out.add('Soma FOR no dano');
    if (h['uso_marcial_duas_maos'] == true) out.add('Marcial (2 mãos)');
    if (h['recarregar'] is String) {
      final acao = switch (h['recarregar']) {
        'acao_movimento' => 'ação de mov.',
        'acao_padrao' => 'ação padrão',
        final v => v.toString(),
      };
      out.add('Recarga: $acao');
    }
    if (h['bonus_manobra'] is Map) {
      final m = h['bonus_manobra'] as Map;
      final itens = m.entries.map((e) => '+${e.value} ${e.key}').join(', ');
      if (itens.isNotEmpty) out.add(itens);
    }
    if (h['ocultar_bonus'] is num) out.add('+${h['ocultar_bonus']} ocultar');
    if (h['corpo_a_corpo_penalidade'] is num) {
      out.add('${h['corpo_a_corpo_penalidade']} corpo a corpo');
    }
    if (h['investida_montada_dano_extra'] is String) {
      out.add('+${h['investida_montada_dano_extra']} investida montada');
    }
    if (h['pode_usar_montado'] == true) out.add('Uso montado');
    if (h['nao_pode_usar_montado'] == true) out.add('Não usa montado');
    if (h['nao_causa_dano'] == true) out.add('Enreda alvo');
    return out;
  }

  factory ArmaEntry.fromRow(Map<String, Object?> row) {
    return ArmaEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      category: row['category'] as String,
      price: JsonParseHelpers.toInt(row['price']),
      damage: row['damage'] as String?,
      damageType: row['damage_type'] as String?,
      critical: row['critical'] as String?,
      range: row['range'] as String?,
      weight: JsonParseHelpers.toDouble(row['weight']),
      properties: JsonParseHelpers.decodeList(row['properties']),
      description: (row['description'] as String?) ?? '',
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}

class ArmaduraEntry {
  final String id;
  final String name;
  final String category;
  final int? price;
  final int defenseBonus;
  final int armorPenalty;
  final double? weight;
  final List<dynamic> properties;
  final String description;
  final String livroId;

  const ArmaduraEntry({
    required this.id,
    required this.name,
    required this.category,
    this.price,
    required this.defenseBonus,
    required this.armorPenalty,
    this.weight,
    required this.properties,
    required this.description,
    required this.livroId,
  });

  bool get isHeavy => category.toLowerCase() == 'pesada';

  List<String> get etiquetas {
    final out = <String>[];
    for (final p in properties) {
      if (p is! Map) continue;
      if (p['bonus_fortitude'] is num) {
        out.add('+${p['bonus_fortitude']} Fortitude');
      }
      if (p['sem_destreza_defesa'] == true) out.add('Sem DES na Defesa');
      if (p['reducao_deslocamento'] is num) {
        out.add('${p['reducao_deslocamento']}m deslocamento');
      }
    }
    return out;
  }

  factory ArmaduraEntry.fromRow(Map<String, Object?> row) {
    return ArmaduraEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      category: row['category'] as String,
      price: JsonParseHelpers.toInt(row['price']),
      defenseBonus: JsonParseHelpers.toInt(row['defense_bonus']) ?? 0,
      armorPenalty: JsonParseHelpers.toInt(row['armor_penalty']) ?? 0,
      weight: JsonParseHelpers.toDouble(row['weight']),
      properties: JsonParseHelpers.decodeList(row['properties']),
      description: (row['description'] as String?) ?? '',
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}

class EscudoEntry {
  final String id;
  final String name;
  final int? price;
  final int defenseBonus;
  final int armorPenalty;
  final double? weight;
  final List<dynamic> properties;
  final String description;
  final String livroId;

  const EscudoEntry({
    required this.id,
    required this.name,
    this.price,
    required this.defenseBonus,
    required this.armorPenalty,
    this.weight,
    required this.properties,
    required this.description,
    required this.livroId,
  });

  List<String> get etiquetas {
    final out = <String>[];
    for (final p in properties) {
      if (p is! Map) continue;
      if (p['mao_livre_parcial'] == true) out.add('Mão livre p/ carregar');
      if (p['mao_ocupada'] == true) out.add('Ocupa a mão');
    }
    return out;
  }

  factory EscudoEntry.fromRow(Map<String, Object?> row) {
    return EscudoEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      price: JsonParseHelpers.toInt(row['price']),
      defenseBonus: JsonParseHelpers.toInt(row['defense_bonus']) ?? 0,
      armorPenalty: JsonParseHelpers.toInt(row['armor_penalty']) ?? 0,
      weight: JsonParseHelpers.toDouble(row['weight']),
      properties: JsonParseHelpers.decodeList(row['properties']),
      description: (row['description'] as String?) ?? '',
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}

class ItemEntry {
  final String id;
  final String name;
  final String? category;
  final int? price;
  final double? weight;
  final String description;
  final Map<String, dynamic> effects;
  final String livroId;

  const ItemEntry({
    required this.id,
    required this.name,
    this.category,
    this.price,
    this.weight,
    required this.description,
    required this.effects,
    required this.livroId,
  });

  factory ItemEntry.fromRow(Map<String, Object?> row) {
    return ItemEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      category: row['category'] as String?,
      price: JsonParseHelpers.toInt(row['price']),
      weight: JsonParseHelpers.toDouble(row['weight']),
      description: (row['description'] as String?) ?? '',
      effects: JsonParseHelpers.decodeMap(row['effects']),
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}

class MelhoriaEntry {
  final String id;
  final String name;
  final String description;
  final List<String> applicableTo;
  final int? price;
  final List<Map<String, dynamic>> effects;
  final String livroId;

  const MelhoriaEntry({
    required this.id,
    required this.name,
    required this.description,
    required this.applicableTo,
    this.price,
    required this.effects,
    required this.livroId,
  });

  factory MelhoriaEntry.fromRow(Map<String, Object?> row) {
    return MelhoriaEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      description: (row['description'] as String?) ?? '',
      applicableTo: JsonParseHelpers.decodeStringList(row['applicable_to']),
      price: JsonParseHelpers.toInt(row['price']),
      effects: JsonParseHelpers.decodeMapList(row['effects']),
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}

class EncantamentoEntry {
  final String id;
  final String name;
  final String description;
  final String categoria;
  final bool escudoOnly;
  final bool contaComoDois;
  final bool maldicao;
  final List<dynamic> prerequisitos;
  final List<Map<String, dynamic>> effects;
  final String livroId;

  const EncantamentoEntry({
    required this.id,
    required this.name,
    required this.description,
    required this.categoria,
    required this.escudoOnly,
    required this.contaComoDois,
    required this.maldicao,
    required this.prerequisitos,
    required this.effects,
    required this.livroId,
  });

  factory EncantamentoEntry.fromRow(Map<String, Object?> row) {
    return EncantamentoEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      description: (row['description'] as String?) ?? '',
      categoria: row['categoria'] as String,
      escudoOnly: JsonParseHelpers.toBool(row['escudo_only']),
      contaComoDois: JsonParseHelpers.toBool(row['conta_como_dois']),
      maldicao: JsonParseHelpers.toBool(row['maldicao']),
      prerequisitos: JsonParseHelpers.decodeList(row['prerequisitos']),
      effects: JsonParseHelpers.decodeMapList(row['effects']),
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}
