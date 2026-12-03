import 'json_parse_helpers.dart';

class RacaEntry {
  final String id;
  final String name;
  final String description;
  final String size;
  final int movement;
  final String vision;
  final int? visionRange;
  final Map<String, int> attributeBonuses;
  final Map<String, dynamic>? chosenAttributeBonus;
  final List<dynamic> skillBonuses;
  final List<String> racialAbilities;
  final int chosenAbilitiesAmount;
  final List<String> availableChosenAbilities;
  final String livroId;

  const RacaEntry({
    required this.id,
    required this.name,
    required this.description,
    required this.size,
    required this.movement,
    required this.vision,
    this.visionRange,
    required this.attributeBonuses,
    this.chosenAttributeBonus,
    required this.skillBonuses,
    required this.racialAbilities,
    required this.chosenAbilitiesAmount,
    required this.availableChosenAbilities,
    required this.livroId,
  });

  factory RacaEntry.fromRow(Map<String, Object?> row) {
    final chosenAttr = JsonParseHelpers.decodeMap(row['chosen_attribute_bonus']);
    return RacaEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      description: (row['description'] as String?) ?? '',
      size: (row['size'] as String?) ?? 'médio',
      movement: JsonParseHelpers.toInt(row['movement']) ?? 9,
      vision: (row['vision'] as String?) ?? 'normal',
      visionRange: JsonParseHelpers.toInt(row['vision_range']),
      attributeBonuses: JsonParseHelpers.decodeIntMap(row['attribute_bonuses']),
      chosenAttributeBonus: chosenAttr.isEmpty ? null : chosenAttr,
      skillBonuses: JsonParseHelpers.decodeList(row['skill_bonuses']),
      racialAbilities: JsonParseHelpers.decodeStringList(row['racial_abilities']),
      chosenAbilitiesAmount:
          JsonParseHelpers.toInt(row['chosen_abilities_amount']) ?? 0,
      availableChosenAbilities: JsonParseHelpers.decodeStringList(
        row['available_chosen_abilities'],
      ),
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}
