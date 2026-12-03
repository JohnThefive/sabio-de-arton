import 'json_parse_helpers.dart';

class OrigemEntry {
  final String id;
  final String name;
  final String description;
  final List<dynamic> items;
  final List<String> benefitSkills;
  final List<String> benefitPowers;
  final String? uniquePowerId;
  final String? specialBenefit;
  final String livroId;

  const OrigemEntry({
    required this.id,
    required this.name,
    required this.description,
    required this.items,
    required this.benefitSkills,
    required this.benefitPowers,
    this.uniquePowerId,
    this.specialBenefit,
    required this.livroId,
  });

  factory OrigemEntry.fromRow(Map<String, Object?> row) {
    final benefits = JsonParseHelpers.decodeMap(row['benefits']);
    return OrigemEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      description: (row['description'] as String?) ?? '',
      items: JsonParseHelpers.decodeList(row['items']),
      benefitSkills: JsonParseHelpers.decodeStringList(benefits['skills']),
      benefitPowers: JsonParseHelpers.decodeStringList(benefits['powers']),
      uniquePowerId: row['unique_power'] as String?,
      specialBenefit: benefits['special'] as String?,
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}
