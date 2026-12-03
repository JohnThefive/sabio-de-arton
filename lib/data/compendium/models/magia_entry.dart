import 'json_parse_helpers.dart';

class MagiaEntry {
  final String id;
  final String name;
  final String type;
  final String circle;
  final String school;
  final String execution;
  final String? executionDetails;
  final String range;
  final String duration;
  final String? durationDetails;
  final String? counterspell;
  final String description;
  final int? targetAmount;
  final bool targetUpTo;
  final String? targetType;
  final String? areaEffect;
  final String? resistenceEffect;
  final String? resistenceSkill;
  final List<Map<String, dynamic>> enhancements;
  final List<Map<String, dynamic>> effects;
  final String livroId;

  const MagiaEntry({
    required this.id,
    required this.name,
    required this.type,
    required this.circle,
    required this.school,
    required this.execution,
    this.executionDetails,
    required this.range,
    required this.duration,
    this.durationDetails,
    this.counterspell,
    required this.description,
    this.targetAmount,
    required this.targetUpTo,
    this.targetType,
    this.areaEffect,
    this.resistenceEffect,
    this.resistenceSkill,
    required this.enhancements,
    required this.effects,
    required this.livroId,
  });

  int get circleNumber => int.tryParse(circle) ?? 1;

  factory MagiaEntry.fromRow(Map<String, Object?> row) {
    return MagiaEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      type: row['type'] as String,
      circle: row['circle'].toString(),
      school: row['school'] as String,
      execution: row['execution'] as String,
      executionDetails: row['execution_details'] as String?,
      range: row['range'] as String,
      duration: row['duration'] as String,
      durationDetails: row['duration_details'] as String?,
      counterspell: row['counterspell'] as String?,
      description: (row['description'] as String?) ?? '',
      targetAmount: JsonParseHelpers.toInt(row['target_amount']),
      targetUpTo: JsonParseHelpers.toBool(row['target_up_to']),
      targetType: row['target_type'] as String?,
      areaEffect: row['area_effect'] as String?,
      resistenceEffect: row['resistence_effect'] as String?,
      resistenceSkill: row['resistence_skill'] as String?,
      enhancements: JsonParseHelpers.decodeMapList(row['enhancements']),
      effects: JsonParseHelpers.decodeMapList(row['effects']),
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}
