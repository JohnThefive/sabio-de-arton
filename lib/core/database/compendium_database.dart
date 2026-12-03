import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Gerencia a abertura do banco SQLite somente leitura do Compêndio T20.
///
/// - Em produção (Android): copia `assets/db/tormenta20.sqlite3` para o
///   diretório interno de bancos do app com sufixo de versão e abre `readOnly`.
/// - Em testes (Linux/CI): use [openFile] com `sqflite_common_ffi` apontando
///   diretamente para `assets/db/tormenta20.sqlite3`.
class CompendiumDatabase {
  CompendiumDatabase._();

  static const int compendiumVersion = 1;
  static const String assetPath = 'assets/db/tormenta20.sqlite3';

  static String get _localFileName => 'tormenta20_v$compendiumVersion.sqlite3';

  /// Abre o banco embarcado nos assets (Android/iOS), copiando na primeira
  /// execução ou quando [compendiumVersion] for incrementada.
  static Future<Database> openFromAsset({
    AssetBundle? bundle,
    String? databasesDir,
  }) async {
    final dbDir = databasesDir ?? await getDatabasesPath();
    final targetPath = p.join(dbDir, _localFileName);
    final targetFile = File(targetPath);

    if (!await targetFile.exists()) {
      await Directory(dbDir).create(recursive: true);
      final assetBundle = bundle ?? rootBundle;
      final byteData = await assetBundle.load(assetPath);
      final bytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );

      final tmpFile = File('$targetPath.tmp');
      await tmpFile.writeAsBytes(bytes, flush: true);
      await tmpFile.rename(targetPath);

      await _cleanupOlderVersions(Directory(dbDir), _localFileName);
    }

    return openDatabase(targetPath, readOnly: true);
  }

  /// Abre um arquivo `.sqlite3` diretamente pelo caminho em disco (ideal para testes).
  static Future<Database> openFile(String filePath) async {
    final file = File(filePath).absolute;
    if (!await file.exists()) {
      throw FileSystemException(
        'Arquivo do compêndio SQLite não encontrado.',
        file.path,
      );
    }
    return openDatabase(file.path, readOnly: true);
  }

  static Future<void> _cleanupOlderVersions(
    Directory dir,
    String currentFileName,
  ) async {
    try {
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        if (name.startsWith('tormenta20_v') &&
            name.endsWith('.sqlite3') &&
            name != currentFileName) {
          await entity.delete();
        }
      }
    } catch (_) {
      // Falha na limpeza de versão antiga não deve impedir abertura do banco.
    }
  }
}
