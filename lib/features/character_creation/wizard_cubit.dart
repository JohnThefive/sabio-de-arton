import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/rules/aprendizado_magia_service.dart';
import '../../core/rules/character_calculator.dart';
import '../../core/rules/models/calculo_models.dart';
import '../../core/rules/models/personagem_ficha.dart';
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
    'Personalização',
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

  // --- Proficiências da classe ---

  bool get proficienciaArmasMarciais {
    final weapons = classeSelecionada?.proficiencies['weapons'];
    return weapons is List && weapons.contains('marciais');
  }

  bool get proficienciaArmadurasPesadas {
    final armors = classeSelecionada?.proficiencies['armors'];
    return armors is List && armors.contains('pesadas');
  }

  bool get proficienciaArmadurasLeves => classeSelecionada?.id != 'arcanista';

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

  RegraMagiasIniciais? get regraMagias =>
      AprendizadoMagiaService.regraParaClasse(
        classeId: classeSelecionada?.id,
        caminhoArcanista: rascunho.classes.firstOrNull?.caminho,
      );

  bool get temTeurgistaMistico =>
      rascunho.poderesConcedidosIds.contains('teurgista_mistico');

  List<MagiaEntry> get magiasDisponiveisParaClasse {
    final regra = regraMagias;
    if (regra == null) return const [];
    if (temTeurgistaMistico) return magiasPrimeiroCirculo;
    return magiasPrimeiroCirculo.where(regra.aceitaMagia).toList(growable: false);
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

  bool get podeFinalizar =>
      rascunho.nome.trim().isNotEmpty &&
      rascunho.racaId != null &&
      rascunho.classes.isNotEmpty;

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
                  tibares: 24,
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
    emit(state.copyWith(etapaAtual: clamped, limparErro: true));
  }

  void avancar() => irParaEtapa(state.etapaAtual + 1);
  void voltar() => irParaEtapa(state.etapaAtual - 1);

  Future<void> _atualizarRascunho(PersonagemFicha novo) async {
    // Sincroniza `periciasTreinadasIds` com a união de todas as fontes válidas.
    final tempState = state.copyWith(rascunho: novo);
    final limiteInt =
        (await _calculator.calcular(novo)).atributos['INT']?.total ?? 0;
    final intValidas = novo.periciasInteligenciaIds
        .take(limiteInt > 0 ? limiteInt : 0)
        .toList(growable: false);

    final fichaAjustada = novo.copyWith(
      periciasInteligenciaIds: intValidas,
      periciasTreinadasIds: <String>{
        ...tempState.periciasFixasClasseIds,
        if (novo.periciaObrigatoriaEscolha != null)
          novo.periciaObrigatoriaEscolha!,
        ...(novo.classes.firstOrNull?.periciasEscolhidasIds ?? const <String>[]),
        ...intValidas,
        ...tempState.periciasExtrasRacaOrigemIds,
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
      ..remove('silfide_magias');

    final isGolem = racaId == 'golem';
    await _atualizarRascunho(
      state.rascunho.copyWith(
        racaId: racaId,
        atributosVariaveisRaca: const [],
        escolhasHooks: novasEscolhas,
        limparOrigem: isGolem,
        periciasOrigemIds: isGolem ? const [] : null,
        poderesOrigemIds: isGolem ? const [] : null,
      ),
    );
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
        ? (caminho ?? (mudouClasse ? 'bruxo' : (atual?.caminho ?? 'bruxo')))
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

    var novoRascunho = state.rascunho.copyWith(
      classes: [novoNivel],
      limparLinhagemFeiticeiro: caminhoEfetivo != 'feiticeiro',
      limparElementoDraconico: caminhoEfetivo != 'feiticeiro',
      periciaObrigatoriaEscolha: mudouClasse
          ? (opcoesObrig.isNotEmpty ? opcoesObrig.first : null)
          : state.rascunho.periciaObrigatoriaEscolha,
      limparPericiaObrigatoriaEscolha: mudouClasse && opcoesObrig.isEmpty,
      magiasConhecidasIds: mudouClasse ? const [] : state.rascunho.magiasConhecidasIds,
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
      novoRascunho = novoRascunho.copyWith(
        limparDivindade: true,
        poderesConcedidosIds: const [],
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
    final regra = AprendizadoMagiaService.regraParaClasse(
      classeId: 'arcanista',
      caminhoArcanista: caminho,
    );
    final magiasTrim = regra == null
        ? const <String>[]
        : state.rascunho.magiasConhecidasIds
            .take(regra.limiteInicial)
            .toList(growable: false);

    final isFeiticeiro = caminho == 'feiticeiro';
    await _atualizarRascunho(
      state.rascunho.copyWith(
        classes: [novoNivel],
        linhagemFeiticeiro: isFeiticeiro
            ? (state.rascunho.linhagemFeiticeiro ?? 'draconica')
            : null,
        limparLinhagemFeiticeiro: !isFeiticeiro,
        elementoDraconico: isFeiticeiro &&
                (state.rascunho.linhagemFeiticeiro ?? 'draconica') == 'draconica'
            ? (state.rascunho.elementoDraconico ?? 'fogo')
            : null,
        limparElementoDraconico: !isFeiticeiro,
        magiasConhecidasIds: magiasTrim,
      ),
    );
  }

  Future<void> definirLinhagemFeiticeiro(String linhagem) async {
    final isDraconica = linhagem == 'draconica';
    await _atualizarRascunho(
      state.rascunho.copyWith(
        linhagemFeiticeiro: linhagem,
        elementoDraconico: isDraconica
            ? (state.rascunho.elementoDraconico ?? 'fogo')
            : null,
        limparElementoDraconico: !isDraconica,
      ),
    );
  }

  Future<void> definirElementoDraconico(String elemento) async {
    await _atualizarRascunho(
      state.rascunho.copyWith(elementoDraconico: elemento),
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
    if (pericias.contains(periciaId)) {
      pericias.remove(periciaId);
    } else if (totalAtual < limite) {
      pericias.add(periciaId);
    }
    await _atualizarRascunho(
      state.rascunho.copyWith(periciasOrigemIds: pericias),
    );
  }

  Future<void> alternarBeneficioPoderOrigem(String poderId) async {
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

  void alternarModoEstritoDevocao(bool estrito) {
    emit(state.copyWith(modoEstritoDevocao: estrito, limparErro: true));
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
    final lista = List<String>.from(state.rascunho.armasIds);
    if (lista.contains(armaId)) {
      lista.remove(armaId);
    } else {
      lista.add(armaId);
    }
    await _atualizarRascunho(state.rascunho.copyWith(armasIds: lista));
  }

  /// Seleciona uma arma única para um slot por categoria ('simples' ou 'marciais').
  Future<void> selecionarArmaPorCategoria(String categoria, String? armaId) async {
    final idsDaCategoria = state.armas
        .where((a) => a.category.toLowerCase() == categoria.toLowerCase())
        .map((a) => a.id)
        .toSet();
    final lista = state.rascunho.armasIds
        .where((id) => !idsDaCategoria.contains(id))
        .toList();
    if (armaId != null) {
      lista.add(armaId);
    }
    await _atualizarRascunho(state.rascunho.copyWith(armasIds: lista));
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
    } else if (lista.length < regra.limiteInicial) {
      lista.add(magiaId);
    }
    await _atualizarRascunho(
      state.rascunho.copyWith(magiasConhecidasIds: lista),
    );
  }

  // --- Etapa 8: Personalização & Salvar ---

  void definirNome(String nome) =>
      emit(state.copyWith(rascunho: state.rascunho.copyWith(nome: nome)));

  void definirIdade(String idade) =>
      emit(state.copyWith(rascunho: state.rascunho.copyWith(idade: idade)));

  void definirAlinhamento(String alinhamento) => emit(
        state.copyWith(
          rascunho: state.rascunho.copyWith(alinhamento: alinhamento),
        ),
      );

  void definirPeso(String peso) =>
      emit(state.copyWith(rascunho: state.rascunho.copyWith(peso: peso)));

  void definirAltura(String altura) =>
      emit(state.copyWith(rascunho: state.rascunho.copyWith(altura: altura)));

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
      emit(
        state.copyWith(
          erro: 'Informe o nome e escolha ao menos Raça e Classe antes de salvar.',
        ),
      );
      return null;
    }

    emit(state.copyWith(salvando: true, limparErro: true));
    try {
      final calc = await _calculator.calcular(state.rascunho);
      final finalFicha = state.rascunho.copyWith(
        nome: state.rascunho.nome.trim(),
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
