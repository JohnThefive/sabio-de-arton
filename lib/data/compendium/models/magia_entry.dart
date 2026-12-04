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

  String get escolaFormatada => switch (school.toLowerCase()) {
        'abjur' => 'Abjuração',
        'adiv' => 'Adivinhação',
        'conv' => 'Convocação',
        'encan' => 'Encantamento',
        'evoc' => 'Evocação',
        'ilus' => 'Ilusão',
        'necro' => 'Necromancia',
        'trans' => 'Transmutação',
        _ => school,
      };

  String get tipoFormatado => switch (type.toLowerCase()) {
        'arcana' => 'Arcana',
        'divina' => 'Divina',
        'universal' => 'Universal',
        _ => type,
      };

  String get execucaoFormatada => switch (execution.toLowerCase()) {
        'reacao' => 'reação',
        'duas_rodadas' || '2_rodadas' => '2 rodadas',
        '10_minutos' => '10 minutos',
        _ => execution.replaceAll('_', ' '),
      };

  String get alcanceFormatado => switch (range.toLowerCase()) {
        'curto_6m_9q' || 'pcurto_6m_9q' => 'curto (9m)',
        'medio_30m_20q' || 'medio_30m_20qo' => 'médio (30m)',
        'longo_90m_60q' => 'longo (90m)',
        'veja_texto' => 'veja texto',
        'ilimitado_veja_texto' => 'ilimitado (veja texto)',
        _ => range.replaceAll('_', ' '),
      };

  String get duracaoFormatada => switch (duration.toLowerCase()) {
        'cenar' => 'cena',
        'cena(desc)' || 'cena_descarregar' => 'cena (descarregar)',
        'instantânear' => 'instantânea',
        'ustentada' => 'sustentada',
        'varia_de_acordo_com_texto' || 'veja_texto' => 'veja texto',
        '4_dias_12_horas' => '4 dias e 12 horas',
        '1_semana_ou_descarregar' => '1 semana ou descarregar',
        'cena_ou_ate_chegar_ao_solo' => 'cena ou até chegar ao solo',
        'permanente_descarregar' => 'permanente (descarregar)',
        _ => duration.replaceAll('_', ' '),
      };

  static String formatarAprimoramento(Map<String, dynamic> enh) {
    final rawCost = enh['cost'];
    final desc = (enh['description'] ?? '').toString().trim();
    final costInt = rawCost is num
        ? rawCost.toInt()
        : int.tryParse(rawCost?.toString().trim() ?? '');
    if (costInt == 0) {
      return 'Truque: $desc';
    }
    final custoTexto = (rawCost ?? '').toString().trim();
    if (custoTexto.isEmpty) return desc;
    return '+$custoTexto PM: $desc';
  }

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
