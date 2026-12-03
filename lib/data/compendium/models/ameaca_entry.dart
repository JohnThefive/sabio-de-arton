import 'json_parse_helpers.dart';

class AmeacaEntry {
  final String id;
  final String name;
  final double nd;
  final String? tipo;
  final String? subtipo;
  final String tamanho;
  final String grupo;
  final int? pv;
  final int? pm;
  final int? defesa;
  final int? forca;
  final int? destreza;
  final int? constituicao;
  final int? inteligencia;
  final int? sabedoria;
  final int? carisma;
  final int? iniciativa;
  final int? percepcao;
  final Map<String, dynamic> deslocamento;
  final Map<String, int> salvaguardas;
  final List<String> visao;
  final List<Map<String, dynamic>> ataques;
  final List<Map<String, dynamic>> poderesEspeciais;
  final List<String> imunidades;
  final Map<String, int> resistencias;
  final List<String> vulnerabilidades;
  final Object? reducaoDeDano;
  final Object? curaAcelerada;
  final int? resistenciaAMagia;
  final Map<String, int> pericias;
  final List<String> equipamento;
  final String? tesouro;
  final String description;
  final String livroId;

  const AmeacaEntry({
    required this.id,
    required this.name,
    required this.nd,
    this.tipo,
    this.subtipo,
    required this.tamanho,
    required this.grupo,
    this.pv,
    this.pm,
    this.defesa,
    this.forca,
    this.destreza,
    this.constituicao,
    this.inteligencia,
    this.sabedoria,
    this.carisma,
    this.iniciativa,
    this.percepcao,
    required this.deslocamento,
    required this.salvaguardas,
    required this.visao,
    required this.ataques,
    required this.poderesEspeciais,
    required this.imunidades,
    required this.resistencias,
    required this.vulnerabilidades,
    this.reducaoDeDano,
    this.curaAcelerada,
    this.resistenciaAMagia,
    required this.pericias,
    required this.equipamento,
    this.tesouro,
    required this.description,
    required this.livroId,
  });

  factory AmeacaEntry.fromRow(Map<String, Object?> row) {
    return AmeacaEntry(
      id: row['id'] as String,
      name: row['name'] as String,
      nd: JsonParseHelpers.toDouble(row['nd']) ?? 0.0,
      tipo: row['tipo'] as String?,
      subtipo: row['subtipo'] as String?,
      tamanho: (row['tamanho'] as String?) ?? 'médio',
      grupo: (row['grupo'] as String?) ?? '',
      pv: JsonParseHelpers.toInt(row['pv']),
      pm: JsonParseHelpers.toInt(row['pm']),
      defesa: JsonParseHelpers.toInt(row['defesa']),
      forca: JsonParseHelpers.toInt(row['for']),
      destreza: JsonParseHelpers.toInt(row['des']),
      constituicao: JsonParseHelpers.toInt(row['con']),
      inteligencia: JsonParseHelpers.toInt(row['int']),
      sabedoria: JsonParseHelpers.toInt(row['sab']),
      carisma: JsonParseHelpers.toInt(row['car']),
      iniciativa: JsonParseHelpers.toInt(row['iniciativa']),
      percepcao: JsonParseHelpers.toInt(row['percepcao']),
      deslocamento: JsonParseHelpers.decodeMap(row['deslocamento']),
      salvaguardas: JsonParseHelpers.decodeIntMap(row['salvaguardas']),
      visao: JsonParseHelpers.decodeStringList(row['visao']),
      ataques: JsonParseHelpers.decodeMapList(row['ataques']),
      poderesEspeciais: JsonParseHelpers.decodeMapList(
        row['poderes_especiais'],
      ),
      imunidades: JsonParseHelpers.decodeStringList(row['imunidades']),
      resistencias: JsonParseHelpers.decodeIntMap(row['resistencias']),
      vulnerabilidades: JsonParseHelpers.decodeStringList(
        row['vulnerabilidades'],
      ),
      reducaoDeDano: row['reducao_de_dano'],
      curaAcelerada: row['cura_acelerada'],
      resistenciaAMagia: JsonParseHelpers.toInt(row['resistencia_a_magia']),
      pericias: JsonParseHelpers.decodeIntMap(row['pericias']),
      equipamento: JsonParseHelpers.decodeStringList(row['equipamento']),
      tesouro: row['tesouro'] as String?,
      description: (row['description'] as String?) ?? '',
      livroId: (row['livro_id'] as String?) ?? 't20_eja',
    );
  }
}
