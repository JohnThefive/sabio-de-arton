import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/rules/aprendizado_magia_service.dart';
import '../../core/rules/character_calculator.dart';
import '../../core/rules/models/calculo_models.dart';
import '../../core/rules/models/personagem_ficha.dart';
import '../../core/rules/prerequisite_validator.dart';
import '../../core/rules/regras_atributos.dart';
import '../../core/rules/validador_divindade.dart';
import '../../data/compendium/compendium_repository.dart';
import '../../data/compendium/models/compendium_models.dart';
import '../../data/storage/personagem_storage_repository.dart';

enum MetodoGeracaoAtributos { compraPontos, rolagemDados }

class WizardState {
  static const int totalEtapas = 9;
  static const List<String> titulosEtapas = [
    'Raça',
    'Classe',
    'Atributos',
    'Origem',
    'Divindade',
    'Perícias',
    'Equipamento',
    'Magias',
    'Finalização',
  ];

  static const int maxRolagensTibares = 3;

  final bool carregando;
  final int etapaAtual;
  final MetodoGeracaoAtributos metodoAtributos;
  final List<int> valoresRolados;
  final Map<String, int> atribuicaoRolagem;
  final int rolagensTibares;
  final bool modoEstritoDevocao;
  final PersonagemFicha rascunho;
  final FichaCalculada? calculada;
  final bool salvando;
  final String? erro;

  // Catálogos carregados do Compêndio t20_eja
  final List<RacaEntry> racas;
  final List<ClasseEntry> classes;
  final List<OrigemEntry> origens;
  final List<DivindadeEntry> divindades;
  final List<PericiaEntry> pericias;
  final Map<String, PoderEntry> poderesPorId;
  final List<PoderEntry> poderesGerais;
  final List<PoderEntry> poderesTormenta;
  final List<MagiaEntry> magiasPrimeiroCirculo;
  final List<ArmaEntry> armas;
  final List<ArmaduraEntry> armaduras;
  final List<EscudoEntry> escudos;

  const WizardState({
    this.carregando = true,
    this.etapaAtual = 0,
    this.metodoAtributos = MetodoGeracaoAtributos.compraPontos,
    this.valoresRolados = const [],
    this.atribuicaoRolagem = const {},
    this.rolagensTibares = 0,
    this.modoEstritoDevocao = true,
    required this.rascunho,
    this.calculada,
    this.salvando = false,
    this.erro,
    this.racas = const [],
    this.classes = const [],
    this.origens = const [],
    this.divindades = const [],
    this.pericias = const [],
    this.poderesPorId = const {},
    this.poderesGerais = const [],
    this.poderesTormenta = const [],
    this.magiasPrimeiroCirculo = const [],
    this.armas = const [],
    this.armaduras = const [],
    this.escudos = const [],
  });

  int get pontosRestantesCompra =>
      RegrasAtributos.pontosRestantes(rascunho.atributosBase);

  RacaEntry? get racaSelecionada => rascunho.racaId == null
      ? null
      : racas.where((r) => r.id == rascunho.racaId).firstOrNull;

  ClasseEntry? get classeSelecionada => rascunho.classes.isEmpty
      ? null
      : classes.where((c) => c.id == rascunho.classes.first.classeId).firstOrNull;

  OrigemEntry? get origemSelecionada => rascunho.origemId == null
      ? null
      : origens.where((o) => o.id == rascunho.origemId).firstOrNull;

  DivindadeEntry? get divindadeSelecionada => rascunho.divindadeId == null
      ? null
      : divindades.where((d) => d.id == rascunho.divindadeId).firstOrNull;

  /// Resolve um poder/habilidade por ID canônico ou nome legível, ou `null` se não existir.
  PoderEntry? resolverPoder(String id) => poderesPorId[id];

  PoderEntry? resolverPoderPorNomeOuId(String chave) {
    final direto = poderesPorId[chave];
    if (direto != null) return direto;
    final alvo = _normalizarTexto(chave);
    for (final p in poderesPorId.values) {
      if (_normalizarTexto(p.name) == alvo) return p;
    }
    return null;
  }

  /// Resolve uma perícia por ID canônico.
  PericiaEntry? resolverPericia(String id) =>
      pericias.where((p) => p.id == id).firstOrNull;

  /// Normaliza um nome de perícia (ex.: `Ofício (alquimista)`) para o `id` da tabela `pericias`.
  String? periciaIdPorNome(String nome) {
    final alvo = _normalizarTexto(nome);
    for (final p in pericias) {
      if (_normalizarTexto(p.name) == alvo || p.id == alvo) {
        return p.id;
      }
    }
    final semParenteses = alvo.split('(').first.trim();
    if (semParenteses != alvo) {
      for (final p in pericias) {
        if (_normalizarTexto(p.name) == semParenteses || p.id == semParenteses) {
          return p.id;
        }
      }
    }
    return null;
  }

  /// Perícias obrigatórias fixas da classe selecionada.
  List<String> get periciasFixasClasseIds {
    final c = classeSelecionada;
    if (c == null) return const [];
    final mandatory = c.skills['mandatory'];
    if (mandatory is! List) return const [];
    final ids = <String>[];
    for (final item in mandatory) {
      if (item is Map && item['name'] is String) {
        final id = periciaIdPorNome(item['name'] as String);
        if (id != null && !ids.contains(id)) ids.add(id);
      }
    }
    return ids;
  }

  /// Opções de escolha obrigatória da classe (ex.: Guerreiro escolhe Luta ou Pontaria).
  List<String> get periciasEscolhaObrigatoriaOpcoes {
    final c = classeSelecionada;
    if (c == null) return const [];
    final mandatory = c.skills['mandatory'];
    if (mandatory is! List) return const [];
    for (final item in mandatory) {
      if (item is Map && item['choose_one'] is List) {
        final opcoes = <String>[];
        for (final opt in item['choose_one'] as List) {
          if (opt is Map && opt['name'] is String) {
            final id = periciaIdPorNome(opt['name'] as String);
            if (id != null && !opcoes.contains(id)) opcoes.add(id);
          }
        }
        return opcoes;
      }
    }
    return const [];
  }

  /// Perícias disponíveis na lista da classe (para escolher `limitePericiasClasse`).
  List<String> get periciasPermitidasClasseIds {
    final c = classeSelecionada;
    if (c == null) return const [];
    final from = c.skills['choose_from'];
    if (from is! List) return const [];
    final ids = <String>[];
    for (final item in from) {
      if (item is Map && item['name'] is String) {
        final id = periciaIdPorNome(item['name'] as String);
        if (id != null && !ids.contains(id)) ids.add(id);
      }
    }
    return ids;
  }

  int get limitePericiasClasse {
    final c = classeSelecionada;
    if (c == null) return 0;
    final amount = c.skills['choose_amount'];
    return amount is num ? amount.toInt() : 0;
  }

  List<String> get periciasEscolhidasClasseIds =>
      rascunho.classes.firstOrNull?.periciasEscolhidasIds ?? const [];

  /// Perícias extras concedidas por Inteligência positiva (T20 JdA).
  int get limitePericiasInteligencia {
    final intFinal =
        calculada?.atributos['INT']?.total ?? rascunho.atributosBase['INT'] ?? 0;
    return intFinal > 0 ? intFinal : 0;
  }

  /// Perícias treinadas concedidas por Origem ou Hooks raciais/devoção.
  Set<String> get periciasExtrasRacaOrigemIds {
    final set = <String>{...rascunho.periciasOrigemIds};
    for (final chave in const [
      'versatil_pericia_1',
      'versatil_pericia_2',
      'memoria_postuma_pericia',
      'hibrido_pericia',
      'conhecimento_enciclopedico_1',
      'conhecimento_enciclopedico_2',
    ]) {
      final v = rascunho.escolhasHooks[chave];
      if (v is String && v.isNotEmpty) set.add(v);
    }
    return set;
  }

  /// Todas as perícias já treinadas por qualquer fonte (evita duplicação).
  Set<String> get todasPericiasTreinadasSet => {
        ...periciasFixasClasseIds,
        if (rascunho.periciaObrigatoriaEscolha != null)
          rascunho.periciaObrigatoriaEscolha!,
        ...periciasEscolhidasClasseIds,
        ...rascunho.periciasInteligenciaIds,
        ...periciasExtrasRacaOrigemIds,
      };

  // --- Proficiências da classe e raça ---

  static const Set<String> _armasHeredrimm = {
    'machadinha',
    'machado_de_batalha',
    'machado_de_guerra',
    'marreta',
    'martelo_de_guerra',
    'picareta',
    'machado_anao',
  };

  List<ArmaEntry> get armasSimplesDisponiveis => armas.where((a) {
        if (a.category.toLowerCase() == 'simples') return true;
        if (rascunho.racaId == 'anao' && _armasHeredrimm.contains(a.id)) {
          return true;
        }
        if (rascunho.racaId == 'sereia_tritao' && a.id == 'tridente') {
          return true;
        }
        return false;
      }).toList(growable: false);

  bool get proficienciaArmasMarciais {
    final weapons = classeSelecionada?.proficiencies['weapons'];
    return weapons is List && weapons.contains('marciais');
  }

  bool get proficienciaArmadurasPesadas {
    if (rascunho.racaId == 'golem') return false;
    final armors = classeSelecionada?.proficiencies['armors'];
    return armors is List && armors.contains('pesadas');
  }

  bool get proficienciaArmadurasLeves =>
      rascunho.racaId != 'golem' && classeSelecionada?.id != 'arcanista';

  bool get proficienciaEscudos =>
      classeSelecionada?.proficiencies['shields'] == true;

  // --- Divindade ---

  bool get devocaoObrigatoria => ValidadorDivindade.devocaoObrigatoria(
        classeSelecionada?.id,
        modoEstrito: modoEstritoDevocao,
      );

  int get limitePoderesConcedidos =>
      ValidadorDivindade.limitePoderesConcedidos(classeSelecionada?.id);

  // --- Magias ---

  bool get classeExigeEscolasMagia =>
      classeSelecionada?.id == 'bardo' || classeSelecionada?.id == 'druida';

  List<String> get escolasMagiaEscolhidas =>
      (rascunho.escolhasHooks['escolas_magia_classe'] as List?)
          ?.map((e) => e.toString())
          .toList(growable: false) ??
      const [];

  RegraMagiasIniciais? get regraMagias =>
      AprendizadoMagiaService.regraParaClasse(
        classeId: classeSelecionada?.id,
        caminhoArcanista: rascunho.classes.firstOrNull?.caminho,
        linhagemFeiticeiro: rascunho.linhagemFeiticeiro,
      );

  bool get temTeurgistaMistico =>
      rascunho.poderesConcedidosIds.contains('teurgista_mistico');

  List<MagiaEntry> get magiasDisponiveisParaClasse {
    final regra = regraMagias;
    if (regra == null) return const [];
    final escolas = escolasMagiaEscolhidas;

    bool aceitaBase(MagiaEntry m) {
      if (!regra.aceitaMagia(m)) return false;
      if (classeExigeEscolasMagia && escolas.isNotEmpty) {
        return escolas.contains(m.school);
      }
      return true;
    }

    if (!temTeurgistaMistico) {
      return magiasPrimeiroCirculo.where(aceitaBase).toList(growable: false);
    }

    // Teurgista Místico: até 1 magia de 1º círculo da tradição oposta.
    final opostasEscolhidas = rascunho.magiasConhecidasIds.where((id) {
      final m = magiasPrimeiroCirculo.where((e) => e.id == id).firstOrNull;
      return m != null && !regra.aceitaMagia(m);
    }).length;

    return magiasPrimeiroCirculo.where((m) {
      if (aceitaBase(m)) return true;
      if (!regra.aceitaMagia(m)) {
        return rascunho.magiasConhecidasIds.contains(m.id) ||
            opostasEscolhidas < 1;
      }
      return false;
    }).toList(growable: false);
  }

  /// Quantidade de atributos variáveis (+1) que a raça permite escolher.
  int get qtdAtributosVariaveisRaca {
    final r = racaSelecionada;
    if (r == null) return 0;
    if (r.id == 'humano' || r.id == 'lefou' || r.id == 'osteon') return 3;
    if (r.id == 'sereia_tritao') return 3;
    final chosen = r.chosenAttributeBonus;
    if (chosen != null && chosen['count'] is num) {
      return (chosen['count'] as num).toInt();
    }
    return 0;
  }

  /// Atributos excluídos da escolha livre da raça (ex.: Lefou não pode escolher CAR).
  Set<String> get atributosExcluidosRaca {
    final r = racaSelecionada;
    if (r == null) return const {};
    if (r.id == 'lefou') return const {'CAR'};
    if (r.id == 'osteon') return const {'CON'};
    return const {};
  }

  /// Retorna mensagem de erro se a etapa possuir escolhas obrigatórias pendentes, ou `null` se válida.
  String? validarEtapa(int etapa) {
    switch (etapa) {
      case 0:
        final r = rascunho.racaId;
        if (r == null) return 'Escolha uma raça para avançar.';
        if (qtdAtributosVariaveisRaca > 0 &&
            rascunho.atributosVariaveisRaca.length < qtdAtributosVariaveisRaca) {
          return 'Escolha $qtdAtributosVariaveisRaca atributos (+1) para ${racaSelecionada?.name ?? 'a raça'} antes de avançar.';
        }
        return _validarHooksRaca(r);
      case 1:
        final c = classeSelecionada;
        if (c == null) return 'Escolha uma classe para avançar.';
        if (c.id == 'arcanista') {
          final caminho = rascunho.classes.firstOrNull?.caminho;
          if (caminho == null || caminho.isEmpty) {
            return 'Escolha o Caminho do Arcanista (Bruxo, Mago ou Feiticeiro) antes de avançar.';
          }
          if (caminho == 'feiticeiro') {
            final lin = rascunho.linhagemFeiticeiro;
            if (lin == null || lin.isEmpty) {
              return 'Escolha a Linhagem Sobrenatural do Feiticeiro antes de avançar.';
            }
            if (lin == 'draconica' &&
                (rascunho.elementoDraconico == null ||
                    rascunho.elementoDraconico!.isEmpty)) {
              return 'Escolha o elemento da Linhagem Dracônica antes de avançar.';
            }
            if (lin == 'rubra' && _hookVazio('linhagem_rubra_poder')) {
              return 'Escolha 1 Poder da Tormenta para a Linhagem Rubra antes de avançar.';
            }
          }
        }
        if (classeExigeEscolasMagia && escolasMagiaEscolhidas.length < 3) {
          return 'Escolha 3 escolas de magia para ${c.name} (${escolasMagiaEscolhidas.length}/3) antes de avançar.';
        }
        return null;
      case 2:
        if (metodoAtributos == MetodoGeracaoAtributos.compraPontos) {
          if (pontosRestantesCompra != 0) {
            return 'Distribua todos os 10 pontos de atributos (restam $pontosRestantesCompra) antes de avançar.';
          }
        } else {
          if (valoresRolados.length < 6) {
            return 'Role os 6 atributos (4d6) antes de avançar.';
          }
          if (atribuicaoRolagem.length < 6) {
            return 'Atribua todos os 6 valores rolados aos atributos antes de avançar.';
          }
        }
        return null;
      case 3:
        if (rascunho.racaId == 'golem') return null;
        if (rascunho.origemId == null) {
          return 'Escolha uma origem antes de avançar.';
        }
        final limite = rascunho.origemId == 'amnesico' ? 3 : 2;
        final total = rascunho.periciasOrigemIds.length +
            rascunho.poderesOrigemIds.length;
        if (total < limite) {
          return 'Escolha todos os benefícios da origem ($total/$limite) antes de avançar.';
        }
        return null;
      case 4:
        if (devocaoObrigatoria && rascunho.divindadeId == null) {
          return '${classeSelecionada?.name ?? 'Esta classe'} exige escolher uma divindade antes de avançar.';
        }
        if (rascunho.divindadeId != null) {
          if (rascunho.poderesConcedidosIds.length < limitePoderesConcedidos) {
            return 'Escolha $limitePoderesConcedidos poder(es) concedido(s) da divindade antes de avançar.';
          }
          if (rascunho.poderesConcedidosIds
                  .contains('conhecimento_enciclopedico') &&
              (_hookVazio('conhecimento_enciclopedico_1') ||
                  _hookVazio('conhecimento_enciclopedico_2'))) {
            return 'Escolha as 2 perícias de Conhecimento Enciclopédico antes de avançar.';
          }
          if (rascunho.poderesConcedidosIds.contains('centelha_magica') &&
              _hookVazio('centelha_magica')) {
            return 'Escolha a magia de Centelha Mágica antes de avançar.';
          }
        }
        return null;
      case 5:
        if (periciasEscolhaObrigatoriaOpcoes.isNotEmpty &&
            rascunho.periciaObrigatoriaEscolha == null) {
          return 'Escolha 1 perícia obrigatória da classe antes de avançar.';
        }
        if (periciasEscolhidasClasseIds.length < limitePericiasClasse) {
          return 'Escolha todas as perícias da classe (${periciasEscolhidasClasseIds.length}/$limitePericiasClasse) antes de avançar.';
        }
        if (rascunho.periciasInteligenciaIds.length <
            limitePericiasInteligencia) {
          return 'Escolha todas as perícias extras por Inteligência (${rascunho.periciasInteligenciaIds.length}/$limitePericiasInteligencia) antes de avançar.';
        }
        return null;
      case 7:
        final regra = regraMagias;
        if (regra != null &&
            rascunho.magiasConhecidasIds.length < regra.limiteInicial) {
          return 'Escolha todas as magias iniciais (${rascunho.magiasConhecidasIds.length}/${regra.limiteInicial}) antes de avançar.';
        }
        return null;
      default:
        return null;
    }
  }

  String? get primeiroErroObrigatorio {
    for (final e in const [0, 1, 2, 3, 4, 5, 7]) {
      final err = validarEtapa(e);
      if (err != null) return err;
    }
    final calc = calculada;
    if (calc != null) {
      const validator = PrerequisiteValidator();
      for (final pid in rascunho.todosPoderesEscolhidosIds) {
        final poder = poderesPorId[pid];
        if (poder == null) continue;
        final eleg = validator.validar(
          ficha: rascunho,
          calculada: calc,
          poder: poder,
          classe: classeSelecionada,
          poderesPorId: poderesPorId,
        );
        if (eleg.pendencias.isNotEmpty) {
          return 'Poder "${poder.name}" exige: ${eleg.pendencias.map((r) => r.descricao).join(', ')}.';
        }
      }
    }
    return null;
  }

  bool _hookVazio(String chave) {
    final v = rascunho.escolhasHooks[chave];
    return v is! String || v.isEmpty;
  }

  String? _validarHooksRaca(String racaId) {
    final hooks = rascunho.escolhasHooks;
    switch (racaId) {
      case 'humano':
        final temP1 = !_hookVazio('versatil_pericia_1');
        final temP2OuPoder =
            !_hookVazio('versatil_pericia_2') || !_hookVazio('versatil_poder');
        if (!temP1 || !temP2OuPoder) {
          return 'Complete as escolhas de Versátil (Humano) antes de avançar.';
        }
        return null;
      case 'lefou':
        final pericias = (hooks['deformidade_pericias'] as List?) ?? const [];
        final temPoder = !_hookVazio('deformidade_poder_tormenta');
        if (pericias.isEmpty || (pericias.length < 2 && !temPoder)) {
          return 'Complete as escolhas de Deformidade (Lefou) antes de avançar.';
        }
        return null;
      case 'osteon':
        if (_hookVazio('memoria_postuma_pericia') &&
            _hookVazio('memoria_postuma_poder') &&
            _hookVazio('memoria_postuma_habilidade')) {
          return 'Escolha o benefício de Memória Póstuma (Osteon) antes de avançar.';
        }
        return null;
      case 'kliren':
        if (_hookVazio('hibrido_pericia')) {
          return 'Escolha a perícia extra de Híbrido (Kliren) antes de avançar.';
        }
        return null;
      case 'golem':
        if (_hookVazio('golem_fonte_elemental') ||
            _hookVazio('golem_proposito_poder')) {
          return 'Escolha a Fonte Elemental e o Poder Geral de Propósito de Criação (Golem) antes de avançar.';
        }
        return null;
      case 'qareen':
        if (_hookVazio('qareen_elemento') ||
            _hookVazio('qareen_tatuagem_magia')) {
          return 'Escolha o elemento de Resistência Elemental e a magia de Tatuagem Mística (Qareen) antes de avançar.';
        }
        return null;
      case 'silfide':
        final magias = (hooks['silfide_magias'] as List?) ?? const [];
        if (magias.length < 2) {
          return 'Escolha 2 magias para Magia das Fadas (Sílfide) antes de avançar.';
        }
        return null;
      case 'sereia_tritao':
        final magias = (hooks['sereia_magias'] as List?) ?? const [];
        if (magias.length < 2) {
          return 'Escolha 2 magias para Canção dos Mares (Sereia/Tritão) antes de avançar.';
        }
        return null;
      default:
        return null;
    }
  }

  bool get podeFinalizar =>
      rascunho.nome.trim().isNotEmpty &&
      rascunho.alinhamento.trim().isNotEmpty &&
      rascunho.idade.trim().isNotEmpty &&
      rascunho.peso.trim().isNotEmpty &&
      rascunho.altura.trim().isNotEmpty &&
      primeiroErroObrigatorio == null;

  WizardState copyWith({
    bool? carregando,
    int? etapaAtual,
    MetodoGeracaoAtributos? metodoAtributos,
    List<int>? valoresRolados,
    Map<String, int>? atribuicaoRolagem,
    int? rolagensTibares,
    bool? modoEstritoDevocao,
    PersonagemFicha? rascunho,
    FichaCalculada? calculada,
    bool? salvando,
    String? erro,
    bool limparErro = false,
    List<RacaEntry>? racas,
    List<ClasseEntry>? classes,
    List<OrigemEntry>? origens,
    List<DivindadeEntry>? divindades,
    List<PericiaEntry>? pericias,
    Map<String, PoderEntry>? poderesPorId,
    List<PoderEntry>? poderesGerais,
    List<PoderEntry>? poderesTormenta,
    List<MagiaEntry>? magiasPrimeiroCirculo,
    List<ArmaEntry>? armas,
    List<ArmaduraEntry>? armaduras,
    List<EscudoEntry>? escudos,
  }) {
    return WizardState(
      carregando: carregando ?? this.carregando,
      etapaAtual: etapaAtual ?? this.etapaAtual,
      metodoAtributos: metodoAtributos ?? this.metodoAtributos,
      valoresRolados: valoresRolados ?? this.valoresRolados,
      atribuicaoRolagem: atribuicaoRolagem ?? this.atribuicaoRolagem,
      rolagensTibares: rolagensTibares ?? this.rolagensTibares,
      modoEstritoDevocao: modoEstritoDevocao ?? this.modoEstritoDevocao,
      rascunho: rascunho ?? this.rascunho,
      calculada: calculada ?? this.calculada,
      salvando: salvando ?? this.salvando,
      erro: limparErro ? null : (erro ?? this.erro),
      racas: racas ?? this.racas,
      classes: classes ?? this.classes,
      origens: origens ?? this.origens,
      divindades: divindades ?? this.divindades,
      pericias: pericias ?? this.pericias,
      poderesPorId: poderesPorId ?? this.poderesPorId,
      poderesGerais: poderesGerais ?? this.poderesGerais,
      poderesTormenta: poderesTormenta ?? this.poderesTormenta,
      magiasPrimeiroCirculo:
          magiasPrimeiroCirculo ?? this.magiasPrimeiroCirculo,
      armas: armas ?? this.armas,
      armaduras: armaduras ?? this.armaduras,
      escudos: escudos ?? this.escudos,
    );
  }
}

/// Cubit bidirecional do Wizard v2 de Criação de Personagem (9 etapas).
class WizardCubit extends Cubit<WizardState> {
  final CompendiumRepository _compendium;
  final CharacterCalculator _calculator;
  final PersonagemStorageRepository _storage;

  WizardCubit({
    required CompendiumRepository compendium,
    required CharacterCalculator calculator,
    required PersonagemStorageRepository storage,
    PersonagemFicha? rascunhoInicial,
  })  : _compendium = compendium,
        _calculator = calculator,
        _storage = storage,
        super(
          WizardState(
            rascunho: rascunhoInicial ??
                PersonagemFicha(
                  id: 'char_${DateTime.now().microsecondsSinceEpoch}',
                  nome: '',
                  tibares: 0,
                ),
          ),
        );

  Future<void> inicializar() async {
    emit(state.copyWith(carregando: true, limparErro: true));
    try {
      final results = await Future.wait([
        _compendium.listarRacas(),
        _compendium.listarClasses(),
        _compendium.listarOrigens(),
        _compendium.listarDivindades(),
        _compendium.listarPericias(),
        _compendium.listarPoderes(),
        _compendium.listarMagias(circle: 1),
        _compendium.listarArmas(),
        _compendium.listarArmaduras(),
        _compendium.listarEscudos(),
      ]);

      final todosPoderes = results[5] as List<PoderEntry>;
      final poderesPorId = {for (final p in todosPoderes) p.id: p};
      final poderesGerais = todosPoderes
          .where(
            (p) =>
                p.type == 'poder_combate' ||
                p.type == 'poder_destino' ||
                p.type == 'poder_magia',
          )
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));
      final poderesTormenta = todosPoderes
          .where((p) => p.type == 'poder_tormenta')
          .toList()
        ..sort((a, b) => a.name.compareTo(b.name));

      final calculada = await _calculator.calcular(state.rascunho);

      emit(
        state.copyWith(
          carregando: false,
          racas: results[0] as List<RacaEntry>,
          classes: results[1] as List<ClasseEntry>,
          origens: results[2] as List<OrigemEntry>,
          divindades: results[3] as List<DivindadeEntry>,
          pericias: results[4] as List<PericiaEntry>,
          poderesPorId: poderesPorId,
          poderesGerais: poderesGerais,
          poderesTormenta: poderesTormenta,
          magiasPrimeiroCirculo: results[6] as List<MagiaEntry>,
          armas: results[7] as List<ArmaEntry>,
          armaduras: results[8] as List<ArmaduraEntry>,
          escudos: results[9] as List<EscudoEntry>,
          calculada: calculada,
        ),
      );
    } catch (_) {
      emit(
        state.copyWith(
          carregando: false,
          erro: 'Falha ao carregar o Compêndio T20. Feche e abra novamente.',
        ),
      );
    }
  }

  // --- Navegação bidirecional livre ---

  void irParaEtapa(int etapa) {
    final clamped = etapa.clamp(0, WizardState.totalEtapas - 1);
    if (clamped > state.etapaAtual) {
      for (var e = state.etapaAtual; e < clamped; e++) {
        final erro = state.validarEtapa(e);
        if (erro != null) {
          emit(state.copyWith(etapaAtual: e, erro: erro));
          return;
        }
      }
    }
    emit(state.copyWith(etapaAtual: clamped, limparErro: true));
  }

  void avancar() => irParaEtapa(state.etapaAtual + 1);
  void voltar() => irParaEtapa(state.etapaAtual - 1);

  Future<void> _atualizarRascunho(PersonagemFicha novo) async {
    // Sincroniza perícias (sem duplicatas entre fontes) e magias válidas em um único ponto.
    final tempState = state.copyWith(rascunho: novo);
    final fixasEOuOrigem = <String>{
      ...tempState.periciasFixasClasseIds,
      if (novo.periciaObrigatoriaEscolha != null)
        novo.periciaObrigatoriaEscolha!,
      ...tempState.periciasExtrasRacaOrigemIds,
    };

    final atualClasse = novo.classes.firstOrNull;
    final classeEscolhidasValidas = (atualClasse?.periciasEscolhidasIds ?? const <String>[])
        .where((id) => !fixasEOuOrigem.contains(id))
        .toList(growable: false);
    final novasClasses = atualClasse == null
        ? novo.classes
        : [atualClasse.copyWith(periciasEscolhidasIds: classeEscolhidasValidas)];

    final limiteInt =
        (await _calculator.calcular(novo)).atributos['INT']?.total ?? 0;
    final intValidas = novo.periciasInteligenciaIds
        .where((id) =>
            !fixasEOuOrigem.contains(id) && !classeEscolhidasValidas.contains(id))
        .take(limiteInt > 0 ? limiteInt : 0)
        .toList(growable: false);

    // Garante que magias da tradição oposta sejam removidas se Teurgista Místico for desmarcado.
    var magiasValidas = novo.magiasConhecidasIds;
    final regra = tempState.regraMagias;
    if (regra != null && magiasValidas.isNotEmpty) {
      final escolas = tempState.escolasMagiaEscolhidas;
      var opostasMantidas = 0;
      magiasValidas = magiasValidas.where((id) {
        final m = state.magiasPrimeiroCirculo.where((e) => e.id == id).firstOrNull;
        if (m == null) return false;
        if (regra.aceitaMagia(m)) {
          return !tempState.classeExigeEscolasMagia ||
              escolas.isEmpty ||
              escolas.contains(m.school);
        }
        if (tempState.temTeurgistaMistico && opostasMantidas < 1) {
          opostasMantidas++;
          return true;
        }
        return false;
      }).toList(growable: false);
    }

    final fichaAjustada = novo.copyWith(
      classes: novasClasses,
      periciasInteligenciaIds: intValidas,
      magiasConhecidasIds: magiasValidas,
      periciasTreinadasIds: <String>{
        ...fixasEOuOrigem,
        ...classeEscolhidasValidas,
        ...intValidas,
      }.toList(growable: false),
    );

    final calc = await _calculator.calcular(fichaAjustada);
    emit(state.copyWith(rascunho: fichaAjustada, calculada: calc, limparErro: true));
  }

  // --- Etapa 0: Raça ---

  Future<void> selecionarRaca(String racaId) async {
    final novasEscolhas = Map<String, dynamic>.from(state.rascunho.escolhasHooks)
      ..remove('deformidade_pericias')
      ..remove('deformidade_poder_tormenta')
      ..remove('versatil_pericia_1')
      ..remove('versatil_pericia_2')
      ..remove('versatil_poder')
      ..remove('memoria_postuma')
      ..remove('memoria_postuma_pericia')
      ..remove('memoria_postuma_poder')
      ..remove('memoria_postuma_habilidade')
      ..remove('hibrido_pericia')
      ..remove('golem_fonte_elemental')
      ..remove('golem_proposito_poder')
      ..remove('qareen_elemento')
      ..remove('qareen_tatuagem_magia')
      ..remove('silfide_magias')
      ..remove('sereia_magias');

    final isGolem = racaId == 'golem';
    var novoRascunho = state.rascunho.copyWith(
      racaId: racaId,
      atributosVariaveisRaca: const [],
      escolhasHooks: novasEscolhas,
      limparOrigem: isGolem,
      limparArmadura: isGolem,
      periciasOrigemIds: isGolem ? const [] : null,
      poderesOrigemIds: isGolem ? const [] : null,
    );

    final div = state.divindadeSelecionada;
    if (div != null &&
        !ValidadorDivindade.podeSerDevoto(
          divindade: div,
          racaId: racaId,
          classeId: novoRascunho.classes.firstOrNull?.classeId,
          modoEstrito: state.modoEstritoDevocao,
        )) {
      novasEscolhas
        ..remove('conhecimento_enciclopedico_1')
        ..remove('conhecimento_enciclopedico_2')
        ..remove('centelha_magica');
      novoRascunho = novoRascunho.copyWith(
        limparDivindade: true,
        poderesConcedidosIds: const [],
        escolhasHooks: novasEscolhas,
      );
    }

    await _atualizarRascunho(novoRascunho);
  }

  Future<void> alternarAtributoVariavelRaca(String sigla) async {
    if (state.atributosExcluidosRaca.contains(sigla)) return;
    final limite = state.qtdAtributosVariaveisRaca;
    final lista = List<String>.from(state.rascunho.atributosVariaveisRaca);
    if (lista.contains(sigla)) {
      lista.remove(sigla);
    } else if (lista.length < limite) {
      lista.add(sigla);
    }
    await _atualizarRascunho(
      state.rascunho.copyWith(atributosVariaveisRaca: lista),
    );
  }

  Future<void> definirEscolhaHook(String chave, dynamic valor) async {
    final mapa = Map<String, dynamic>.from(state.rascunho.escolhasHooks);
    if (valor == null) {
      mapa.remove(chave);
    } else {
      mapa[chave] = valor;
    }
    await _atualizarRascunho(state.rascunho.copyWith(escolhasHooks: mapa));
  }

  // --- Etapa 1: Classe ---

  Future<void> selecionarClasse(String classeId, {String? caminho}) async {
    final atual = state.rascunho.classes.firstOrNull;
    final mudouClasse = atual?.classeId != classeId;
    final caminhoEfetivo = classeId == 'arcanista'
        ? (caminho ?? (mudouClasse ? null : atual?.caminho))
        : null;

    final novoNivel = NivelClasseFicha(
      classeId: classeId,
      nivel: 1,
      caminho: caminhoEfetivo,
      periciasEscolhidasIds:
          mudouClasse ? const [] : (atual?.periciasEscolhidasIds ?? const []),
    );

    final classeEntry = state.classes.where((c) => c.id == classeId).firstOrNull;
    final opcoesObrig = _opcoesObrigatoriasParaClasse(classeEntry);
    final hooks = Map<String, dynamic>.from(state.rascunho.escolhasHooks);
    if (mudouClasse) {
      hooks.remove('escolas_magia_classe');
    }
    if (caminhoEfetivo != 'feiticeiro') {
      hooks
        ..remove('linhagem_rubra_poder')
        ..remove('linhagem_rubra_atributo');
    }

    // Limpa equipamentos incompatíveis com as proficiências da nova classe.
    final weapons = classeEntry?.proficiencies['weapons'];
    final armors = classeEntry?.proficiencies['armors'];
    final podeMarciais = weapons is List && weapons.contains('marciais');
    final podePesadas =
        state.rascunho.racaId != 'golem' && armors is List && armors.contains('pesadas');
    final podeLeves =
        state.rascunho.racaId != 'golem' && classeId != 'arcanista';
    final podeEscudos = classeEntry?.proficiencies['shields'] == true;

    final armasValidas = podeMarciais
        ? state.rascunho.armas
        : state.rascunho.armas.where((item) {
            final a = state.armas.where((e) => e.id == item.id).firstOrNull;
            return a == null || a.category.toLowerCase() != 'marciais';
          }).toList(growable: false);

    final armaduraAtual = state.rascunho.armaduraId == null
        ? null
        : state.armaduras
            .where((a) => a.id == state.rascunho.armaduraId)
            .firstOrNull;
    final limparArmadura = armaduraAtual != null &&
        (!podeLeves || (armaduraAtual.isHeavy && !podePesadas));

    // Revalida poderes concedidos (limite 2->1 e restrições exclusivas de Paladino/Clérigo).
    final limitePoderesDiv = ValidadorDivindade.limitePoderesConcedidos(classeId);
    final poderesDivValidos = state.rascunho.poderesConcedidosIds
        .where((pid) {
          if (!state.modoEstritoDevocao) return true;
          if (pid == 'dom_da_imortalidade' && classeId != 'paladino') return false;
          if (pid == 'dom_da_ressurreicao' && classeId != 'clerigo') return false;
          return true;
        })
        .take(limitePoderesDiv)
        .toList(growable: false);

    var novoRascunho = state.rascunho.copyWith(
      classes: [novoNivel],
      escolhasHooks: hooks,
      limparLinhagemFeiticeiro: caminhoEfetivo != 'feiticeiro',
      limparElementoDraconico: caminhoEfetivo != 'feiticeiro',
      periciaObrigatoriaEscolha: mudouClasse
          ? (opcoesObrig.isNotEmpty ? opcoesObrig.first : null)
          : state.rascunho.periciaObrigatoriaEscolha,
      limparPericiaObrigatoriaEscolha: mudouClasse && opcoesObrig.isEmpty,
      magiasConhecidasIds:
          mudouClasse ? const [] : state.rascunho.magiasConhecidasIds,
      armas: armasValidas,
      limparArmadura: limparArmadura,
      limparEscudo: !podeEscudos,
      poderesConcedidosIds: poderesDivValidos,
    );

    // Se a divindade atual ficou inválida para a nova classe no modo estrito, limpa.
    final div = state.divindadeSelecionada;
    if (div != null &&
        !ValidadorDivindade.podeSerDevoto(
          divindade: div,
          racaId: novoRascunho.racaId,
          classeId: classeId,
          modoEstrito: state.modoEstritoDevocao,
        )) {
      hooks
        ..remove('conhecimento_enciclopedico_1')
        ..remove('conhecimento_enciclopedico_2')
        ..remove('centelha_magica');
      novoRascunho = novoRascunho.copyWith(
        limparDivindade: true,
        poderesConcedidosIds: const [],
        escolhasHooks: hooks,
      );
    }

    await _atualizarRascunho(novoRascunho);
  }

  List<String> _opcoesObrigatoriasParaClasse(ClasseEntry? c) {
    if (c == null) return const [];
    final mandatory = c.skills['mandatory'];
    if (mandatory is! List) return const [];
    for (final item in mandatory) {
      if (item is Map && item['choose_one'] is List) {
        return (item['choose_one'] as List)
            .whereType<Map>()
            .map((e) => e['name']?.toString())
            .whereType<String>()
            .map(state.periciaIdPorNome)
            .whereType<String>()
            .toList(growable: false);
      }
    }
    return const [];
  }

  Future<void> definirCaminhoArcanista(String caminho) async {
    final atual = state.rascunho.classes.firstOrNull;
    if (atual == null || atual.classeId != 'arcanista') return;

    final novoNivel = atual.copyWith(caminho: caminho);
    final isFeiticeiro = caminho == 'feiticeiro';
    final regra = AprendizadoMagiaService.regraParaClasse(
      classeId: 'arcanista',
      caminhoArcanista: caminho,
      linhagemFeiticeiro: isFeiticeiro ? state.rascunho.linhagemFeiticeiro : null,
    );
    final magiasTrim = regra == null
        ? const <String>[]
        : state.rascunho.magiasConhecidasIds
            .take(regra.limiteInicial)
            .toList(growable: false);

    final hooks = Map<String, dynamic>.from(state.rascunho.escolhasHooks);
    if (!isFeiticeiro) {
      hooks
        ..remove('linhagem_rubra_poder')
        ..remove('linhagem_rubra_atributo');
    }

    await _atualizarRascunho(
      state.rascunho.copyWith(
        classes: [novoNivel],
        escolhasHooks: hooks,
        linhagemFeiticeiro:
            isFeiticeiro ? state.rascunho.linhagemFeiticeiro : null,
        limparLinhagemFeiticeiro: !isFeiticeiro,
        elementoDraconico: isFeiticeiro &&
                state.rascunho.linhagemFeiticeiro == 'draconica'
            ? state.rascunho.elementoDraconico
            : null,
        limparElementoDraconico: !isFeiticeiro,
        magiasConhecidasIds: magiasTrim,
      ),
    );
  }

  Future<void> definirLinhagemFeiticeiro(String linhagem) async {
    final isDraconica = linhagem == 'draconica';
    final isRubra = linhagem == 'rubra';
    final hooks = Map<String, dynamic>.from(state.rascunho.escolhasHooks);
    if (!isRubra) {
      hooks
        ..remove('linhagem_rubra_poder')
        ..remove('linhagem_rubra_atributo');
    }
    final regra = AprendizadoMagiaService.regraParaClasse(
      classeId: 'arcanista',
      caminhoArcanista: 'feiticeiro',
      linhagemFeiticeiro: linhagem,
    );
    final magiasTrim = regra == null
        ? state.rascunho.magiasConhecidasIds
        : state.rascunho.magiasConhecidasIds
            .take(regra.limiteInicial)
            .toList(growable: false);

    await _atualizarRascunho(
      state.rascunho.copyWith(
        linhagemFeiticeiro: linhagem,
        escolhasHooks: hooks,
        elementoDraconico: isDraconica ? state.rascunho.elementoDraconico : null,
        limparElementoDraconico: !isDraconica,
        magiasConhecidasIds: magiasTrim,
      ),
    );
  }

  Future<void> definirElementoDraconico(String elemento) async {
    await _atualizarRascunho(
      state.rascunho.copyWith(elementoDraconico: elemento),
    );
  }

  Future<void> alternarEscolaMagiaClasse(String escola) async {
    if (!state.classeExigeEscolasMagia) return;
    final lista = List<String>.from(state.escolasMagiaEscolhidas);
    if (lista.contains(escola)) {
      lista.remove(escola);
    } else if (lista.length < 3) {
      lista.add(escola);
    }
    final hooks = Map<String, dynamic>.from(state.rascunho.escolhasHooks)
      ..['escolas_magia_classe'] = lista;
    final magiasValidas = state.temTeurgistaMistico || lista.isEmpty
        ? state.rascunho.magiasConhecidasIds
        : state.rascunho.magiasConhecidasIds.where((id) {
            final m = state.magiasPrimeiroCirculo
                .where((e) => e.id == id)
                .firstOrNull;
            return m != null && lista.contains(m.school);
          }).toList(growable: false);
    await _atualizarRascunho(
      state.rascunho.copyWith(
        escolhasHooks: hooks,
        magiasConhecidasIds: magiasValidas,
      ),
    );
  }

  // --- Etapa 2: Atributos ---

  Future<void> selecionarMetodoAtributos(MetodoGeracaoAtributos metodo) async {
    final zerado = {for (final s in AtributosT20.siglas) s: 0};
    if (metodo == MetodoGeracaoAtributos.compraPontos) {
      emit(
        state.copyWith(
          metodoAtributos: metodo,
          valoresRolados: const [],
          atribuicaoRolagem: const {},
        ),
      );
      await _atualizarRascunho(state.rascunho.copyWith(atributosBase: zerado));
    } else {
      emit(
        state.copyWith(
          metodoAtributos: metodo,
          valoresRolados: const [],
          atribuicaoRolagem: const {},
        ),
      );
      await _atualizarRascunho(state.rascunho.copyWith(atributosBase: zerado));
    }
  }

  Future<void> alterarAtributoCompra(String sigla, int delta) async {
    final atual = Map<String, int>.from(state.rascunho.atributosBase);
    final novoValor = (atual[sigla] ?? 0) + delta;
    if (!RegrasAtributos.valorEhValidoParaCompra(novoValor)) return;
    atual[sigla] = novoValor;
    if (!RegrasAtributos.compraEhValida(atual)) return;
    await _atualizarRascunho(state.rascunho.copyWith(atributosBase: atual));
  }

  Future<void> rolarAtributos4d6({Random? random}) async {
    final kit = List<int>.from(RegrasAtributos.gerarKitRolagem(random: random))
      ..sort((a, b) => b.compareTo(a));
    final zerado = {for (final s in AtributosT20.siglas) s: 0};
    emit(
      state.copyWith(
        valoresRolados: kit,
        atribuicaoRolagem: const {},
      ),
    );
    await _atualizarRascunho(state.rascunho.copyWith(atributosBase: zerado));
  }

  /// Atribui um dos 6 índices rolados a um atributo (ou `null` para limpar).
  Future<void> atribuirIndiceRolagem(String sigla, int? indice) async {
    final mapa = Map<String, int>.from(state.atribuicaoRolagem);
    if (indice == null) {
      mapa.remove(sigla);
    } else {
      if (indice < 0 || indice >= state.valoresRolados.length) return;
      mapa.removeWhere((_, v) => v == indice);
      mapa[sigla] = indice;
    }

    final dist = <String, int>{
      for (final s in AtributosT20.siglas)
        s: mapa.containsKey(s) ? state.valoresRolados[mapa[s]!] : 0,
    };
    emit(state.copyWith(atribuicaoRolagem: mapa));
    await _atualizarRascunho(state.rascunho.copyWith(atributosBase: dist));
  }

  // --- Etapa 3: Origem ---

  Future<void> selecionarOrigem(String origemId) async {
    final isAmnesico = origemId == 'amnesico';
    await _atualizarRascunho(
      state.rascunho.copyWith(
        origemId: origemId,
        periciasOrigemIds: const [],
        poderesOrigemIds: isAmnesico ? const ['lembrancas_graduais'] : const [],
      ),
    );
  }

  Future<void> alternarBeneficioPericiaOrigem(String periciaId) async {
    final pericias = List<String>.from(state.rascunho.periciasOrigemIds);
    final isAmnesico = state.rascunho.origemId == 'amnesico';
    final totalAtual = pericias.length + state.rascunho.poderesOrigemIds.length;
    final limite = isAmnesico ? 3 : 2;
    var adicionou = false;
    if (pericias.contains(periciaId)) {
      pericias.remove(periciaId);
    } else if (totalAtual < limite) {
      pericias.add(periciaId);
      adicionou = true;
    }
    final atualClasse = state.rascunho.classes.firstOrNull;
    await _atualizarRascunho(
      state.rascunho.copyWith(
        periciasOrigemIds: pericias,
        classes: adicionou && atualClasse != null
            ? [
                atualClasse.copyWith(
                  periciasEscolhidasIds: atualClasse.periciasEscolhidasIds
                      .where((id) => id != periciaId)
                      .toList(growable: false),
                ),
              ]
            : null,
        periciasInteligenciaIds: adicionou
            ? state.rascunho.periciasInteligenciaIds
                .where((id) => id != periciaId)
                .toList(growable: false)
            : null,
      ),
    );
  }

  Future<void> alternarBeneficioPoderOrigem(String poderId) async {
    if (state.rascunho.origemId == 'amnesico' &&
        poderId == 'lembrancas_graduais') {
      return;
    }
    final poderes = List<String>.from(state.rascunho.poderesOrigemIds);
    final isAmnesico = state.rascunho.origemId == 'amnesico';
    final totalAtual = state.rascunho.periciasOrigemIds.length + poderes.length;
    final limite = isAmnesico ? 3 : 2;
    if (poderes.contains(poderId)) {
      poderes.remove(poderId);
    } else if (totalAtual < limite) {
      poderes.add(poderId);
    }
    await _atualizarRascunho(
      state.rascunho.copyWith(poderesOrigemIds: poderes),
    );
  }

  /// Substitui um poder de slot aberto na Origem (ex.: poder de combate / Tormenta).
  Future<void> substituirBeneficioPoderOrigem(
    String? antigoId,
    String novoId,
  ) async {
    final poderes = List<String>.from(state.rascunho.poderesOrigemIds);
    if (antigoId != null) poderes.remove(antigoId);
    final isAmnesico = state.rascunho.origemId == 'amnesico';
    final limite = isAmnesico ? 3 : 2;
    if (!poderes.contains(novoId) &&
        state.rascunho.periciasOrigemIds.length + poderes.length < limite) {
      poderes.add(novoId);
    }
    await _atualizarRascunho(
      state.rascunho.copyWith(poderesOrigemIds: poderes),
    );
  }

  // --- Etapa 4: Divindade (Opcional) ---

  Future<void> alternarModoEstritoDevocao(bool estrito) async {
    emit(state.copyWith(modoEstritoDevocao: estrito, limparErro: true));
    if (!estrito) return;
    final div = state.divindadeSelecionada;
    if (div == null) return;
    final bloqueio = ValidadorDivindade.motivoBloqueio(
      divindade: div,
      racaId: state.rascunho.racaId,
      classeId: state.classeSelecionada?.id,
      modoEstrito: true,
    );
    if (bloqueio != null) {
      await selecionarDivindade(null);
      emit(state.copyWith(erro: bloqueio));
    }
  }

  Future<void> selecionarDivindade(String? divindadeId) async {
    final hooks = Map<String, dynamic>.from(state.rascunho.escolhasHooks)
      ..remove('conhecimento_enciclopedico_1')
      ..remove('conhecimento_enciclopedico_2')
      ..remove('centelha_magica');

    if (divindadeId == null) {
      await _atualizarRascunho(
        state.rascunho.copyWith(
          limparDivindade: true,
          poderesConcedidosIds: const [],
          escolhasHooks: hooks,
        ),
      );
      return;
    }

    final div = state.divindades.where((d) => d.id == divindadeId).firstOrNull;
    if (div == null) return;
    final bloqueio = ValidadorDivindade.motivoBloqueio(
      divindade: div,
      racaId: state.rascunho.racaId,
      classeId: state.classeSelecionada?.id,
      modoEstrito: state.modoEstritoDevocao,
    );
    if (bloqueio != null) {
      emit(state.copyWith(erro: bloqueio));
      return;
    }

    await _atualizarRascunho(
      state.rascunho.copyWith(
        divindadeId: divindadeId,
        poderesConcedidosIds: const [],
        escolhasHooks: hooks,
      ),
    );
  }

  Future<void> alternarPoderConcedido(String poderId) async {
    final lista = List<String>.from(state.rascunho.poderesConcedidosIds);
    final hooks = Map<String, dynamic>.from(state.rascunho.escolhasHooks);
    final limite = state.limitePoderesConcedidos;
    if (lista.contains(poderId)) {
      lista.remove(poderId);
      if (poderId == 'conhecimento_enciclopedico') {
        hooks.remove('conhecimento_enciclopedico_1');
        hooks.remove('conhecimento_enciclopedico_2');
      } else if (poderId == 'centelha_magica') {
        hooks.remove('centelha_magica');
      }
    } else if (lista.length < limite) {
      lista.add(poderId);
    }
    await _atualizarRascunho(
      state.rascunho.copyWith(poderesConcedidosIds: lista, escolhasHooks: hooks),
    );
  }

  // --- Etapa 5: Perícias ---

  Future<void> selecionarPericiaObrigatoriaClasse(String periciaId) async {
    if (!state.periciasEscolhaObrigatoriaOpcoes.contains(periciaId)) return;
    // Remove da lista de escolhidas da classe ou INT caso já estivesse lá.
    final atual = state.rascunho.classes.firstOrNull;
    final novasClasses = atual == null
        ? state.rascunho.classes
        : [
            atual.copyWith(
              periciasEscolhidasIds: atual.periciasEscolhidasIds
                  .where((id) => id != periciaId)
                  .toList(growable: false),
            ),
          ];
    final novasInt = state.rascunho.periciasInteligenciaIds
        .where((id) => id != periciaId)
        .toList(growable: false);

    await _atualizarRascunho(
      state.rascunho.copyWith(
        classes: novasClasses,
        periciaObrigatoriaEscolha: periciaId,
        periciasInteligenciaIds: novasInt,
      ),
    );
  }

  Future<void> alternarPericiaClasse(String periciaId) async {
    final atual = state.rascunho.classes.firstOrNull;
    if (atual == null) return;
    if (!state.periciasPermitidasClasseIds.contains(periciaId)) return;
    if (state.periciasFixasClasseIds.contains(periciaId) ||
        state.rascunho.periciaObrigatoriaEscolha == periciaId) {
      return;
    }

    final lista = List<String>.from(atual.periciasEscolhidasIds);
    if (lista.contains(periciaId)) {
      lista.remove(periciaId);
    } else if (lista.length < state.limitePericiasClasse) {
      lista.add(periciaId);
    }

    await _atualizarRascunho(
      state.rascunho.copyWith(
        classes: [atual.copyWith(periciasEscolhidasIds: lista)],
        periciasInteligenciaIds: state.rascunho.periciasInteligenciaIds
            .where((id) => id != periciaId)
            .toList(growable: false),
      ),
    );
  }

  Future<void> alternarPericiaInteligencia(String periciaId) async {
    final lista = List<String>.from(state.rascunho.periciasInteligenciaIds);
    if (lista.contains(periciaId)) {
      lista.remove(periciaId);
    } else {
      if (lista.length >= state.limitePericiasInteligencia) return;
      if (state.todasPericiasTreinadasSet.contains(periciaId)) return;
      lista.add(periciaId);
    }
    await _atualizarRascunho(
      state.rascunho.copyWith(periciasInteligenciaIds: lista),
    );
  }

  // --- Etapa 6: Equipamento ---

  Future<void> alternarArma(String armaId) async {
    final lista = List<ItemInventarioFicha>.from(state.rascunho.armas);
    if (lista.any((a) => a.id == armaId)) {
      lista.removeWhere((a) => a.id == armaId);
    } else {
      lista.add(ItemInventarioFicha(id: armaId));
    }
    await _atualizarRascunho(state.rascunho.copyWith(armas: lista));
  }

  /// Seleciona uma arma única para um slot por categoria ('simples' ou 'marciais').
  Future<void> selecionarArmaPorCategoria(String categoria, String? armaId) async {
    final idsDaCategoria = categoria.toLowerCase() == 'simples'
        ? state.armasSimplesDisponiveis.map((a) => a.id).toSet()
        : state.armas
            .where((a) => a.category.toLowerCase() == categoria.toLowerCase())
            .map((a) => a.id)
            .toSet();
    final lista = state.rascunho.armas
        .where((a) => !idsDaCategoria.contains(a.id))
        .toList();
    if (armaId != null) {
      lista.add(ItemInventarioFicha(id: armaId));
    }
    await _atualizarRascunho(state.rascunho.copyWith(armas: lista));
  }

  Future<void> selecionarArmadura(String? armaduraId) async {
    await _atualizarRascunho(
      state.rascunho.copyWith(
        armaduraId: armaduraId,
        limparArmadura: armaduraId == null,
      ),
    );
  }

  Future<void> selecionarEscudo(String? escudoId) async {
    await _atualizarRascunho(
      state.rascunho.copyWith(
        escudoId: escudoId,
        limparEscudo: escudoId == null,
      ),
    );
  }

  Future<void> rolarTibares4d6({Random? random}) async {
    if (state.rolagensTibares >= WizardState.maxRolagensTibares) return;
    final rng = random ?? Random();
    var soma = 0;
    for (var i = 0; i < 4; i++) {
      soma += rng.nextInt(6) + 1;
    }
    emit(state.copyWith(rolagensTibares: state.rolagensTibares + 1));
    await _atualizarRascunho(state.rascunho.copyWith(tibares: soma));
  }

  Future<void> definirTibares(int valor) async {
    await _atualizarRascunho(
      state.rascunho.copyWith(tibares: valor < 0 ? 0 : valor),
    );
  }

  // --- Etapa 7: Magias ---

  Future<void> alternarMagia(String magiaId) async {
    final regra = state.regraMagias;
    if (regra == null) return;
    final lista = List<String>.from(state.rascunho.magiasConhecidasIds);
    if (lista.contains(magiaId)) {
      lista.remove(magiaId);
    } else if (!state.rascunho.magiasConcedidasIds.contains(magiaId) &&
        lista.length < regra.limiteInicial) {
      lista.add(magiaId);
    }
    await _atualizarRascunho(
      state.rascunho.copyWith(magiasConhecidasIds: lista),
    );
  }

  // --- Etapa 8: Finalização & Salvar ---

  void definirNome(String nome) => emit(
        state.copyWith(
          rascunho: state.rascunho.copyWith(nome: nome),
          limparErro: true,
        ),
      );

  void definirIdade(String idade) => emit(
        state.copyWith(
          rascunho: state.rascunho.copyWith(idade: idade),
          limparErro: true,
        ),
      );

  void definirAlinhamento(String alinhamento) => emit(
        state.copyWith(
          rascunho: state.rascunho.copyWith(alinhamento: alinhamento),
          limparErro: true,
        ),
      );

  void definirPeso(String peso) => emit(
        state.copyWith(
          rascunho: state.rascunho.copyWith(peso: peso),
          limparErro: true,
        ),
      );

  void definirAltura(String altura) => emit(
        state.copyWith(
          rascunho: state.rascunho.copyWith(altura: altura),
          limparErro: true,
        ),
      );

  void definirDescricaoAparencia(String texto) => emit(
        state.copyWith(
          rascunho: state.rascunho.copyWith(descricaoAparencia: texto),
        ),
      );

  void definirAnotacoes(String texto) =>
      emit(state.copyWith(rascunho: state.rascunho.copyWith(anotacoes: texto)));

  Future<void> definirFoto(String origemPath) async {
    try {
      final salvo = await _storage.salvarFoto(state.rascunho.id, origemPath);
      emit(
        state.copyWith(
          rascunho: state.rascunho.copyWith(caminhoFoto: salvo),
          limparErro: true,
        ),
      );
    } catch (_) {
      emit(state.copyWith(erro: 'Não foi possível salvar a foto selecionada.'));
    }
  }

  void removerFoto() {
    emit(
      state.copyWith(
        rascunho: state.rascunho.copyWith(limparCaminhoFoto: true),
      ),
    );
  }

  Future<PersonagemFicha?> salvarPersonagem() async {
    if (!state.podeFinalizar) {
      final faltando = <String>[
        if (state.rascunho.nome.trim().isEmpty) 'Nome',
        if (state.rascunho.idade.trim().isEmpty) 'Idade',
        if (state.rascunho.alinhamento.trim().isEmpty) 'Alinhamento',
        if (state.rascunho.peso.trim().isEmpty) 'Peso',
        if (state.rascunho.altura.trim().isEmpty) 'Altura',
      ];
      emit(
        state.copyWith(
          erro: state.primeiroErroObrigatorio ??
              'Preencha antes de finalizar: ${faltando.join(', ')}.',
        ),
      );
      return null;
    }

    emit(state.copyWith(salvando: true, limparErro: true));
    try {
      final calc = await _calculator.calcular(state.rascunho);
      final itensIniciais = state.rascunho.itens.isNotEmpty
          ? state.rascunho.itens
          : <ItemInventarioFicha>[
              const ItemInventarioFicha(id: 'mochila', equipado: true),
              const ItemInventarioFicha(id: 'saco_de_dormir', equipado: false),
              const ItemInventarioFicha(id: 'traje_de_viajante', equipado: true),
              for (final raw in state.origemSelecionada?.items ?? const [])
                if (raw is Map && raw['id'] is String && (raw['id'] as String).isNotEmpty)
                  ItemInventarioFicha(id: raw['id'] as String, equipado: false),
            ];
      final finalFicha = state.rascunho.copyWith(
        nome: state.rascunho.nome.trim(),
        itens: itensIniciais,
        pvAtual: calc.pvMax.total,
        pmAtual: calc.pmMax.total,
      );
      await _storage.salvar(finalFicha);
      emit(state.copyWith(salvando: false, rascunho: finalFicha, calculada: calc));
      return finalFicha;
    } catch (_) {
      emit(
        state.copyWith(
          salvando: false,
          erro: 'Não foi possível salvar a ficha no aparelho. Tente novamente.',
        ),
      );
      return null;
    }
  }
}

String _normalizarTexto(String input) {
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
