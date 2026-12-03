import 'json_parse_helpers.dart';

class DivindadeEntry {
  final String id;
  final String name;
  final String title;
  final String description;
  final List<String> beliefsObjectives;
  final String? holySymbol;
  final String energy;
  final String? preferredWeapon;
  final Map<String, dynamic> devotees;
  final List<String> grantedPowers;
  final String obligationsRestrictions;
  final String rank;
  final String livroId;

  const DivindadeEntry({
    required this.id,
    required this.name,
    required this.title,
    required this.description,
    required this.beliefsObjectives,
    this.holySymbol,
    required this.energy,
    this.preferredWeapon,
    required this.devotees,
    required this.grantedPowers,
    required this.obligationsRestrictions,
    required this.rank,
    required this.livroId,
  });

  factory DivindadeEntry.fromRow(Map<String, Object?> row) {
    return DivindadeEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      title: (row['title'] as String?) ?? '',
      description: (row['description'] as String?) ?? '',
      beliefsObjectives: JsonParseHelpers.decodeStringList(
        row['beliefs_objectives'],
      ),
      holySymbol: row['holy_symbol'] as String?,
      energy: (row['energy'] as String?) ?? 'qualquer',
      preferredWeapon: row['preferred_weapon'] as String?,
      devotees: JsonParseHelpers.decodeMap(row['devotees']),
      grantedPowers: JsonParseHelpers.decodeStringList(row['granted_powers']),
      obligationsRestrictions:
          (row['obligations_restrictions'] as String?) ?? '',
      rank: (row['rank'] as String?) ?? 'maior',
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}
