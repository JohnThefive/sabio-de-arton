import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/rules/character_calculator.dart';
import '../../core/rules/models/calculo_models.dart';
import '../../core/rules/models/personagem_ficha.dart';
import '../../data/compendium/compendium_repository.dart';
import '../../data/storage/personagem_storage_repository.dart';

class PersonagemResumoItem {
  final PersonagemFicha ficha;
  final FichaCalculada calculada;
  final String racaNome;
  final String classeResumo;

  const PersonagemResumoItem({
    required this.ficha,
    required this.calculada,
    required this.racaNome,
    required this.classeResumo,
  });
}

class HomeState {
  final bool carregando;
  final List<PersonagemResumoItem> personagens;
  final String? erro;

  const HomeState({
    this.carregando = false,
    this.personagens = const [],
    this.erro,
  });

  HomeState copyWith({
    bool? carregando,
    List<PersonagemResumoItem>? personagens,
    String? erro,
    bool limparErro = false,
  }) {
    return HomeState(
      carregando: carregando ?? this.carregando,
      personagens: personagens ?? this.personagens,
      erro: limparErro ? null : (erro ?? this.erro),
    );
  }
}

class HomeCubit extends Cubit<HomeState> {
  final PersonagemStorageRepository _storage;
  final CompendiumRepository _compendium;
  final CharacterCalculator _calculator;

  HomeCubit({
    required PersonagemStorageRepository storage,
    required CompendiumRepository compendium,
    required CharacterCalculator calculator,
  })  : _storage = storage,
        _compendium = compendium,
        _calculator = calculator,
        super(const HomeState(carregando: true));

  Future<void> carregar() async {
    emit(state.copyWith(carregando: true, limparErro: true));
    try {
      final fichas = await _storage.listarTodos();
      final itens = <PersonagemResumoItem>[];

      for (final ficha in fichas) {
        final calculada = await _calculator.calcular(ficha);
        final raca = ficha.racaId != null
            ? await _compendium.obterRaca(ficha.racaId!)
            : null;
        final classesPartes = <String>[];
        for (final c in ficha.classes) {
          final entry = await _compendium.obterClasse(c.classeId);
          classesPartes.add('${entry?.name ?? c.classeId} ${c.nivel}');
        }
        itens.add(
          PersonagemResumoItem(
            ficha: ficha,
            calculada: calculada,
            racaNome: raca?.name ?? 'Sem raça',
            classeResumo: classesPartes.isEmpty
                ? 'Sem classe'
                : classesPartes.join(' / '),
          ),
        );
      }

      emit(state.copyWith(carregando: false, personagens: itens));
    } catch (e) {
      emit(
        state.copyWith(
          carregando: false,
          erro: 'Não foi possível carregar os personagens salvos. Tente novamente.',
        ),
      );
    }
  }

  Future<void> excluir(String id) async {
    await _storage.excluir(id);
    await carregar();
  }
}
