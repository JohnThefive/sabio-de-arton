import 'dart:convert';

dynamic _tryDecodeJson(Object? raw) {
  if (raw == null) return null;
  if (raw is! String) return raw;
  final trimmed = raw.trim();
  if (trimmed.isEmpty || trimmed == 'null') return null;
  try {
    return jsonDecode(trimmed);
  } catch (_) {
    return raw;
  }
}

Map<String, dynamic> _asMap(Object? raw) {
  final decoded = _tryDecodeJson(raw);
  if (decoded is Map<String, dynamic>) return decoded;
  if (decoded is Map) {
    return decoded.map((k, v) => MapEntry(k.toString(), v));
  }
  return const {};
}

List<dynamic> _asList(Object? raw) {
  final decoded = _tryDecodeJson(raw);
  if (decoded is List) return decoded;
  return const [];
}

List<String> _asStringList(Object? raw) {
  final list = _asList(raw);
  return list.map((e) => e.toString()).toList(growable: false);
}

int? _asInt(Object? raw) {
  if (raw == null) return null;
  if (raw is int) return raw;
  if (raw is num) return raw.toInt();
  return int.tryParse(raw.toString());
}

double? _asDouble(Object? raw) {
  if (raw == null) return null;
  if (raw is double) return raw;
  if (raw is num) return raw.toDouble();
  return double.tryParse(raw.toString());
}

bool _asBool(Object? raw) {
  if (raw is bool) return raw;
  if (raw is num) return raw != 0;
  if (raw is String) return raw == '1' || raw.toLowerCase() == 'true';
  return false;
}

class LivroEntry {
  const LivroEntry({
    required this.id,
    required this.nome,
    required this.nomeCurto,
  });

  factory LivroEntry.fromRow(Map<String, Object?> row) => LivroEntry(
    id: row['id'].toString(),
    nome: row['nome']?.toString() ?? '',
    nomeCurto: row['nome_curto']?.toString() ?? '',
  );

  final String id;
  final String nome;
  final String nomeCurto;
}

class RacaEntry {
  const RacaEntry({
    required this.id,
    required this.name,
    required this.livroId,
    required this.description,
    required this.size,
    required this.movement,
    required this.vision,
    required this.visionRange,
    required this.attributeBonuses,
    required this.chosenAttributeBonus,
    required this.skillBonuses,
    required this.racialAbilities,
    required this.chosenAbilitiesAmount,
    required this.availableChosenAbilities,
  });

  factory RacaEntry.fromRow(Map<String, Object?> row) {
    final attrRaw = _asMap(row['attribute_bonuses']);
    final attrBonuses = <String, int>{};
    for (final entry in attrRaw.entries) {
      final v = _asInt(entry.value);
      if (v != null) attrBonuses[entry.key] = v;
    }

    return RacaEntry(
      id: row['id'].toString(),
      name: row['name']?.toString() ?? '',
      livroId: row['livro_id']?.toString() ?? 't20_eja',
      description: row['description']?.toString() ?? '',
      size: row['size']?.toString() ?? 'Médio',
      movement: _tryDecodeJson(row['movement']),
      vision: row['vision']?.toString(),
      visionRange: _asInt(row['vision_range']),
      attributeBonuses: attrBonuses,
      chosenAttributeBonus: _tryDecodeJson(row['chosen_attribute_bonus']),
      skillBonuses: _asList(row['skill_bonuses']),
      racialAbilities: _asList(row['racial_abilities']),
      chosenAbilitiesAmount: _asInt(row['chosen_abilities_amount']) ?? 0,
      availableChosenAbilities: _asList(row['available_chosen_abilities']),
    );
  }

  final String id;
  final String name;
  final String livroId;
  final String description;
  final String size;
  final dynamic movement;
  final String? vision;
  final int? visionRange;
  final Map<String, int> attributeBonuses;
  final dynamic chosenAttributeBonus;
  final List<dynamic> skillBonuses;
  final List<dynamic> racialAbilities;
  final int chosenAbilitiesAmount;
  final List<dynamic> availableChosenAbilities;
}

class ClasseEntry {
  const ClasseEntry({
    required this.id,
    required this.name,
    required this.livroId,
    required this.hitPoints,
    required this.manaPoints,
    required this.skills,
    required this.proficiencies,
    required this.abilities,
    required this.powers,
    required this.progression,
    required this.spellcasting,
  });

  factory ClasseEntry.fromRow(Map<String, Object?> row) => ClasseEntry(
    id: row['id'].toString(),
    name: row['name']?.toString() ?? '',
    livroId: row['livro_id']?.toString() ?? 't20_eja',
    hitPoints: _asMap(row['hit_points']),
    manaPoints: _asMap(row['mana_points']),
    skills: _asMap(row['skills']),
    proficiencies: _asList(row['proficiencies']),
    abilities: _asList(row['abilities']),
    powers: _asList(row['powers']),
    progression: _asList(row['progression']),
    spellcasting: _tryDecodeJson(row['spellcasting']),
  );

  final String id;
  final String name;
  final String livroId;
  final Map<String, dynamic> hitPoints;
  final Map<String, dynamic> manaPoints;
  final Map<String, dynamic> skills;
  final List<dynamic> proficiencies;
  final List<dynamic> abilities;
  final List<dynamic> powers;
  final List<dynamic> progression;
  final dynamic spellcasting;

  int get pvInicial => _asInt(hitPoints['initial']) ?? 0;
  int get pvPorNivel => _asInt(hitPoints['per_level']) ?? 0;
  int get pmPorNivel => _asInt(manaPoints['per_level']) ?? 0;
}

class OrigemEntry {
  const OrigemEntry({
    required this.id,
    required this.name,
    required this.livroId,
    required this.description,
    required this.items,
    required this.benefits,
    required this.uniquePower,
  });

  factory OrigemEntry.fromRow(Map<String, Object?> row) => OrigemEntry(
    id: row['id'].toString(),
    name: row['name']?.toString() ?? '',
    livroId: row['livro_id']?.toString() ?? 't20_eja',
    description: row['description']?.toString() ?? '',
    items: _asList(row['items']),
    benefits: _tryDecodeJson(row['benefits']),
    uniquePower: row['unique_power']?.toString(),
  );

  final String id;
  final String name;
  final String livroId;
  final String description;
  final List<dynamic> items;
  final dynamic benefits;
  final String? uniquePower;
}

class DivindadeEntry {
  const DivindadeEntry({
    required this.id,
    required this.name,
    required this.livroId,
    required this.title,
    required this.description,
    required this.beliefsObjectives,
    required this.holySymbol,
    required this.energy,
    required this.preferredWeapon,
    required this.devotees,
    required this.grantedPowers,
    required this.obligationsRestrictions,
  });

  factory DivindadeEntry.fromRow(Map<String, Object?> row) => DivindadeEntry(
    id: row['id'].toString(),
    name: row['name']?.toString() ?? '',
    livroId: row['livro_id']?.toString() ?? 't20_eja',
    title: row['title']?.toString() ?? '',
    description: row['description']?.toString() ?? '',
    beliefsObjectives: row['beliefs_objectives']?.toString() ?? '',
    holySymbol: row['holy_symbol']?.toString() ?? '',
    energy: row['energy']?.toString() ?? '',
    preferredWeapon: row['preferred_weapon']?.toString() ?? '',
    devotees: _tryDecodeJson(row['devotees']),
    grantedPowers: _asList(row['granted_powers']),
    obligationsRestrictions: row['obligations_restrictions']?.toString() ?? '',
  );

  final String id;
  final String name;
  final String livroId;
  final String title;
  final String description;
  final String beliefsObjectives;
  final String holySymbol;
  final String energy;
  final String preferredWeapon;
  final dynamic devotees;
  final List<dynamic> grantedPowers;
  final String obligationsRestrictions;
}

class PericiaEntry {
  const PericiaEntry({
    required this.id,
    required this.name,
    required this.livroId,
    required this.atributo,
    required this.trainedOnly,
    required this.armorPenalty,
    required this.resistanceSkill,
    required this.description,
    required this.uses,
  });

  factory PericiaEntry.fromRow(Map<String, Object?> row) => PericiaEntry(
    id: row['id'].toString(),
    name: row['name']?.toString() ?? '',
    livroId: row['livro_id']?.toString() ?? 't20_eja',
    atributo: row['atributo']?.toString() ?? '',
    trainedOnly: _asBool(row['trained_only']),
    armorPenalty: _asBool(row['armor_penalty']),
    resistanceSkill: _asBool(row['resistance_skill']),
    description: row['description']?.toString() ?? '',
    uses: _asList(row['uses']),
  );

  final String id;
  final String name;
  final String livroId;
  final String atributo;
  final bool trainedOnly;
  final bool armorPenalty;
  final bool resistanceSkill;
  final String description;
  final List<dynamic> uses;
}

class PoderEntry {
  const PoderEntry({
    required this.id,
    required this.name,
    required this.type,
    required this.livroId,
    required this.description,
    required this.effects,
    required this.costs,
    required this.prerequisites,
    required this.originId,
    required this.classId,
    required this.deities,
  });

  factory PoderEntry.fromRow(Map<String, Object?> row) => PoderEntry(
    id: row['id'].toString(),
    name: row['name']?.toString() ?? '',
    type: row['type']?.toString() ?? '',
    livroId: row['livro_id']?.toString() ?? 't20_eja',
    description: row['description']?.toString() ?? '',
    effects: _tryDecodeJson(row['effects']),
    costs: _asList(row['costs']),
    prerequisites: _asList(row['prerequisites']),
    originId: row['origin_id']?.toString(),
    classId: row['class_id']?.toString(),
    deities: _asStringList(row['deities']),
  );

  final String id;
  final String name;
  final String type;
  final String livroId;
  final String description;
  final dynamic effects;
  final List<dynamic> costs;
  final List<dynamic> prerequisites;
  final String? originId;
  final String? classId;
  final List<String> deities;
}

class MagiaEntry {
  const MagiaEntry({
    required this.id,
    required this.name,
    required this.type,
    required this.circle,
    required this.school,
    required this.livroId,
    required this.execution,
    required this.range,
    required this.duration,
    required this.description,
    required this.resistenceEffect,
    required this.resistenceSkill,
    required this.enhancements,
    required this.effects,
  });

  factory MagiaEntry.fromRow(Map<String, Object?> row) => MagiaEntry(
    id: row['id'].toString(),
    name: row['name']?.toString() ?? '',
    type: row['type']?.toString() ?? '',
    circle: _asInt(row['circle']) ?? 1,
    school: row['school']?.toString() ?? '',
    livroId: row['livro_id']?.toString() ?? 't20_eja',
    execution: row['execution']?.toString() ?? '',
    range: row['range']?.toString() ?? '',
    duration: row['duration']?.toString() ?? '',
    description: row['description']?.toString() ?? '',
    resistenceEffect: row['resistence_effect']?.toString(),
    resistenceSkill: row['resistence_skill']?.toString(),
    enhancements: _asList(row['enhancements']),
    effects: _tryDecodeJson(row['effects']),
  );

  final String id;
  final String name;
  final String type;
  final int circle;
  final String school;
  final String livroId;
  final String execution;
  final String range;
  final String duration;
  final String description;
  final String? resistenceEffect;
  final String? resistenceSkill;
  final List<dynamic> enhancements;
  final dynamic effects;
}

class ArmaEntry {
  const ArmaEntry({
    required this.id,
    required this.name,
    required this.category,
    required this.livroId,
    required this.price,
    required this.damage,
    required this.damageType,
    required this.critical,
    required this.range,
    required this.weight,
    required this.properties,
    required this.description,
  });

  factory ArmaEntry.fromRow(Map<String, Object?> row) => ArmaEntry(
    id: row['id'].toString(),
    name: row['name']?.toString() ?? '',
    category: row['category']?.toString() ?? '',
    livroId: row['livro_id']?.toString() ?? 't20_eja',
    price: _asDouble(row['price']),
    damage: row['damage']?.toString() ?? '',
    damageType: row['damage_type']?.toString() ?? '',
    critical: row['critical']?.toString() ?? '',
    range: row['range']?.toString(),
    weight: _asDouble(row['weight']),
    properties: _asList(row['properties']),
    description: row['description']?.toString() ?? '',
  );

  final String id;
  final String name;
  final String category;
  final String livroId;
  final double? price;
  final String damage;
  final String damageType;
  final String critical;
  final String? range;
  final double? weight;
  final List<dynamic> properties;
  final String description;
}

class ArmaduraEntry {
  const ArmaduraEntry({
    required this.id,
    required this.name,
    required this.category,
    required this.livroId,
    required this.price,
    required this.defenseBonus,
    required this.armorPenalty,
    required this.weight,
    required this.properties,
    required this.description,
  });

  factory ArmaduraEntry.fromRow(Map<String, Object?> row) => ArmaduraEntry(
    id: row['id'].toString(),
    name: row['name']?.toString() ?? '',
    category: row['category']?.toString() ?? '',
    livroId: row['livro_id']?.toString() ?? 't20_eja',
    price: _asDouble(row['price']),
    defenseBonus: _asInt(row['defense_bonus']) ?? 0,
    armorPenalty: _asInt(row['armor_penalty']) ?? 0,
    weight: _asDouble(row['weight']),
    properties: _asList(row['properties']),
    description: row['description']?.toString() ?? '',
  );

  final String id;
  final String name;
  final String category;
  final String livroId;
  final double? price;
  final int defenseBonus;
  final int armorPenalty;
  final double? weight;
  final List<dynamic> properties;
  final String description;
}

class EscudoEntry {
  const EscudoEntry({
    required this.id,
    required this.name,
    required this.livroId,
    required this.price,
    required this.defenseBonus,
    required this.armorPenalty,
    required this.weight,
    required this.properties,
    required this.description,
  });

  factory EscudoEntry.fromRow(Map<String, Object?> row) => EscudoEntry(
    id: row['id'].toString(),
    name: row['name']?.toString() ?? '',
    livroId: row['livro_id']?.toString() ?? 't20_eja',
    price: _asDouble(row['price']),
    defenseBonus: _asInt(row['defense_bonus']) ?? 0,
    armorPenalty: _asInt(row['armor_penalty']) ?? 0,
    weight: _asDouble(row['weight']),
    properties: _asList(row['properties']),
    description: row['description']?.toString() ?? '',
  );

  final String id;
  final String name;
  final String livroId;
  final double? price;
  final int defenseBonus;
  final int armorPenalty;
  final double? weight;
  final List<dynamic> properties;
  final String description;
}

class ItemEntry {
  const ItemEntry({
    required this.id,
    required this.name,
    required this.category,
    required this.livroId,
    required this.price,
    required this.weight,
    required this.description,
    required this.effects,
  });

  factory ItemEntry.fromRow(Map<String, Object?> row) => ItemEntry(
    id: row['id'].toString(),
    name: row['name']?.toString() ?? '',
    category: row['category']?.toString() ?? '',
    livroId: row['livro_id']?.toString() ?? 't20_eja',
    price: _asDouble(row['price']),
    weight: _asDouble(row['weight']),
    description: row['description']?.toString() ?? '',
    effects: _tryDecodeJson(row['effects']),
  );

  final String id;
  final String name;
  final String category;
  final String livroId;
  final double? price;
  final double? weight;
  final String description;
  final dynamic effects;
}

class AmeacaEntry {
  const AmeacaEntry({
    required this.id,
    required this.name,
    required this.nd,
    required this.tipo,
    required this.subtipo,
    required this.tamanho,
    required this.grupo,
    required this.livroId,
    required this.pv,
    required this.pm,
    required this.defesa,
    required this.atributos,
    required this.iniciativa,
    required this.deslocamento,
    required this.salvaguardas,
    required this.percepcao,
    required this.ataques,
    required this.poderesEspeciais,
    required this.imunidades,
    required this.resistencias,
    required this.vulnerabilidades,
    required this.reducaoDeDano,
    required this.pericias,
    required this.tesouro,
    required this.description,
  });

  factory AmeacaEntry.fromRow(Map<String, Object?> row) => AmeacaEntry(
    id: row['id'].toString(),
    name: row['name']?.toString() ?? '',
    nd: row['nd']?.toString() ?? '',
    tipo: row['tipo']?.toString() ?? '',
    subtipo: row['subtipo']?.toString(),
    tamanho: row['tamanho']?.toString() ?? '',
    grupo: row['grupo']?.toString(),
    livroId: row['livro_id']?.toString() ?? 't20_eja',
    pv: _asInt(row['pv']) ?? 0,
    pm: _asInt(row['pm']) ?? 0,
    defesa: _asInt(row['defesa']) ?? 10,
    atributos: {
      'for': _asInt(row['for']),
      'des': _asInt(row['des']),
      'con': _asInt(row['con']),
      'int': _asInt(row['int']),
      'sab': _asInt(row['sab']),
      'car': _asInt(row['car']),
    },
    iniciativa: _asInt(row['iniciativa']),
    deslocamento: _tryDecodeJson(row['deslocamento']),
    salvaguardas: _asMap(row['salvaguardas']),
    percepcao: _asInt(row['percepcao']),
    ataques: _asList(row['ataques']),
    poderesEspeciais: _asList(row['poderes_especiais']),
    imunidades: _asList(row['imunidades']),
    resistencias: _asList(row['resistencias']),
    vulnerabilidades: _asList(row['vulnerabilidades']),
    reducaoDeDano: _tryDecodeJson(row['reducao_de_dano']),
    pericias: _tryDecodeJson(row['pericias']),
    tesouro: row['tesouro']?.toString(),
    description: row['description']?.toString() ?? '',
  );

  final String id;
  final String name;
  final String nd;
  final String tipo;
  final String? subtipo;
  final String tamanho;
  final String? grupo;
  final String livroId;
  final int pv;
  final int pm;
  final int defesa;
  final Map<String, int?> atributos;
  final int? iniciativa;
  final dynamic deslocamento;
  final Map<String, dynamic> salvaguardas;
  final int? percepcao;
  final List<dynamic> ataques;
  final List<dynamic> poderesEspeciais;
  final List<dynamic> imunidades;
  final List<dynamic> resistencias;
  final List<dynamic> vulnerabilidades;
  final dynamic reducaoDeDano;
  final dynamic pericias;
  final String? tesouro;
  final String description;
}

class CondicaoEntry {
  const CondicaoEntry({
    required this.id,
    required this.name,
    required this.livroId,
    required this.description,
    required this.effects,
    required this.conditionType,
    required this.escalatesTo,
  });

  factory CondicaoEntry.fromRow(Map<String, Object?> row) => CondicaoEntry(
    id: row['id'].toString(),
    name: row['name']?.toString() ?? '',
    livroId: row['livro_id']?.toString() ?? 't20_eja',
    description: row['description']?.toString() ?? '',
    effects: _tryDecodeJson(row['effects']),
    conditionType: row['condition_type']?.toString(),
    escalatesTo: row['escalates_to']?.toString(),
  );

  final String id;
  final String name;
  final String livroId;
  final String description;
  final dynamic effects;
  final String? conditionType;
  final String? escalatesTo;
}

class RegraEntry {
  const RegraEntry({
    required this.id,
    required this.name,
    required this.livroId,
    required this.description,
    required this.data,
  });

  factory RegraEntry.fromRow(Map<String, Object?> row) => RegraEntry(
    id: row['id'].toString(),
    name: row['name']?.toString() ?? '',
    livroId: row['livro_id']?.toString() ?? 't20_eja',
    description: row['description']?.toString() ?? '',
    data: _tryDecodeJson(row['data']),
  );

  final String id;
  final String name;
  final String livroId;
  final String description;
  final dynamic data;
}

class TabelaEntry {
  const TabelaEntry({
    required this.id,
    required this.name,
    required this.livroId,
    required this.description,
    required this.headers,
    required this.rows,
    required this.dice,
  });

  factory TabelaEntry.fromRow(Map<String, Object?> row) => TabelaEntry(
    id: row['id'].toString(),
    name: row['name']?.toString() ?? '',
    livroId: row['livro_id']?.toString() ?? 't20_eja',
    description: row['description']?.toString() ?? '',
    headers: _asList(row['headers']),
    rows: _asList(row['rows']),
    dice: row['dice']?.toString(),
  );

  final String id;
  final String name;
  final String livroId;
  final String description;
  final List<dynamic> headers;
  final List<dynamic> rows;
  final String? dice;
}

class IndiceRemissivoEntry {
  const IndiceRemissivoEntry({
    required this.id,
    required this.livroId,
    required this.termo,
    required this.pagina,
    required this.tabela,
    required this.registroId,
  });

  factory IndiceRemissivoEntry.fromRow(Map<String, Object?> row) =>
      IndiceRemissivoEntry(
        id: row['id'].toString(),
        livroId: row['livro_id']?.toString() ?? 't20_eja',
        termo: row['termo']?.toString() ?? '',
        pagina: _asInt(row['pagina']),
        tabela: row['tabela']?.toString(),
        registroId: row['registro_id']?.toString(),
      );

  final String id;
  final String livroId;
  final String termo;
  final int? pagina;
  final String? tabela;
  final String? registroId;
}
