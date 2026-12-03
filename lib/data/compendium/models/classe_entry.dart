import 'json_parse_helpers.dart';

class ClasseEntry {
  final String id;
  final String name;
  final int initialHp;
  final int hpPerLevel;
  final int pmPerLevel;
  final Map<String, dynamic> skills;
  final Map<String, dynamic> proficiencies;
  final List<String> abilities;
  final List<String> powers;
  final List<Map<String, dynamic>> progression;
  final Map<String, dynamic>? spellcasting;
  final String livroId;

  const ClasseEntry({
    required this.id,
    required this.name,
    required this.initialHp,
    required this.hpPerLevel,
    required this.pmPerLevel,
    required this.skills,
    required this.proficiencies,
    required this.abilities,
    required this.powers,
    required this.progression,
    this.spellcasting,
    required this.livroId,
  });

  static const Set<String> _coreSpellcasterClassIds = {
    'arcanista',
    'bardo',
    'clerigo',
    'druida',
  };

  bool get isSpellcaster =>
      (spellcasting != null && spellcasting!.isNotEmpty) ||
      abilities.contains('magias') ||
      _coreSpellcasterClassIds.contains(id);

  factory ClasseEntry.fromRow(Map<String, Object?> row) {
    final hp = JsonParseHelpers.decodeMap(row['hit_points']);
    final pm = JsonParseHelpers.decodeMap(row['mana_points']);
    final spell = JsonParseHelpers.decodeMap(row['spellcasting']);

    return ClasseEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      initialHp: JsonParseHelpers.toInt(hp['initial']) ?? 0,
      hpPerLevel: JsonParseHelpers.toInt(hp['per_level']) ?? 0,
      pmPerLevel: JsonParseHelpers.toInt(pm['per_level']) ?? 0,
      skills: JsonParseHelpers.decodeMap(row['skills']),
      proficiencies: JsonParseHelpers.decodeMap(row['proficiencies']),
      abilities: JsonParseHelpers.decodeStringList(row['abilities']),
      powers: JsonParseHelpers.decodeStringList(row['powers']),
      progression: JsonParseHelpers.decodeMapList(row['progression']),
      spellcasting: spell.isEmpty ? null : spell,
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}
