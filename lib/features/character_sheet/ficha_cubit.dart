import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/rules/character_calculator.dart';
import '../../core/rules/models/calculo_models.dart';
import '../../core/rules/models/personagem_ficha.dart';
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
  final List<CondicaoEntry> todasCondicoes;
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
    this.todasCondicoes = const [],
    this.mensagemFeedback,
  });

  int get pvAtual => ficha.pvAtual ?? calculada?.pvMax.total ?? 0;
  int get pmAtual => ficha.pmAtual ?? calculada?.pmMax.total ?? 0;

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
    EscudoEntry? escudoEquipado,
    List<CondicaoEntry>? todasCondicoes,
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
      armaduraEquipada: armaduraEquipada ?? this.armaduraEquipada,
      escudoEquipado: escudoEquipado ?? this.escudoEquipado,
      todasCondicoes: todasCondicoes ?? this.todasCondicoes,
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
    final magiasSet = ficha.magiasConhecidasIds.toSet();
    final magias = todasMagias.where((m) => magiasSet.contains(m.id)).toList();

    final todasArmas = await _compendium.listarArmas();
    final armasSet = ficha.armasIds.toSet();
    final armas = todasArmas.where((a) => armasSet.contains(a.id)).toList();

    final armadura = ficha.armaduraId != null
        ? (await _compendium.listarArmaduras())
            .where((a) => a.id == ficha.armaduraId)
            .firstOrNull
        : null;
    final escudo = ficha.escudoId != null
        ? (await _compendium.listarEscudos())
            .where((e) => e.id == ficha.escudoId)
            .firstOrNull
        : null;
    final condicoes = await _compendium.listarCondicoes();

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
        escudoEquipado: escudo,
        todasCondicoes: condicoes,
      ),
    );
  }

  Future<void> _persistirERecalcular(
    PersonagemFicha novaFicha, {
    String? feedback,
  }) async {
    final calc = await _calculator.calcular(novaFicha);
    await _storage.salvar(novaFicha);
    emit(
      state.copyWith(
        ficha: novaFicha,
        calculada: calc,
        mensagemFeedback: feedback,
        limparFeedback: feedback == null,
      ),
    );
  }

  Future<void> ajustarPv(int delta) async {
    final pvMax = state.calculada?.pvMax.total ?? 1;
    final limiteMorte = min(-10, -(pvMax ~/ 2));
    final novoPv = (state.pvAtual + delta).clamp(limiteMorte, pvMax);
    await _persistirERecalcular(state.ficha.copyWith(pvAtual: novoPv));
  }

  Future<void> ajustarPm(int delta) async {
    final pmMax = state.calculada?.pmMax.total ?? 0;
    final novoPm = (state.pmAtual + delta).clamp(0, pmMax);
    await _persistirERecalcular(state.ficha.copyWith(pmAtual: novoPm));
  }

  Future<void> gastarPmManual(String nomePoder, int custo) async {
    if (state.pmAtual < custo) {
      emit(
        state.copyWith(
          mensagemFeedback:
              'PM insuficiente para $nomePoder (precisa de $custo PM, você tem ${state.pmAtual}).',
        ),
      );
      return;
    }
    final novoPm = state.pmAtual - custo;
    await _persistirERecalcular(
      state.ficha.copyWith(pmAtual: novoPm),
      feedback: '$nomePoder ativado (-$custo PM).',
    );
  }

  Future<void> descansoCompleto() async {
    final pvMax = state.calculada?.pvMax.total ?? state.pvAtual;
    final pmMax = state.calculada?.pmMax.total ?? state.pmAtual;
    await _persistirERecalcular(
      state.ficha.copyWith(pvAtual: pvMax, pmAtual: pmMax),
      feedback: 'PV e PM restaurados ao máximo.',
    );
  }

  Future<void> alternarToggleCombate(String poderId) async {
    final mapa = Map<String, bool>.from(state.ficha.poderesAtivosToggles);
    mapa[poderId] = !(mapa[poderId] == true);
    await _persistirERecalcular(state.ficha.copyWith(poderesAtivosToggles: mapa));
  }

  Future<void> alternarCondicao(String condicaoId) async {
    final lista = List<String>.from(state.ficha.condicoesAtivasIds);
    if (lista.contains(condicaoId)) {
      lista.remove(condicaoId);
    } else {
      lista.add(condicaoId);
    }
    await _persistirERecalcular(state.ficha.copyWith(condicoesAtivasIds: lista));
  }

  Future<void> ajustarBonusManualDefesa(int novoValor) async {
    await _persistirERecalcular(
      state.ficha.copyWith(bonusManualDefesa: novoValor),
    );
  }
}
