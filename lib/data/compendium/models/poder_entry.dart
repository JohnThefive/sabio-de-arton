import 'json_parse_helpers.dart';

/// Camada de automação do poder conforme a arquitetura de 3 camadas.
enum HookTier {
  declarative,
  customHandler,
  manualOnly;

  static HookTier fromDb(String? raw) {
    switch (raw) {
      case 'declarative':
        return HookTier.declarative;
      case 'custom_handler':
        return HookTier.customHandler;
      default:
        return HookTier.manualOnly;
    }
  }
}

/// Representa um Hook canônico compilado pelo `tool/prepare_t20_db.py`.
class PoderHook {
  final String hook;
  final Map<String, dynamic> data;

  const PoderHook({required this.hook, required this.data});

  factory PoderHook.fromJson(Map<String, dynamic> json) {
    return PoderHook(
      hook: (json['hook'] as String?) ?? 'manual_only',
      data: Map<String, dynamic>.unmodifiable(json),
    );
  }

  String? get handler => data['handler'] as String?;
  String? get target => data['target'] as String?;
  int? get pmCost => JsonParseHelpers.toInt(data['pmCost']);
  int? get intValue => JsonParseHelpers.toInt(data['value']);
}

class PoderEntry {
  final String id;
  final String name;
  final String type;
  final String description;
  final List<dynamic> effects;
  final List<dynamic> costs;
  final List<dynamic> prerequisites;
  final String? originId;
  final String? classId;
  final List<String> deities;
  final HookTier hookTier;
  final List<PoderHook> hooks;
  final String livroId;

  const PoderEntry({
    required this.id,
    required this.name,
    required this.type,
    required this.description,
    required this.effects,
    required this.costs,
    required this.prerequisites,
    this.originId,
    this.classId,
    required this.deities,
    required this.hookTier,
    required this.hooks,
    required this.livroId,
  });

  factory PoderEntry.fromRow(Map<String, Object?> row) {
    final rawHooks = JsonParseHelpers.decodeMapList(row['hooks']);
    return PoderEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      type: row['type'] as String,
      description: (row['description'] as String?) ?? '',
      effects: JsonParseHelpers.decodeList(row['effects']),
      costs: JsonParseHelpers.decodeList(row['costs']),
      prerequisites: JsonParseHelpers.decodeList(row['prerequisites']),
      originId: row['origin_id'] as String?,
      classId: row['class_id'] as String?,
      deities: JsonParseHelpers.decodeStringList(row['deities']),
      hookTier: HookTier.fromDb(row['hook_tier'] as String?),
      hooks: rawHooks.map(PoderHook.fromJson).toList(growable: false),
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}
