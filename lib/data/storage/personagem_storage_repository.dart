import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../core/rules/models/personagem_ficha.dart';

/// Repositório local offline-first para salvar e carregar [PersonagemFicha] em JSON.
///
/// Usa gravação atômica (`.tmp` -> `rename`) para evitar corrupção de arquivos
/// caso o app feche no meio do salvamento.
class PersonagemStorageRepository {
  final Directory? _overrideDirectory;
  Directory? _cachedDir;

  PersonagemStorageRepository({Directory? directory})
      : _overrideDirectory = directory;

  Future<Directory> _resolveDir() async {
    if (_overrideDirectory != null) {
      if (!await _overrideDirectory.exists()) {
        await _overrideDirectory.create(recursive: true);
      }
      return _overrideDirectory;
    }
    if (_cachedDir != null) return _cachedDir!;
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory(p.join(docs.path, 'personagens'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    _cachedDir = dir;
    return dir;
  }

  File _fileForId(Directory dir, String id) =>
      File(p.join(dir.path, 'personagem_$id.json'));

  Future<void> salvar(PersonagemFicha ficha) async {
    final dir = await _resolveDir();
    final destino = _fileForId(dir, ficha.id);
    final tmp = File('${destino.path}.tmp');
    final payload = const JsonEncoder.withIndent('  ').convert(ficha.toJson());
    await tmp.writeAsString(payload, flush: true);
    await tmp.rename(destino.path);
  }

  Future<List<PersonagemFicha>> listarTodos() async {
    final dir = await _resolveDir();
    final entries = await dir.list().toList();
    final files = entries.whereType<File>().where(
      (f) => p.basename(f.path).startsWith('personagem_') && f.path.endsWith('.json'),
    );

    final fichas = <PersonagemFicha>[];
    for (final file in files) {
      try {
        final raw = await file.readAsString();
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          fichas.add(
            PersonagemFicha.fromJson(Map<String, dynamic>.from(decoded)),
          );
        }
      } catch (_) {
        // Isola arquivo corrompido sem travar a listagem das demais fichas.
        try {
          final quarantined = File('${file.path}.corrompido');
          if (await quarantined.exists()) {
            await quarantined.delete();
          }
          await file.rename(quarantined.path);
        } catch (_) {}
      }
    }

    fichas.sort((a, b) => a.nome.toLowerCase().compareTo(b.nome.toLowerCase()));
    return fichas;
  }

  Future<PersonagemFicha?> obterPorId(String id) async {
    final dir = await _resolveDir();
    final file = _fileForId(dir, id);
    if (!await file.exists()) return null;
    try {
      final raw = await file.readAsString();
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return PersonagemFicha.fromJson(Map<String, dynamic>.from(decoded));
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  Future<void> excluir(String id) async {
    final dir = await _resolveDir();
    final file = _fileForId(dir, id);
    if (await file.exists()) {
      await file.delete();
    }
  }

  String exportarJson(PersonagemFicha ficha) =>
      const JsonEncoder.withIndent('  ').convert(ficha.toJson());

  /// Copia a foto escolhida na galeria para `<dir>/fotos/<id><ext>`.
  Future<String> salvarFoto(String personagemId, String origemPath) async {
    final dir = await _resolveDir();
    final fotosDir = Directory(p.join(dir.path, 'fotos'));
    if (!await fotosDir.exists()) {
      await fotosDir.create(recursive: true);
    }
    final ext = p.extension(origemPath).isEmpty ? '.jpg' : p.extension(origemPath);
    final destino = File(p.join(fotosDir.path, '$personagemId$ext'));
    await File(origemPath).copy(destino.path);
    return destino.path;
  }
}
