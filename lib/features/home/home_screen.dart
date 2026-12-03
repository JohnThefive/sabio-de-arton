import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/rules/character_calculator.dart';
import '../../data/compendium/compendium_repository.dart';
import '../../data/storage/personagem_storage_repository.dart';
import '../../design/components/t20_components.dart';
import '../../design/theme/t20_tokens.dart';
import '../character_creation/wizard_cubit.dart';
import '../character_creation/wizard_screen.dart';
import '../character_sheet/ficha_cubit.dart';
import '../character_sheet/ficha_screen.dart';
import 'home_cubit.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  Future<void> _abrirNovoPersonagem(BuildContext context) async {
    final compendium = context.read<CompendiumRepository>();
    final calculator = context.read<CharacterCalculator>();
    final storage = context.read<PersonagemStorageRepository>();
    final homeCubit = context.read<HomeCubit>();

    final criado = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => WizardCubit(
            compendium: compendium,
            calculator: calculator,
            storage: storage,
          )..inicializar(),
          child: const WizardScreen(),
        ),
      ),
    );
    if (criado == true) {
      await homeCubit.carregar();
    }
  }

  Future<void> _abrirFicha(
    BuildContext context,
    PersonagemResumoItem item,
  ) async {
    final compendium = context.read<CompendiumRepository>();
    final calculator = context.read<CharacterCalculator>();
    final storage = context.read<PersonagemStorageRepository>();
    final homeCubit = context.read<HomeCubit>();

    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BlocProvider(
          create: (_) => FichaCubit(
            fichaInicial: item.ficha,
            compendium: compendium,
            calculator: calculator,
            storage: storage,
          )..carregar(),
          child: const FichaScreen(),
        ),
      ),
    );
    await homeCubit.carregar();
  }

  Future<void> _confirmarExclusao(
    BuildContext context,
    PersonagemResumoItem item,
  ) async {
    final homeCubit = context.read<HomeCubit>();
    final confirmar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Excluir personagem'),
        content: Text(
          'Tem certeza que deseja excluir "${item.ficha.nome}"? Essa ação não pode ser desfeita.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Excluir'),
          ),
        ],
      ),
    );
    if (confirmar == true) {
      await homeCubit.excluir(item.ficha.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final tokens = context.t20;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            const T20SvgIcon(
              assetPath: 'assets/branding/sabio-symbol-dark.svg',
              size: 28,
            ),
            const SizedBox(width: T20Space.sm),
            const Text('Sábio de Arton'),
          ],
        ),
      ),
      body: SafeArea(
        child: BlocBuilder<HomeCubit, HomeState>(
          builder: (context, state) {
            if (state.carregando) {
              return const Center(child: CircularProgressIndicator());
            }

            if (state.erro != null) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(T20Space.xl),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.error_outline,
                        size: 40,
                        color: Theme.of(context).colorScheme.error,
                      ),
                      const SizedBox(height: T20Space.md),
                      Text(
                        state.erro!,
                        textAlign: TextAlign.center,
                        style: tt.bodyMedium,
                      ),
                      const SizedBox(height: T20Space.md),
                      FilledButton(
                        onPressed: () => context.read<HomeCubit>().carregar(),
                        child: const Text('Tentar novamente'),
                      ),
                    ],
                  ),
                ),
              );
            }

            if (state.personagens.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(T20Space.xl),
                  child: T20SurfaceCard(
                    enfase: true,
                    padding: const EdgeInsets.all(T20Space.xl),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const T20SvgIcon(
                          assetPath: 'assets/branding/sabio-symbol-light.svg',
                          size: 56,
                        ),
                        const SizedBox(height: T20Space.lg),
                        Text(
                          'Nenhum personagem salvo',
                          style: tt.headlineSmall,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: T20Space.sm),
                        Text(
                          'Monte sua primeira ficha de Tormenta20 Edição Jogo do Ano com cálculos automáticos e 100% offline.',
                          style: tt.bodyMedium?.copyWith(color: tokens.textoSuave),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: T20Space.lg),
                        FilledButton.icon(
                          onPressed: () => _abrirNovoPersonagem(context),
                          icon: const Icon(Icons.add),
                          label: const Text('Criar personagem'),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }

            return ListView.separated(
              padding: const EdgeInsets.all(T20Space.lg),
              itemCount: state.personagens.length,
              separatorBuilder: (_, _) => const SizedBox(height: T20Space.md),
              itemBuilder: (context, index) {
                final item = state.personagens[index];
                final primaryClassId = item.ficha.classes.firstOrNull?.classeId;
                final pvAtual =
                    item.ficha.pvAtual ?? item.calculada.pvMax.total;
                final pmAtual =
                    item.ficha.pmAtual ?? item.calculada.pmMax.total;

                return T20SurfaceCard(
                  enfase: index == 0,
                  onTap: () => _abrirFicha(context, item),
                  semanticLabel:
                      'Abrir ficha de ${item.ficha.nome}, ${item.racaNome}, ${item.classeResumo}',
                  child: Row(
                    children: [
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: tokens.superficieAlt,
                          borderRadius: BorderRadius.circular(T20Radius.pequeno),
                          border: Border.all(
                            color: tokens.bordaSutil,
                            width: T20Stroke.sutil,
                          ),
                        ),
                        alignment: Alignment.center,
                        child: T20SvgIcon(
                          assetPath: primaryClassId != null
                              ? 'assets/icons/classes/$primaryClassId.svg'
                              : 'assets/branding/sabio-symbol-light.svg',
                          size: 28,
                          color: tokens.destaque,
                        ),
                      ),
                      const SizedBox(width: T20Space.md),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(item.ficha.nome, style: tt.titleLarge),
                            const SizedBox(height: T20Space.xs),
                            Text(
                              '${item.racaNome} • ${item.classeResumo}',
                              style: tt.bodySmall,
                            ),
                            const SizedBox(height: T20Space.sm),
                            Wrap(
                              spacing: T20Space.xs,
                              runSpacing: T20Space.xs,
                              children: [
                                T20Badge(
                                  texto:
                                      'PV $pvAtual/${item.calculada.pvMax.total}',
                                ),
                                T20Badge(
                                  texto:
                                      'PM $pmAtual/${item.calculada.pmMax.total}',
                                  tom: T20BadgeTom.magia,
                                ),
                                T20Badge(
                                  texto: 'Defesa ${item.calculada.defesa.total}',
                                  tom: T20BadgeTom.destaque,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: 'Excluir personagem',
                        onPressed: () => _confirmarExclusao(context, item),
                        icon: const Icon(Icons.delete_outline),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: BlocSelector<HomeCubit, HomeState, bool>(
        selector: (s) => !s.carregando && s.personagens.isNotEmpty,
        builder: (context, mostrarFab) {
          if (!mostrarFab) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: () => _abrirNovoPersonagem(context),
            icon: const Icon(Icons.add),
            label: const Text('Criar personagem'),
          );
        },
      ),
    );
  }
}
