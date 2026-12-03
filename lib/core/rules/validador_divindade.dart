import '../../data/compendium/models/divindade_entry.dart';

/// Validação de devoção a divindades conforme Tormenta20 Edição Jogo do Ano.
class ValidadorDivindade {
  static const Set<String> _deusesPaladino = {
    'azgher',
    'khalmyr',
    'lena',
    'lin_wu',
    'marah',
    'tanna_toh',
    'thyatis',
    'valkaria',
  };

  static const Set<String> _deusesDruida = {
    'allihanna',
    'megalokk',
    'oceano',
    'tenebra',
  };

  static const Set<String> _classesDevotoFiel = {
    'clerigo',
    'druida',
    'paladino',
  };

  static const Map<String, Set<String>> _racaAliases = {
    'aggelus': {'aggelus', 'suraggel'},
    'sulfure': {'sulfure', 'suraggel'},
    'anao': {'anao', 'anoes'},
    'dahllan': {'dahllan'},
    'elfo': {'elfo', 'elfos'},
    'goblin': {'goblin', 'goblins', 'duyshidakk'},
    'golem': {'golem', 'golens'},
    'humano': {'humano', 'humanos'},
    'hynne': {'hynne', 'hynnes'},
    'kliren': {'kliren'},
    'lefou': {'lefou'},
    'medusa': {'medusa', 'medusas'},
    'minotauro': {'minotauro', 'minotauros'},
    'osteon': {'osteon', 'osteons'},
    'qareen': {'qareen', 'qareens'},
    'sereia_tritao': {'sereia', 'sereias', 'tritao', 'tritoes', 'sereia_tritao'},
    'silfide': {'silfide', 'silfides'},
    'trog': {'trog', 'trogs'},
  };

  static const Map<String, Set<String>> _classeAliases = {
    'arcanista': {'arcanista', 'arcanistas'},
    'barbaro': {'barbaro', 'barbaros'},
    'bardo': {'bardo', 'bardos'},
    'bucaneiro': {'bucaneiro', 'bucaneiros'},
    'cacador': {'cacador', 'cacadores'},
    'cavaleiro': {'cavaleiro', 'cavaleiros'},
    'clerigo': {'clerigo', 'clerigos'},
    'druida': {'druida', 'druidas'},
    'guerreiro': {'guerreiro', 'guerreiros'},
    'inventor': {'inventor', 'inventores'},
    'ladino': {'ladino', 'ladinos'},
    'lutador': {'lutador', 'lutadores'},
    'nobre': {'nobre', 'nobres'},
    'paladino': {'paladino', 'paladinos'},
  };

  /// Clérigo, Druida e Paladino precisam escolher uma divindade no Modo Estrito.
  static bool devocaoObrigatoria(String? classeId, {required bool modoEstrito}) {
    if (!modoEstrito || classeId == null) return false;
    return _classesDevotoFiel.contains(classeId);
  }

  /// Devoto Fiel (Clérigo, Druida, Paladino) recebe 2 poderes concedidos; demais recebem 1.
  static int limitePoderesConcedidos(String? classeId) {
    if (classeId != null && _classesDevotoFiel.contains(classeId)) return 2;
    return 1;
  }

  /// Retorna `null` se a combinação é permitida, ou o motivo detalhado da restrição no Modo Estrito.
  static String? motivoBloqueio({
    required DivindadeEntry divindade,
    required String? racaId,
    required String? classeId,
    required bool modoEstrito,
  }) {
    if (!modoEstrito) return null;

    if (classeId == 'paladino' && !_deusesPaladino.contains(divindade.id)) {
      return 'Paladinos só podem ser devotos de Azgher, Khalmyr, Lena, Lin-Wu, Marah, Tanna-Toh, Thyatis ou Valkaria.';
    }
    if (classeId == 'druida' && !_deusesDruida.contains(divindade.id)) {
      return 'Druidas só podem ser devotos de Allihanna, Megalokk, Oceano ou Tenebra.';
    }
    // Regra oficial T20 JdA: Humanos e Clérigos podem ser devotos de qualquer divindade.
    if (classeId == 'clerigo' || racaId == 'humano') return null;

    final dev = divindade.devotees;
    if (dev['all'] == true) return null;

    final rawRaces = (dev['races'] as List?)
            ?.map((e) => e.toString())
            .where((s) => s.isNotEmpty)
            .toList() ??
        const <String>[];
    final rawClasses = (dev['classes'] as List?)
            ?.map((e) => e.toString())
            .where((s) => s.isNotEmpty)
            .toList() ??
        const <String>[];

    final normRaces = rawRaces.map(_normalizar).toSet();
    final normClasses = rawClasses.map(_normalizar).toSet();

    if (normRaces.contains('qualquer') || normClasses.contains('qualquer')) {
      return null;
    }
    if (normRaces.isEmpty && normClasses.isEmpty) return null;

    final aliasesRaca =
        racaId == null ? const <String>{} : (_racaAliases[racaId] ?? {racaId});
    final aliasesClasse = classeId == null
        ? const <String>{}
        : (_classeAliases[classeId] ?? {classeId});

    final racaOk = aliasesRaca.any(normRaces.contains);
    final classeOk = aliasesClasse.any(normClasses.contains);

    if (racaOk || classeOk) return null;

    final partes = <String>[
      if (rawRaces.isNotEmpty) 'Raças: ${rawRaces.map(_formatarTermo).join(', ')}',
      if (rawClasses.isNotEmpty)
        'Classes: ${rawClasses.map(_formatarTermo).join(', ')}',
    ];
    return '${divindade.name} aceita apenas ${partes.join(' • ')} (além de Humanos e Clérigos).';
  }

  static bool podeSerDevoto({
    required DivindadeEntry divindade,
    required String? racaId,
    required String? classeId,
    required bool modoEstrito,
  }) =>
      motivoBloqueio(
        divindade: divindade,
        racaId: racaId,
        classeId: classeId,
        modoEstrito: modoEstrito,
      ) ==
      null;
}

String _formatarTermo(String raw) {
  final limpo = raw.replaceAll('-', ' ');
  if (limpo.isEmpty) return limpo;
  return limpo[0].toUpperCase() + limpo.substring(1);
}

String _normalizar(String input) {
  const mapa = {
    'á': 'a',
    'à': 'a',
    'â': 'a',
    'ã': 'a',
    'é': 'e',
    'ê': 'e',
    'í': 'i',
    'ó': 'o',
    'ô': 'o',
    'õ': 'o',
    'ú': 'u',
    'ç': 'c',
  };
  final lower = input.trim().toLowerCase();
  final buf = StringBuffer();
  for (final ch in lower.split('')) {
    buf.write(mapa[ch] ?? ch);
  }
  return buf.toString();
}
