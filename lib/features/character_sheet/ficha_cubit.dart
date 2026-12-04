import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/rules/aprendizado_magia_service.dart';
import '../../core/rules/character_calculator.dart';
import '../../core/rules/condition_engine.dart';
import '../../core/rules/models/calculo_models.dart';
import '../../core/rules/models/personagem_ficha.dart';
import '../../core/rules/vital_resources_service.dart';
import '../../data/compendium/compendium_repository.dart';
import '../../data/compendium/models/compendium_models.dart';
import '../../data/storage/personagem_storage_repository.dart';

class FichaState {
  final bool carregando;
  final PersonagemFicha ficha;
  final FichaCalculada? calculada;
  final RacaEntry? raca;
  final List<ClasseEntry> classesEntries;
  final OrigemEntry? origem;
  final DivindadeEntry? divindade;
  final List<MagiaEntry> magiasConhecidas;
  final List<ArmaEntry> armasEquipadas;
  final ArmaduraEntry? armaduraEquipada;
  final EscudoEntry? escudoEquipado;
  final Map<String, ItemEntry> itensCatalogo;
  final List<CondicaoEntry> todasCondicoes;
  final List<ClasseEntry> todasClassesCatalogo;
  final List<PoderEntry> todosPoderesCatalogo;
  final List<MagiaEntry> todasMagiasCatalogo;
  final List<ArmaEntry> todasArmasCatalogo;
  final List<ArmaduraEntry> todasArmadurasCatalogo;
  final List<EscudoEntry> todosEscudosCatalogo;
  final List<MelhoriaEntry> todasMelhoriasCatalogo;
  final List<AtaqueCalculado> ataques;
  final Map<String, ValorCalculado> cdMagias;
  final String? mensagemFeedback;

  const FichaState({
    this.carregando = true,
    required this.ficha,
    this.calculada,
    this.raca,
    this.classesEntries = const [],
    this.origem,
    this.divindade,
    this.magiasConhecidas = const [],
    this.armasEquipadas = const [],
    this.armaduraEquipada,
    this.escudoEquipado,
    this.itensCatalogo = const {},
    this.todasCondicoes = const [],
    this.todasClassesCatalogo = const [],
    this.todosPoderesCatalogo = const [],
    this.todasMagiasCatalogo = const [],
    this.todasArmasCatalogo = const [],
    this.todasArmadurasCatalogo = const [],
    this.todosEscudosCatalogo = const [],
    this.todasMelhoriasCatalogo = const [],
    this.ataques = const [],
    this.cdMagias = const {},
    this.mensagemFeedback,
  });

  int get pvAtual => ficha.pvAtual ?? calculada?.pvMax.total ?? 0;
  int get pvTemporario => ficha.pvTemporario;
  int get pmAtual => ficha.punicaoDivinaAtiva
      ? 0
      : (ficha.pmAtual ?? calculada?.pmMax.total ?? 0);
  int get pmTemporario => ficha.punicaoDivinaAtiva ? 0 : ficha.pmTemporario;
  bool get punicaoDivinaAtiva => ficha.punicaoDivinaAtiva;
  int get limitePmMagia => AprendizadoMagiaService.calcularLimitePm(ficha);

  double get cargaAtual => calculada?.cargaAtual ?? 0.0;

  FichaState copyWith({
    bool? carregando,
    PersonagemFicha? ficha,
    FichaCalculada? calculada,
    RacaEntry? raca,
    List<ClasseEntry>? classesEntries,
    OrigemEntry? origem,
    DivindadeEntry? divindade,
    List<MagiaEntry>? magiasConhecidas,
    List<ArmaEntry>? armasEquipadas,
    ArmaduraEntry? armaduraEquipada,
    bool limparArmadura = false,
    EscudoEntry? escudoEquipado,
    bool limparEscudo = false,
    Map<String, ItemEntry>? itensCatalogo,
    List<CondicaoEntry>? todasCondicoes,
    List<ClasseEntry>? todasClassesCatalogo,
    List<PoderEntry>? todosPoderesCatalogo,
    List<MagiaEntry>? todasMagiasCatalogo,
    List<ArmaEntry>? todasArmasCatalogo,
    List<ArmaduraEntry>? todasArmadurasCatalogo,
    List<EscudoEntry>? todosEscudosCatalogo,
    List<MelhoriaEntry>? todasMelhoriasCatalogo,
    List<AtaqueCalculado>? ataques,
    Map<String, ValorCalculado>? cdMagias,
    String? mensagemFeedback,
    bool limparFeedback = false,
  }) {
    return FichaState(
      carregando: carregando ?? this.carregando,
      ficha: ficha ?? this.ficha,
      calculada: calculada ?? this.calculada,
      raca: raca ?? this.raca,
      classesEntries: classesEntries ?? this.classesEntries,
      origem: origem ?? this.origem,
      divindade: divindade ?? this.divindade,
      magiasConhecidas: magiasConhecidas ?? this.magiasConhecidas,
      armasEquipadas: armasEquipadas ?? this.armasEquipadas,
      armaduraEquipada: limparArmadura
          ? null
          : (armaduraEquipada ?? this.armaduraEquipada),
      escudoEquipado:
          limparEscudo ? null : (escudoEquipado ?? this.escudoEquipado),
      itensCatalogo: itensCatalogo ?? this.itensCatalogo,
      todasCondicoes: todasCondicoes ?? this.todasCondicoes,
      todasClassesCatalogo: todasClassesCatalogo ?? this.todasClassesCatalogo,
      todosPoderesCatalogo: todosPoderesCatalogo ?? this.todosPoderesCatalogo,
      todasMagiasCatalogo: todasMagiasCatalogo ?? this.todasMagiasCatalogo,
      todasArmasCatalogo: todasArmasCatalogo ?? this.todasArmasCatalogo,
      todasArmadurasCatalogo:
          todasArmadurasCatalogo ?? this.todasArmadurasCatalogo,
      todosEscudosCatalogo: todosEscudosCatalogo ?? this.todosEscudosCatalogo,
      todasMelhoriasCatalogo:
          todasMelhoriasCatalogo ?? this.todasMelhoriasCatalogo,
      ataques: ataques ?? this.ataques,
      cdMagias: cdMagias ?? this.cdMagias,
      mensagemFeedback:
          limparFeedback ? null : (mensagemFeedback ?? this.mensagemFeedback),
    );
  }
}

/// Cubit fino da Ficha Viva: recalcula via CharacterCalculator e persiste via PersonagemStorageRepository.
class FichaCubit extends Cubit<FichaState> {
  final CompendiumRepository _compendium;
  final CharacterCalculator _calculator;
  final PersonagemStorageRepository _storage;

  FichaCubit({
    required PersonagemFicha fichaInicial,
    required CompendiumRepository compendium,
    required CharacterCalculator calculator,
    required PersonagemStorageRepository storage,
  })  : _compendium = compendium,
        _calculator = calculator,
        _storage = storage,
        super(FichaState(ficha: fichaInicial));

  Future<void> carregar() async {
    emit(state.copyWith(carregando: true, limparFeedback: true));
    final ficha = state.ficha;
    final calc = await _calculator.calcular(ficha);
    final raca =
        ficha.racaId != null ? await _compendium.obterRaca(ficha.racaId!) : null;
    final origem = ficha.origemId != null
        ? await _compendium.obterOrigem(ficha.origemId!)
        : null;
    final divindade = ficha.divindadeId != null
        ? await _compendium.obterDivindade(ficha.divindadeId!)
        : null;

    final classesEntries = <ClasseEntry>[];
    for (final c in ficha.classes) {
      final entry = await _compendium.obterClasse(c.classeId);
      if (entry != null) classesEntries.add(entry);
    }

    final todasMagias = await _compendium.listarMagias();
    final magiasSet = <String>{
      ...ficha.magiasConhecidasIds,
      ...ficha.magiasConcedidasIds,
    };
    final magias = todasMagias.where((m) => magiasSet.contains(m.id)).toList();

    final todasArmas = await _compendium.listarArmas();
    final armasSet = ficha.armasIds.toSet();
    final armas = todasArmas.where((a) => armasSet.contains(a.id)).toList();

    final todasArmaduras = await _compendium.listarArmaduras();
    final armadura = ficha.armaduraId != null
        ? todasArmaduras.where((a) => a.id == ficha.armaduraId).firstOrNull
        : null;
    final todosEscudos = await _compendium.listarEscudos();
    final escudo = ficha.escudoId != null
        ? todosEscudos.where((e) => e.id == ficha.escudoId).firstOrNull
        : null;
    final todosItens = await _compendium.listarItens();
    final itensCatalogo = {for (final i in todosItens) i.id: i};
    final condicoes = await _compendium.listarCondicoes();
    final todasClasses = await _compendium.listarClasses();
    final todosPoderes = await _compendium.listarPoderes();
    final todasMelhorias = await _compendium.listarMelhorias();

    emit(
      state.copyWith(
        carregando: false,
        calculada: calc,
        raca: raca,
        classesEntries: classesEntries,
        origem: origem,
        divindade: divindade,
        magiasConhecidas: magias,
        armasEquipadas: armas,
        armaduraEquipada: armadura,
        limparArmadura: armadura == null,
        escudoEquipado: escudo,
        limparEscudo: escudo == null,
        itensCatalogo: itensCatalogo,
        todasCondicoes: condicoes,
        todasClassesCatalogo: todasClasses,
        todosPoderesCatalogo: todosPoderes,
        todasMagiasCatalogo: todasMagias,
        todasArmasCatalogo: todasArmas,
        todasArmadurasCatalogo: todasArmaduras,
        todosEscudosCatalogo: todosEscudos,
        todasMelhoriasCatalogo: todasMelhorias,
        ataques: _montarAtaques(ficha, calc, armas),
        cdMagias: _montarCdMagias(ficha, calc),
      ),
    );
  }

  List<AtaqueCalculado> _montarAtaques(
    PersonagemFicha ficha,
    FichaCalculada calc,
    List<ArmaEntry> armasEntries,
  ) {
    final porId = {for (final a in armasEntries) a.id: a};
    final out = <AtaqueCalculado>[];
    for (final item in ficha.armas) {
      final entry = porId[item.id];
      if (entry != null) {
        out.add(_calculator.calcularAtaqueArma(ficha, calc, entry, item: item));
      }
    }
    return out;
  }

  Map<String, ValorCalculado> _montarCdMagias(
    PersonagemFicha ficha,
    FichaCalculada calc,
  ) {
    final out = <String, ValorCalculado>{};
    for (final c in ficha.classes) {
      final regra = AprendizadoMagiaService.regraParaClasse(
        classeId: c.classeId,
        caminhoArcanista: c.caminho,
        linhagemFeiticeiro: ficha.linhagemFeiticeiro,
      );
      if (regra != null) {
        out[regra.atributoChave] =
            _calculator.calcularCdMagia(ficha, calc, regra.atributoChave);
      }
    }
    if (ficha.magiasConcedidasIds.isNotEmpty && !out.containsKey('CAR')) {
      out['CAR (Raça/Devoção)'] =
          _calculator.calcularCdMagia(ficha, calc, 'CAR');
    }
    return out;
  }

  List<MagiaEntry> _magiasParaFicha(PersonagemFicha ficha) {
    if (state.todasMagiasCatalogo.isEmpty) return state.magiasConhecidas;
    final magiasSet = <String>{
      ...ficha.magiasConhecidasIds,
      ...ficha.magiasConcedidasIds,
    };
    return state.todasMagiasCatalogo
        .where((m) => magiasSet.contains(m.id))
        .toList();
  }

  Future<void> _persistirERecalcular(
    PersonagemFicha novaFicha, {
    String? feedback,
  }) async {
    final calc = await _calculator.calcular(novaFicha);
    await _storage.salvar(novaFicha);
    final armas = state.todasArmasCatalogo.isEmpty
        ? state.armasEquipadas
        : state.todasArmasCatalogo
            .where((a) => novaFicha.armasIds.contains(a.id))
            .toList(growable: false);
    final armadura = novaFicha.armaduraId == null
        ? null
        : (state.todasArmadurasCatalogo.isEmpty
            ? state.armaduraEquipada
            : state.todasArmadurasCatalogo
                .where((a) => a.id == novaFicha.armaduraId)
                .firstOrNull);
    final escudo = novaFicha.escudoId == null
        ? null
        : (state.todosEscudosCatalogo.isEmpty
            ? state.escudoEquipado
            : state.todosEscudosCatalogo
                .where((e) => e.id == novaFicha.escudoId)
                .firstOrNull);
    emit(
      state.copyWith(
        ficha: novaFicha,
        calculada: calc,
        magiasConhecidas: _magiasParaFicha(novaFicha),
        armasEquipadas: armas,
        armaduraEquipada: armadura,
        limparArmadura: armadura == null,
        escudoEquipado: escudo,
        limparEscudo: escudo == null,
        ataques: _montarAtaques(novaFicha, calc, armas),
        cdMagias: _montarCdMagias(novaFicha, calc),
        mensagemFeedback: feedback,
        limparFeedback: feedback == null,
      ),
    );
  }

  Future<void> ajustarPv(int delta) async {
    final pvMax = state.calculada?.pvMax.total ?? 1;
    final res = VitalResourcesService.ajustarPv(
      pvAtual: state.pvAtual,
      pvTemporario: state.pvTemporario,
      pvMax: pvMax,
      delta: delta,
    );
    await _persistirERecalcular(
      state.ficha.copyWith(
        pvAtual: res.atual,
        pvTemporario: res.temporario,
      ),
    );
  }

  Future<void> definirPvTemporario(int valor) async {
    final ajustado = valor < 0 ? 0 : valor;
    await _persistirERecalcular(
      state.ficha.copyWith(pvTemporario: ajustado),
    );
  }

  Future<void> ajustarPm(int delta) async {
    final pmMax = state.calculada?.pmMax.total ?? 0;
    final res = VitalResourcesService.ajustarPm(
      pmAtual: state.pmAtual,
      pmTemporario: state.pmTemporario,
      pmMax: pmMax,
      delta: delta,
      punicaoDivinaAtiva: state.punicaoDivinaAtiva,
    );
    if (res.bloqueado) {
      emit(state.copyWith(mensagemFeedback: res.motivoBloqueio));
      return;
    }
    await _persistirERecalcular(
      state.ficha.copyWith(
        pmAtual: res.atual,
        pmTemporario: res.temporario,
      ),
    );
  }

  Future<void> definirPmTemporario(int valor) async {
    if (state.punicaoDivinaAtiva && valor > 0) {
      emit(
        state.copyWith(
          mensagemFeedback:
              'Punição Divina ativa: não é possível receber PM temporários.',
        ),
      );
      return;
    }
    final ajustado = valor < 0 ? 0 : valor;
    await _persistirERecalcular(
      state.ficha.copyWith(pmTemporario: ajustado),
    );
  }

  Future<void> gastarPmManual(
    String nomePoder,
    int custo, {
    bool incluirCustoCondicoes = true,
  }) async {
    final pmMax = state.calculada?.pmMax.total ?? 0;
    final extraCond = incluirCustoCondicoes
        ? (state.calculada?.bonusCustoPmCondicoes ?? 0)
        : 0;
    final custoTotal = custo + extraCond;
    final res = VitalResourcesService.ajustarPm(
      pmAtual: state.pmAtual,
      pmTemporario: state.pmTemporario,
      pmMax: pmMax,
      delta: -custoTotal,
      punicaoDivinaAtiva: state.punicaoDivinaAtiva,
      exigirSuficiente: true,
    );
    if (res.bloqueado) {
      emit(
        state.copyWith(
          mensagemFeedback: res.motivoBloqueio ??
              'PM insuficiente para $nomePoder (precisa de $custoTotal PM, você tem ${state.pmAtual}).',
        ),
      );
      return;
    }
    await _persistirERecalcular(
      state.ficha.copyWith(
        pmAtual: res.atual,
        pmTemporario: res.temporario,
      ),
      feedback: extraCond > 0
          ? '$nomePoder ativado (-$custoTotal PM, inclui +$extraCond Alquebrado).'
          : '$nomePoder ativado (-$custoTotal PM).',
    );
  }

  Future<void> descansar(CondicaoDescanso condicao) async {
    final pvMax = state.calculada?.pvMax.total ?? state.pvAtual;
    final pmMax = state.calculada?.pmMax.total ?? state.pmAtual;
    final tinhaTemp = state.pvTemporario > 0 || state.pmTemporario > 0;
    final res = VitalResourcesService.calcularDescanso(
      nivelTotal: state.ficha.nivelTotal,
      condicao: condicao,
      pvAtual: state.pvAtual,
      pvMax: pvMax,
      pmAtual: state.pmAtual,
      pmMax: pmMax,
      punicaoDivinaAtiva: state.punicaoDivinaAtiva,
    );

    final partes = <String>[
      if (condicao == CondicaoDescanso.completo)
        'PV e PM restaurados ao máximo'
      else
        'Descanso ${condicao.rotulo}: +${res.pvRecuperado} PV, +${res.pmRecuperado} PM',
      if (res.pmBloqueadoPorPunicao) 'PM bloqueado (Punição Divina)',
      if (tinhaTemp) 'pontos temporários zerados',
    ];

    await _persistirERecalcular(
      state.ficha.copyWith(
        pvAtual: res.novoPvAtual,
        pmAtual: res.novoPmAtual,
        pvTemporario: res.novoPvTemporario,
        pmTemporario: res.novoPmTemporario,
      ),
      feedback: '${partes.join(' • ')}.',
    );
  }

  Future<void> descansoCompleto() => descansar(CondicaoDescanso.completo);

  Future<void> alternarPunicaoDivina() async {
    final ativar = !state.punicaoDivinaAtiva;
    if (ativar) {
      await _persistirERecalcular(
        state.ficha.copyWith(
          punicaoDivinaAtiva: true,
          pmAtual: 0,
          pmTemporario: 0,
        ),
        feedback:
            'Punição Divina aplicada: PM zerados e poderes concedidos suspensos.',
      );
    } else {
      await _persistirERecalcular(
        state.ficha.copyWith(punicaoDivinaAtiva: false),
        feedback:
            'Punição Divina revogada: recuperação de PM e poderes concedidos reativados.',
      );
    }
  }

  Future<void> alternarToggleCombate(String poderId) async {
    final mapa = Map<String, bool>.from(state.ficha.poderesAtivosToggles);
    mapa[poderId] = !(mapa[poderId] == true);
    await _persistirERecalcular(state.ficha.copyWith(poderesAtivosToggles: mapa));
  }

  String? proximaEscalacaoCondicao(String condicaoId) {
    final entry = state.todasCondicoes
        .where((c) => c.id == condicaoId)
        .firstOrNull;
    return ConditionEngine.escalonaPara(condicaoId, entry: entry);
  }

  Future<void> alternarCondicao(String condicaoId) async {
    final lista = List<String>.from(state.ficha.condicoesAtivasIds);
    final removendo = lista.contains(condicaoId);
    if (removendo) {
      lista.remove(condicaoId);
    } else {
      lista.add(condicaoId);
    }
    await _persistirERecalcular(state.ficha.copyWith(condicoesAtivasIds: lista));
  }

  Future<void> escalonarCondicao(
    String condicaoAtualId,
    String destinoId,
  ) async {
    final lista = List<String>.from(state.ficha.condicoesAtivasIds)
      ..remove(condicaoAtualId);
    if (!lista.contains(destinoId)) {
      lista.add(destinoId);
    }
    final catalogo = {for (final c in state.todasCondicoes) c.id: c};
    final nomeDestino =
        ConditionEngine.nomeCondicao(destinoId, catalogo: catalogo);
    await _persistirERecalcular(
      state.ficha.copyWith(condicoesAtivasIds: lista),
      feedback: 'Condição escalonada para $nomeDestino.',
    );
  }

  Future<void> adicionarEfeitoTemporario(EfeitoTemporarioFicha efeito) async {
    final lista = [...state.ficha.efeitosTemporarios, efeito];
    await _persistirERecalcular(
      state.ficha.copyWith(efeitosTemporarios: lista),
      feedback: 'Efeito "${efeito.nome}" adicionado.',
    );
  }

  Future<void> atualizarEfeitoTemporario(EfeitoTemporarioFicha efeito) async {
    final lista = state.ficha.efeitosTemporarios
        .map((e) => e.id == efeito.id ? efeito : e)
        .toList(growable: false);
    await _persistirERecalcular(
      state.ficha.copyWith(efeitosTemporarios: lista),
      feedback: 'Efeito "${efeito.nome}" atualizado.',
    );
  }

  Future<void> alternarEfeitoTemporario(String efeitoId) async {
    final lista = state.ficha.efeitosTemporarios
        .map((e) => e.id == efeitoId ? e.copyWith(ativo: !e.ativo) : e)
        .toList(growable: false);
    await _persistirERecalcular(
      state.ficha.copyWith(efeitosTemporarios: lista),
    );
  }

  Future<void> removerEfeitoTemporario(String efeitoId) async {
    final lista = state.ficha.efeitosTemporarios
        .where((e) => e.id != efeitoId)
        .toList(growable: false);
    await _persistirERecalcular(
      state.ficha.copyWith(efeitosTemporarios: lista),
    );
  }

  Future<void> limparEfeitosTemporarios() async {
    await _persistirERecalcular(
      state.ficha.copyWith(efeitosTemporarios: const []),
      feedback: 'Efeitos temporários removidos.',
    );
  }

  Future<void> ajustarBonusManualDefesa(int novoValor) async {
    await _persistirERecalcular(
      state.ficha.copyWith(bonusManualDefesa: novoValor),
    );
  }

  Future<void> ajustarBonusManuais({int? defesa, int? pv, int? pm}) async {
    await _persistirERecalcular(
      state.ficha.copyWith(
        bonusManualDefesa: defesa,
        bonusManualPv: pv,
        bonusManualPm: pm,
      ),
    );
  }

  Future<void> ajustarBonusManualPericia(String periciaId, int valor) async {
    final mapa = Map<String, int>.from(state.ficha.bonusManualPericias);
    if (valor == 0) {
      mapa.remove(periciaId);
    } else {
      mapa[periciaId] = valor;
    }
    await _persistirERecalcular(
      state.ficha.copyWith(bonusManualPericias: mapa),
    );
  }

  /// Verifica se o treino da perícia vem obrigatoriamente de classe, origem ou INT.
  bool periciaEhObrigatoria(String periciaId) =>
      state.ficha.periciasOrigemIds.contains(periciaId) ||
      state.ficha.periciasInteligenciaIds.contains(periciaId) ||
      state.ficha.classes.any((c) => c.periciasEscolhidasIds.contains(periciaId));

  /// Alterna treino livre da perícia, protegendo perícias iniciais da classe/origem.
  Future<void> alternarTreinoPericia(String periciaId) async {
    if (periciaEhObrigatoria(periciaId)) {
      emit(
        state.copyWith(
          mensagemFeedback:
              'Perícia inicial da classe/origem não pode ser destreinada aqui.',
        ),
      );
      return;
    }
    final lista = List<String>.from(state.ficha.periciasTreinadasIds);
    final removendo = lista.contains(periciaId);
    if (removendo) {
      lista.remove(periciaId);
    } else {
      lista.add(periciaId);
    }
    await _persistirERecalcular(
      state.ficha.copyWith(periciasTreinadasIds: lista),
    );
  }

  Future<void> ajustarBonusManualAtributo(String sigla, int valor) async {
    final mapa = Map<String, int>.from(state.ficha.bonusManualAtributos);
    if (valor == 0) {
      mapa.remove(sigla);
    } else {
      mapa[sigla] = valor;
    }
    await _persistirERecalcular(
      state.ficha.copyWith(bonusManualAtributos: mapa),
    );
  }

  Future<void> ajustarBonusManualRd(int valor) async {
    await _persistirERecalcular(
      state.ficha.copyWith(bonusManualRd: valor < 0 ? 0 : valor),
    );
  }

  Future<void> ajustarBonusManualRdTipada(String tipo, int valor) async {
    final chave = tipo.trim().toLowerCase();
    if (chave.isEmpty) return;
    final mapa = Map<String, int>.from(state.ficha.bonusManualRdTipada);
    if (valor <= 0) {
      mapa.remove(chave);
    } else {
      mapa[chave] = valor;
    }
    await _persistirERecalcular(
      state.ficha.copyWith(bonusManualRdTipada: mapa),
    );
  }

  Future<void> alternarAcumularPenalidadesCondicoes(bool valor) async {
    await _persistirERecalcular(
      state.ficha.copyWith(acumularPenalidadesCondicoes: valor),
    );
  }

  Future<void> ajustarBonusManualCdMagia(int valor) async {
    await _persistirERecalcular(
      state.ficha.copyWith(bonusManualCdMagia: valor),
    );
  }

  /// Retorna aviso se a magia estiver acima do círculo máximo ou fora da tradição da ficha.
  String? avisoCompatibilidadeMagia(MagiaEntry magia) {
    final avisos = <String>[];
    var circuloMax = 0;
    for (final c in state.ficha.classes) {
      final maxC = AprendizadoMagiaService.circuloMaximoClasse(
        c.classeId,
        c.nivel,
      );
      if (maxC > circuloMax) circuloMax = maxC;
    }
    if (circuloMax > 0 && magia.circleNumber > circuloMax) {
      avisos.add('acima do $circuloMaxº círculo atual');
    }
    final permitidos =
        AprendizadoMagiaService.tiposPermitidosParaFicha(state.ficha);
    if (permitidos.isNotEmpty &&
        !permitidos.contains(magia.type.toLowerCase())) {
      avisos.add('tradição ${magia.tipoFormatado.toLowerCase()} fora da classe');
    }
    return avisos.isEmpty ? null : avisos.join(' • ');
  }

  Future<void> adicionarMagia(String magiaId) async {
    if (state.ficha.magiasConhecidasIds.contains(magiaId)) return;
    final novaLista = [...state.ficha.magiasConhecidasIds, magiaId];
    final nome = state.todasMagiasCatalogo
            .where((m) => m.id == magiaId)
            .firstOrNull
            ?.name ??
        magiaId;
    await _persistirERecalcular(
      state.ficha.copyWith(magiasConhecidasIds: novaLista),
      feedback: '$nome adicionada ao grimório.',
    );
  }

  Future<void> removerMagia(String magiaId) async {
    if (!state.ficha.magiasConhecidasIds.contains(magiaId)) return;
    final novaLista = state.ficha.magiasConhecidasIds
        .where((id) => id != magiaId)
        .toList(growable: false);
    final nome = state.todasMagiasCatalogo
            .where((m) => m.id == magiaId)
            .firstOrNull
            ?.name ??
        magiaId;
    await _persistirERecalcular(
      state.ficha.copyWith(magiasConhecidasIds: novaLista),
      feedback: '$nome removida do grimório.',
    );
  }

  Future<void> lancarMagia(MagiaEntry magia, int custoFinal) async {
    if (state.punicaoDivinaAtiva) {
      emit(
        state.copyWith(
          mensagemFeedback:
              'Punição Divina ativa: lançamento de magias bloqueado.',
        ),
      );
      return;
    }
    if (custoFinal <= 0) {
      emit(
        state.copyWith(
          mensagemFeedback: '${magia.name} lançada como Truque (0 PM).',
        ),
      );
      return;
    }
    await gastarPmManual(
      magia.name,
      custoFinal,
      incluirCustoCondicoes: false,
    );
  }

  Future<void> definirTibares(int valor) async {
    await _persistirERecalcular(
      state.ficha.copyWith(tibares: valor < 0 ? 0 : valor),
    );
  }

  Future<void> definirMoedas({int? tc, int? ts, int? to}) async {
    await _persistirERecalcular(
      state.ficha.copyWith(
        tibaresCobre: tc == null ? null : max(0, tc),
        tibares: ts == null ? null : max(0, ts),
        tibaresOuro: to == null ? null : max(0, to),
      ),
    );
  }

  Future<void> ajustarBonusManualDeslocamento(int valor) async {
    await _persistirERecalcular(
      state.ficha.copyWith(bonusManualDeslocamento: valor),
    );
  }

  Future<void> resolverEscolhaHook(String chave, dynamic valor) async {
    final hooks = Map<String, dynamic>.from(state.ficha.escolhasHooks);
    hooks[chave] = valor;
    await _persistirERecalcular(
      state.ficha.copyWith(escolhasHooks: hooks),
      feedback: 'Escolha aplicada.',
    );
  }

  Future<void> adicionarProficienciaExtra(String texto) async {
    final limpo = texto.trim();
    if (limpo.isEmpty || state.ficha.proficienciasExtras.contains(limpo)) {
      return;
    }
    await _persistirERecalcular(
      state.ficha.copyWith(
        proficienciasExtras: [...state.ficha.proficienciasExtras, limpo],
      ),
    );
  }

  Future<void> removerProficienciaExtra(String texto) async {
    if (!state.ficha.proficienciasExtras.contains(texto)) return;
    await _persistirERecalcular(
      state.ficha.copyWith(
        proficienciasExtras: state.ficha.proficienciasExtras
            .where((e) => e != texto)
            .toList(growable: false),
      ),
    );
  }

  Future<void> adicionarPoderExtra(String poderId) async {
    if (state.ficha.poderesExtrasIds.contains(poderId)) return;
    final nome = state.todosPoderesCatalogo
            .where((p) => p.id == poderId)
            .firstOrNull
            ?.name ??
        poderId;
    await _persistirERecalcular(
      state.ficha.copyWith(
        poderesExtrasIds: [...state.ficha.poderesExtrasIds, poderId],
      ),
      feedback: '$nome adicionado.',
    );
  }

  Future<void> removerPoderExtra(String poderId) async {
    if (!state.ficha.poderesExtrasIds.contains(poderId)) return;
    await _persistirERecalcular(
      state.ficha.copyWith(
        poderesExtrasIds: state.ficha.poderesExtrasIds
            .where((id) => id != poderId)
            .toList(growable: false),
      ),
      feedback: 'Poder removido.',
    );
  }

  Future<void> definirExperiencia(int xp) async {
    await _persistirERecalcular(
      state.ficha.copyWith(experienciaAtual: xp < 0 ? 0 : xp),
    );
  }

  Future<void> definirAnotacoes(String texto) async {
    await _persistirERecalcular(
      state.ficha.copyWith(anotacoes: texto),
    );
  }

  Future<void> adicionarArma(String armaId) async {
    final lista = [...state.ficha.armas, ItemInventarioFicha(id: armaId)];
    await _persistirERecalcular(state.ficha.copyWith(armas: lista));
  }

  Future<void> removerArma(int index) async {
    if (index < 0 || index >= state.ficha.armas.length) return;
    final lista = List<ItemInventarioFicha>.from(state.ficha.armas)
      ..removeAt(index);
    await _persistirERecalcular(state.ficha.copyWith(armas: lista));
  }

  Future<void> atualizarMelhoriasArma(
    int index,
    List<String> melhorias, {
    String? material,
  }) async {
    if (index < 0 || index >= state.ficha.armas.length) return;
    final lista = List<ItemInventarioFicha>.from(state.ficha.armas);
    lista[index] = lista[index].copyWith(
      melhorias: melhorias,
      materialEspecial: material,
      limparMaterialEspecial: material == null,
    );
    await _persistirERecalcular(state.ficha.copyWith(armas: lista));
  }

  Future<void> alternarEquipadoArma(int index) async {
    if (index < 0 || index >= state.ficha.armas.length) return;
    final lista = List<ItemInventarioFicha>.from(state.ficha.armas);
    lista[index] = lista[index].copyWith(equipado: !lista[index].equipado);
    await _persistirERecalcular(state.ficha.copyWith(armas: lista));
  }

  Future<void> selecionarArmadura(
    String? armaduraId, {
    List<String>? melhorias,
    String? material,
    bool limparMaterial = false,
  }) async {
    if (armaduraId == null) {
      await _persistirERecalcular(
        state.ficha.copyWith(
          limparArmadura: true,
          armaduraMelhorias: const [],
          limparArmaduraMaterial: true,
        ),
      );
      return;
    }
    final trocou = armaduraId != state.ficha.armaduraId;
    await _persistirERecalcular(
      state.ficha.copyWith(
        armaduraId: armaduraId,
        armaduraMelhorias: melhorias ?? (trocou ? const [] : null),
        armaduraMaterial: material,
        limparArmaduraMaterial: limparMaterial || (trocou && material == null),
      ),
    );
  }

  Future<void> selecionarEscudo(
    String? escudoId, {
    List<String>? melhorias,
    String? material,
    bool limparMaterial = false,
  }) async {
    if (escudoId == null) {
      await _persistirERecalcular(
        state.ficha.copyWith(
          limparEscudo: true,
          escudoMelhorias: const [],
          limparEscudoMaterial: true,
        ),
      );
      return;
    }
    final trocou = escudoId != state.ficha.escudoId;
    await _persistirERecalcular(
      state.ficha.copyWith(
        escudoId: escudoId,
        escudoMelhorias: melhorias ?? (trocou ? const [] : null),
        escudoMaterial: material,
        limparEscudoMaterial: limparMaterial || (trocou && material == null),
      ),
    );
  }

  Future<void> adicionarItem(String itemId) async {
    final idx = state.ficha.itens.indexWhere((i) => i.id == itemId);
    final lista = List<ItemInventarioFicha>.from(state.ficha.itens);
    if (idx >= 0) {
      lista[idx] = lista[idx].copyWith(quantidade: lista[idx].quantidade + 1);
    } else {
      final entry = state.itensCatalogo[itemId];
      final equipavel = entry?.category == 'vestuario' ||
          entry?.category == 'esoterico' ||
          entry?.category == 'ferramenta';
      lista.add(ItemInventarioFicha(id: itemId, equipado: equipavel));
    }
    await _persistirERecalcular(state.ficha.copyWith(itens: lista));
  }

  Future<void> removerItem(int index) async {
    if (index < 0 || index >= state.ficha.itens.length) return;
    final lista = List<ItemInventarioFicha>.from(state.ficha.itens)
      ..removeAt(index);
    await _persistirERecalcular(state.ficha.copyWith(itens: lista));
  }

  Future<void> atualizarMelhoriasItem(
    int index,
    List<String> melhorias, {
    String? material,
  }) async {
    if (index < 0 || index >= state.ficha.itens.length) return;
    final lista = List<ItemInventarioFicha>.from(state.ficha.itens);
    lista[index] = lista[index].copyWith(
      melhorias: melhorias,
      materialEspecial: material,
      limparMaterialEspecial: material == null,
    );
    await _persistirERecalcular(state.ficha.copyWith(itens: lista));
  }

  Future<void> alternarEquipadoItem(int index) async {
    if (index < 0 || index >= state.ficha.itens.length) return;
    final lista = List<ItemInventarioFicha>.from(state.ficha.itens);
    final novoEquipado = !lista[index].equipado;
    lista[index] = lista[index].copyWith(equipado: novoEquipado);
    final ehVestuario =
        state.itensCatalogo[lista[index].id]?.category == 'vestuario';
    final vestidosAtuais = state.calculada?.itensVestidosCount ?? 0;
    await _persistirERecalcular(
      state.ficha.copyWith(itens: lista),
      feedback: (novoEquipado && ehVestuario && vestidosAtuais >= 4)
          ? 'Atenção: limite oficial de 4 itens vestidos excedido.'
          : null,
    );
  }

  Future<void> ajustarQuantidadeItem(int index, int delta) async {
    if (index < 0 || index >= state.ficha.itens.length) return;
    final lista = List<ItemInventarioFicha>.from(state.ficha.itens);
    final novaQtd = lista[index].quantidade + delta;
    if (novaQtd <= 0) {
      lista.removeAt(index);
    } else {
      lista[index] = lista[index].copyWith(quantidade: novaQtd);
    }
    await _persistirERecalcular(state.ficha.copyWith(itens: lista));
  }

  /// Sobe 1 nível na classe informada (ou adiciona nova classe em multiclasse).
  Future<void> subirNivel({
    required String classeId,
    String? caminho,
    String? poderId,
    String? magiaId,
    String? aumentoAtributoSigla,
    List<String>? periciasMulticlasseIds,
  }) async {
    if (state.ficha.nivelTotal >= 20) return;

    final pvMaxAntes = state.calculada?.pvMax.total ?? 0;
    final pmMaxAntes = state.calculada?.pmMax.total ?? 0;

    final classes = List<NivelClasseFicha>.from(state.ficha.classes);
    final idx = classes.indexWhere((c) => c.classeId == classeId);
    if (idx >= 0) {
      final atual = classes[idx];
      classes[idx] = atual.copyWith(
        nivel: atual.nivel + 1,
        poderesEscolhidosIds: poderId != null && poderId.isNotEmpty
            ? [...atual.poderesEscolhidosIds, poderId]
            : atual.poderesEscolhidosIds,
      );
    } else {
      classes.add(
        NivelClasseFicha(
          classeId: classeId,
          nivel: 1,
          caminho: caminho,
          periciasEscolhidasIds: periciasMulticlasseIds ?? const [],
        ),
      );
    }

    final hooks = Map<String, dynamic>.from(state.ficha.escolhasHooks);
    if (poderId != null &&
        poderId.startsWith('aumento_de_atributo') &&
        aumentoAtributoSigla != null &&
        aumentoAtributoSigla.isNotEmpty) {
      final atualHook = hooks[poderId];
      final listaHook = atualHook is List
          ? atualHook.map((e) => e.toString()).toList()
          : (atualHook is String && atualHook.isNotEmpty
              ? [atualHook]
              : <String>[]);
      listaHook.add(aumentoAtributoSigla);
      hooks[poderId] = listaHook;
    }

    final magiasIds = List<String>.from(state.ficha.magiasConhecidasIds);
    if (magiaId != null &&
        magiaId.isNotEmpty &&
        !magiasIds.contains(magiaId)) {
      magiasIds.add(magiaId);
    }

    var novaFicha = state.ficha.copyWith(
      classes: classes,
      escolhasHooks: hooks,
      magiasConhecidasIds: magiasIds,
    );
    final calc = await _calculator.calcular(novaFicha);
    final deltaPv = max(0, calc.pvMax.total - pvMaxAntes);
    final deltaPm = max(0, calc.pmMax.total - pmMaxAntes);
    novaFicha = novaFicha.copyWith(
      pvAtual: min(calc.pvMax.total, state.pvAtual + deltaPv),
      pmAtual: min(calc.pmMax.total, state.pmAtual + deltaPm),
    );
    await _storage.salvar(novaFicha);

    final classesEntries = <ClasseEntry>[];
    for (final c in novaFicha.classes) {
      final entry = state.todasClassesCatalogo
              .where((e) => e.id == c.classeId)
              .firstOrNull ??
          await _compendium.obterClasse(c.classeId);
      if (entry != null) classesEntries.add(entry);
    }
    final magiasSet = <String>{
      ...novaFicha.magiasConhecidasIds,
      ...novaFicha.magiasConcedidasIds,
    };
    final magias = state.todasMagiasCatalogo
        .where((m) => magiasSet.contains(m.id))
        .toList();

    final nomeClasse = classesEntries
            .where((c) => c.id == classeId)
            .firstOrNull
            ?.name ??
        classeId;
    emit(
      state.copyWith(
        ficha: novaFicha,
        calculada: calc,
        classesEntries: classesEntries,
        magiasConhecidas: magias,
        ataques: _montarAtaques(novaFicha, calc, state.armasEquipadas),
        cdMagias: _montarCdMagias(novaFicha, calc),
        mensagemFeedback:
            'Nível ${novaFicha.nivelTotal} alcançado ($nomeClasse)!',
      ),
    );
  }
}
