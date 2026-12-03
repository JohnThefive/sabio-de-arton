import 'json_parse_helpers.dart';

class CondicaoEntry {
  final String id;
  final String name;
  final String description;
  final List<String> effects;
  final String? conditionType;
  final String? escalatesTo;
  final String livroId;

  const CondicaoEntry({
    required this.id,
    required this.name,
    required this.description,
    required this.effects,
    this.conditionType,
    this.escalatesTo,
    required this.livroId,
  });

  factory CondicaoEntry.fromRow(Map<String, Object?> row) {
    return CondicaoEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      description: (row['description'] as String?) ?? '',
      effects: JsonParseHelpers.decodeStringList(row['effects']),
      conditionType: row['condition_type'] as String?,
      escalatesTo: row['escalates_to'] as String?,
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}
