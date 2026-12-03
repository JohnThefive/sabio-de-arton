import 'json_parse_helpers.dart';

class PericiaEntry {
  final String id;
  final String name;
  final String atributo;
  final bool trainedOnly;
  final bool armorPenalty;
  final bool resistanceSkill;
  final String description;
  final List<dynamic> uses;
  final String livroId;

  const PericiaEntry({
    required this.id,
    required this.name,
    required this.atributo,
    required this.trainedOnly,
    required this.armorPenalty,
    required this.resistanceSkill,
    required this.description,
    required this.uses,
    required this.livroId,
  });

  factory PericiaEntry.fromRow(Map<String, Object?> row) {
    return PericiaEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      atributo: (row['atributo'] as String?) ?? 'FOR',
      trainedOnly: JsonParseHelpers.toBool(row['trained_only']),
      armorPenalty: JsonParseHelpers.toBool(row['armor_penalty']),
      resistanceSkill: JsonParseHelpers.toBool(row['resistance_skill']),
      description: (row['description'] as String?) ?? '',
      uses: JsonParseHelpers.decodeList(row['uses']),
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}
