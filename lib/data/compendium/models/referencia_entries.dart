import 'json_parse_helpers.dart';

class RegraEntry {
  final String id;
  final String name;
  final String description;
  final Map<String, dynamic> data;
  final String livroId;

  const RegraEntry({
    required this.id,
    required this.name,
    required this.description,
    required this.data,
    required this.livroId,
  });

  factory RegraEntry.fromRow(Map<String, Object?> row) {
    return RegraEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      description: (row['description'] as String?) ?? '',
      data: JsonParseHelpers.decodeMap(row['data']),
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}

class TabelaEntry {
  final String id;
  final String name;
  final String description;
  final List<String> headers;
  final List<dynamic> rows;
  final String? dice;
  final String livroId;

  const TabelaEntry({
    required this.id,
    required this.name,
    required this.description,
    required this.headers,
    required this.rows,
    this.dice,
    required this.livroId,
  });

  bool get isRollable => dice != null && dice!.trim().isNotEmpty;

  factory TabelaEntry.fromRow(Map<String, Object?> row) {
    return TabelaEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      description: (row['description'] as String?) ?? '',
      headers: JsonParseHelpers.decodeStringList(row['headers']),
      rows: JsonParseHelpers.decodeList(row['rows']),
      dice: row['dice'] as String?,
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}

class IndiceRemissivoEntry {
  final int id;
  final String livroId;
  final String termo;
  final int pagina;
  final String? tabela;
  final String? registroId;

  const IndiceRemissivoEntry({
    required this.id,
    required this.livroId,
    required this.termo,
    required this.pagina,
    this.tabela,
    this.registroId,
  });

  factory IndiceRemissivoEntry.fromRow(Map<String, Object?> row) {
    return IndiceRemissivoEntry(
      id: JsonParseHelpers.toInt(row['id']) ?? 0,
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
      termo: row['termo'] as String,
      pagina: JsonParseHelpers.toInt(row['pagina']) ?? 0,
      tabela: row['tabela'] as String?,
      registroId: row['registro_id'] as String?,
    );
  }
}
