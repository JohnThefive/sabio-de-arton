import 'package:sqflite/sqflite.dart';

import 'models/compendium_models.dart';

/// Repositório único de leitura do Compêndio T20 (`tormenta20.sqlite3`).
///
/// Todas as consultas já filtram por [enabledBooks] (padrão `{'t20_eja'}`),
/// permitindo habilitar suplementos no futuro sem alterar o domínio nem a UI.
class CompendiumRepository {
  final Database _db;
  final Set<String> enabledBooks;

  CompendiumRepository(
    this._db, {
    this.enabledBooks = const {'t20_eja'},
  }) : assert(enabledBooks.isNotEmpty, 'Informe pelo menos um livro_id.');

  ({String clause, List<Object?> args}) _bookFilter() {
    final books = enabledBooks.toList(growable: false);
    final placeholders = List.filled(books.length, '?').join(', ');
    return (clause: 'livro_id IN ($placeholders)', args: books);
  }

  Future<List<Map<String, Object?>>> _queryByBooks(
    String table, {
    List<String> extraWhere = const [],
    List<Object?> extraArgs = const [],
    String? orderBy,
    int? limit,
  }) {
    final filter = _bookFilter();
    final whereParts = [filter.clause, ...extraWhere];
    final args = [...filter.args, ...extraArgs];
    return _db.query(
      table,
      where: whereParts.join(' AND '),
      whereArgs: args,
      orderBy: orderBy,
      limit: limit,
    );
  }

  Future<Map<String, Object?>?> _findById(String table, String id) async {
    final rows = await _queryByBooks(
      table,
      extraWhere: const ['id = ?'],
      extraArgs: [id],
      limit: 1,
    );
    return rows.isEmpty ? null : rows.first;
  }

  // --- RAÇAS ---

  Future<List<RacaEntry>> listarRacas() async {
    final rows = await _queryByBooks('racas', orderBy: 'name ASC');
    return rows.map(RacaEntry.fromRow).toList(growable: false);
  }

  Future<RacaEntry?> obterRaca(String id) async {
    final row = await _findById('racas', id);
    return row == null ? null : RacaEntry.fromRow(row);
  }

  // --- CLASSES ---

  Future<List<ClasseEntry>> listarClasses() async {
    final rows = await _queryByBooks('classes', orderBy: 'name ASC');
    return rows.map(ClasseEntry.fromRow).toList(growable: false);
  }

  Future<ClasseEntry?> obterClasse(String id) async {
    final row = await _findById('classes', id);
    return row == null ? null : ClasseEntry.fromRow(row);
  }

  // --- ORIGENS ---

  Future<List<OrigemEntry>> listarOrigens() async {
    final rows = await _queryByBooks('origens', orderBy: 'name ASC');
    return rows.map(OrigemEntry.fromRow).toList(growable: false);
  }

  Future<OrigemEntry?> obterOrigem(String id) async {
    final row = await _findById('origens', id);
    return row == null ? null : OrigemEntry.fromRow(row);
  }

  // --- DIVINDADES ---

  Future<List<DivindadeEntry>> listarDivindades() async {
    final rows = await _queryByBooks('divindades', orderBy: 'name ASC');
    return rows.map(DivindadeEntry.fromRow).toList(growable: false);
  }

  Future<DivindadeEntry?> obterDivindade(String id) async {
    final row = await _findById('divindades', id);
    return row == null ? null : DivindadeEntry.fromRow(row);
  }

  // --- PERÍCIAS ---

  Future<List<PericiaEntry>> listarPericias() async {
    final rows = await _queryByBooks('pericias', orderBy: 'name ASC');
    return rows.map(PericiaEntry.fromRow).toList(growable: false);
  }

  Future<PericiaEntry?> obterPericia(String id) async {
    final row = await _findById('pericias', id);
    return row == null ? null : PericiaEntry.fromRow(row);
  }

  // --- PODERES ---

  Future<List<PoderEntry>> listarPoderes({
    String? type,
    String? classId,
    String? originId,
    HookTier? hookTier,
    String? busca,
  }) async {
    final where = <String>[];
    final args = <Object?>[];

    if (type != null) {
      where.add('type = ?');
      args.add(type);
    }
    if (classId != null) {
      where.add('class_id = ?');
      args.add(classId);
    }
    if (originId != null) {
      where.add('origin_id = ?');
      args.add(originId);
    }
    if (hookTier != null) {
      final tierDb = switch (hookTier) {
        HookTier.declarative => 'declarative',
        HookTier.customHandler => 'custom_handler',
        HookTier.manualOnly => 'manual_only',
      };
      where.add('hook_tier = ?');
      args.add(tierDb);
    }
    if (busca != null && busca.trim().isNotEmpty) {
      where.add('name LIKE ?');
      args.add('%${busca.trim()}%');
    }

    final rows = await _queryByBooks(
      'poderes',
      extraWhere: where,
      extraArgs: args,
      orderBy: 'name ASC',
    );
    return rows.map(PoderEntry.fromRow).toList(growable: false);
  }

  Future<PoderEntry?> obterPoder(String id) async {
    final row = await _findById('poderes', id);
    return row == null ? null : PoderEntry.fromRow(row);
  }

  Future<List<PoderEntry>> listarPoderesPorIds(Iterable<String> ids) async {
    final uniqueIds = ids.toSet().toList(growable: false);
    if (uniqueIds.isEmpty) return const [];
    final placeholders = List.filled(uniqueIds.length, '?').join(', ');
    final rows = await _queryByBooks(
      'poderes',
      extraWhere: ['id IN ($placeholders)'],
      extraArgs: uniqueIds,
      orderBy: 'name ASC',
    );
    return rows.map(PoderEntry.fromRow).toList(growable: false);
  }

  // --- MAGIAS ---

  Future<List<MagiaEntry>> listarMagias({
    String? type,
    int? circle,
    String? school,
    String? busca,
  }) async {
    final where = <String>[];
    final args = <Object?>[];

    if (type != null) {
      where.add('type = ?');
      args.add(type);
    }
    if (circle != null) {
      where.add('circle = ?');
      args.add(circle.toString());
    }
    if (school != null) {
      where.add('school = ?');
      args.add(school);
    }
    if (busca != null && busca.trim().isNotEmpty) {
      where.add('name LIKE ?');
      args.add('%${busca.trim()}%');
    }

    final rows = await _queryByBooks(
      'magias',
      extraWhere: where,
      extraArgs: args,
      orderBy: 'circle ASC, name ASC',
    );
    return rows.map(MagiaEntry.fromRow).toList(growable: false);
  }

  Future<MagiaEntry?> obterMagia(String id) async {
    final row = await _findById('magias', id);
    return row == null ? null : MagiaEntry.fromRow(row);
  }

  // --- EQUIPAMENTOS ---

  Future<List<ArmaEntry>> listarArmas({String? category}) async {
    final rows = await _queryByBooks(
      'armas',
      extraWhere: category == null ? const [] : const ['category = ?'],
      extraArgs: category == null ? const [] : [category],
      orderBy: 'name ASC',
    );
    return rows.map(ArmaEntry.fromRow).toList(growable: false);
  }

  Future<List<ArmaduraEntry>> listarArmaduras({String? category}) async {
    final rows = await _queryByBooks(
      'armaduras',
      extraWhere: category == null ? const [] : const ['category = ?'],
      extraArgs: category == null ? const [] : [category],
      orderBy: 'defense_bonus ASC, name ASC',
    );
    return rows.map(ArmaduraEntry.fromRow).toList(growable: false);
  }

  Future<List<EscudoEntry>> listarEscudos() async {
    final rows = await _queryByBooks('escudos', orderBy: 'defense_bonus ASC');
    return rows.map(EscudoEntry.fromRow).toList(growable: false);
  }

  Future<List<ItemEntry>> listarItens({String? category}) async {
    final rows = await _queryByBooks(
      'itens',
      extraWhere: category == null ? const [] : const ['category = ?'],
      extraArgs: category == null ? const [] : [category],
      orderBy: 'name ASC',
    );
    return rows.map(ItemEntry.fromRow).toList(growable: false);
  }

  Future<List<MelhoriaEntry>> listarMelhorias() async {
    final rows = await _queryByBooks('melhorias', orderBy: 'name ASC');
    return rows.map(MelhoriaEntry.fromRow).toList(growable: false);
  }

  Future<List<EncantamentoEntry>> listarEncantamentos({String? categoria}) async {
    final rows = await _queryByBooks(
      'encantamentos',
      extraWhere: categoria == null ? const [] : const ['categoria = ?'],
      extraArgs: categoria == null ? const [] : [categoria],
      orderBy: 'name ASC',
    );
    return rows.map(EncantamentoEntry.fromRow).toList(growable: false);
  }

  // --- ARENA & BESTIÁRIO ---

  Future<List<AmeacaEntry>> listarAmeacas({
    double? ndMin,
    double? ndMax,
    String? grupo,
    String? busca,
  }) async {
    final where = <String>[];
    final args = <Object?>[];

    if (ndMin != null) {
      where.add('nd >= ?');
      args.add(ndMin);
    }
    if (ndMax != null) {
      where.add('nd <= ?');
      args.add(ndMax);
    }
    if (grupo != null && grupo.trim().isNotEmpty) {
      where.add('grupo = ?');
      args.add(grupo.trim());
    }
    if (busca != null && busca.trim().isNotEmpty) {
      where.add('name LIKE ?');
      args.add('%${busca.trim()}%');
    }

    final rows = await _queryByBooks(
      'ameacas',
      extraWhere: where,
      extraArgs: args,
      orderBy: 'nd ASC, name ASC',
    );
    return rows.map(AmeacaEntry.fromRow).toList(growable: false);
  }

  Future<AmeacaEntry?> obterAmeaca(String id) async {
    final row = await _findById('ameacas', id);
    return row == null ? null : AmeacaEntry.fromRow(row);
  }

  Future<List<CondicaoEntry>> listarCondicoes() async {
    final rows = await _queryByBooks('condicoes', orderBy: 'name ASC');
    return rows.map(CondicaoEntry.fromRow).toList(growable: false);
  }

  Future<CondicaoEntry?> obterCondicao(String id) async {
    final row = await _findById('condicoes', id);
    return row == null ? null : CondicaoEntry.fromRow(row);
  }

  // --- MODO MESTRE (ESCUDO, TABELAS, ÍNDICE REMISSIVO) ---

  Future<List<RegraEntry>> listarRegras({String? busca}) async {
    final rows = await _queryByBooks(
      'regras',
      extraWhere:
          (busca != null && busca.trim().isNotEmpty) ? const ['name LIKE ?'] : const [],
      extraArgs:
          (busca != null && busca.trim().isNotEmpty) ? ['%${busca.trim()}%'] : const [],
      orderBy: 'name ASC',
    );
    return rows.map(RegraEntry.fromRow).toList(growable: false);
  }

  Future<List<TabelaEntry>> listarTabelas() async {
    final rows = await _queryByBooks('tabelas', orderBy: 'name ASC');
    return rows.map(TabelaEntry.fromRow).toList(growable: false);
  }

  Future<List<IndiceRemissivoEntry>> buscarIndiceRemissivo(
    String termo, {
    int limit = 50,
  }) async {
    final q = termo.trim();
    if (q.isEmpty) return const [];
    final rows = await _queryByBooks(
      'indice_remissivo',
      extraWhere: const ['termo LIKE ?'],
      extraArgs: ['%$q%'],
      orderBy: 'termo ASC, pagina ASC',
      limit: limit,
    );
    return rows.map(IndiceRemissivoEntry.fromRow).toList(growable: false);
  }
}
