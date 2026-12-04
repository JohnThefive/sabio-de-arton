import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/rules/regras_atributos.dart';
import '../../../data/compendium/models/compendium_models.dart';
import '../../../design/components/t20_components.dart';
import '../../../design/theme/t20_tokens.dart';
import '../wizard_cubit.dart';
import 'seletores_t20_modals.dart';

/// Resumo temático de cada classe do Tormenta20 Edição Jogo do Ano.
const Map<String, String> _resumosClasses = {
  'arcanista':
      'Estudioso ou canalizador inato das forças místicas, capaz de dobrar a realidade através de magias arcanas.',
  'barbaro':
      'Guerreiro indomável das fronteiras que canaliza sua fúria primitiva para desferir golpes devastadores.',
  'bardo':
      'Artista viajante que combina música, inspiração, perícias versáteis e magias arcanas sutis.',
  'bucaneiro':
      'Duelista audaz e carismático que confia em reflexos rápidos, audácia e sorte para vencer.',
  'cacador':
      'Batedor implacável especializado em rastreamento, sobrevivência e abater presas marcadas.',
  'cavaleiro':
      'Defensor honrado de armadura pesada que protege aliados e enfrenta desafios com código de conduta.',
  'clerigo':
      'Servo devoto de uma divindade do Panteão, canalizando milagres divinos para curar, proteger ou punir.',
  'druida':
      'Guardião dos ermos que empunha magia divina da natureza e assume formas selvagens.',
  'guerreiro':
      'Mestre tático das armas e do campo de batalha, adaptável a qualquer estilo de combate.',
  'inventor':
      'Gênio criativo que substitui magia por engenhocas, alquimia, armas de fogo e itens superiores.',
  'ladino':
      'Especialista furtivo em infiltrações, armadilhas, perícias variadas e ataques furtivos precisos.',
  'lutador':
      'Artista marcial que transforma o próprio corpo em arma letal através de golpes rápidos e manobras.',
  'nobre':
      'Líder articulado e estrategista social que inspira aliados, impõe respeito e comanda recursos.',
  'paladino':
      'Campeão sagrado do bem que une vigor marcial, auras protetoras e bênçãos divinas.',
};

const Map<String, String> _atributosPrincipaisClasses = {
  'arcanista': 'Inteligência ou Carisma',
  'barbaro': 'Força',
  'bardo': 'Carisma',
  'bucaneiro': 'Destreza',
  'cacador': 'Força ou Destreza',
  'cavaleiro': 'Força',
  'clerigo': 'Sabedoria',
  'druida': 'Sabedoria',
  'guerreiro': 'Força ou Destreza',
  'inventor': 'Inteligência',
  'ladino': 'Destreza ou Inteligência',
  'lutador': 'Força',
  'nobre': 'Carisma',
  'paladino': 'Força e Carisma',
};

/// Etapa 2 — Lista vertical de classes que abre a tela de detalhes ao tocar.
class EtapaClasse extends StatelessWidget {
  const EtapaClasse({super.key, required this.state, required this.cubit});

  final WizardState state;
  final WizardCubit cubit;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    return ListView.separated(
      padding: const EdgeInsets.all(T20Space.lg),
      itemCount: state.classes.length,
      separatorBuilder: (_, _) => const SizedBox(height: T20Space.sm),
      itemBuilder: (context, i) {
        final classe = state.classes[i];
        final selected = state.classeSelecionada?.id == classe.id;
        final atributoPrincipal = _atributosPrincipaisClasses[classe.id];

        return T20SurfaceCard(
          enfase: selected,
          padding: const EdgeInsets.symmetric(
            horizontal: T20Space.md,
            vertical: T20Space.md,
          ),
          onTap: () => _abrirDetalhesClasse(context, classe),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: cs.primary,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: T20SvgIcon(
                  assetPath: T20AssetResolver.classeSvgPath(classe.id),
                  size: 24,
                  color: cs.onPrimary,
                ),
              ),
              const SizedBox(width: T20Space.md),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            classe.name,
                            style: textTheme.titleMedium?.copyWith(
                              color: selected ? cs.primary : cs.onSurface,
                            ),
                          ),
                        ),
                        if (selected) ...[
                          const SizedBox(width: T20Space.xs),
                          T20Badge(
                            texto: state.validarEtapa(1) != null
                                ? 'Pendência'
                                : 'Escolhida',
                            tom: state.validarEtapa(1) != null
                                ? T20BadgeTom.aviso
                                : T20BadgeTom.sucesso,
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'PV ${classe.initialHp} (+${classe.hpPerLevel}/nív) • PM ${classe.pmPerLevel} (+${classe.pmPerLevel}/nív)',
                      style: textTheme.bodySmall?.copyWith(
                        color: tokens.textoSuave,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                    if (atributoPrincipal != null)
                      Text(
                        'Atributo principal: $atributoPrincipal',
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.destaque,
                        ),
                      ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right,
                color: selected ? cs.primary : tokens.textoSuave,
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _abrirDetalhesClasse(
    BuildContext context,
    ClasseEntry classe,
  ) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: cubit,
          child: _TelaDetalheClasse(classe: classe),
        ),
      ),
    );
  }
}

class _TelaDetalheClasse extends StatelessWidget {
  const _TelaDetalheClasse({required this.classe});

  final ClasseEntry classe;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;
    final resumo = _resumosClasses[classe.id] ?? '';

    return BlocBuilder<WizardCubit, WizardState>(
      builder: (context, state) {
        final cubit = context.read<WizardCubit>();
        final selecionada = state.classeSelecionada?.id == classe.id;
        final weapons = classe.proficiencies['weapons'];
        final armors = classe.proficiencies['armors'];
        final temMarciais = weapons is List && weapons.contains('marciais');
        final temPesadas = armors is List && armors.contains('pesadas');
        final temLeves = classe.id != 'arcanista';
        final temEscudos = classe.proficiencies['shields'] == true;

        return Scaffold(
          appBar: AppBar(title: Text(classe.name)),
          body: SafeArea(
            child: Column(
              children: [
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.all(T20Space.lg),
                    children: [
                      T20SurfaceCard(
                        enfase: true,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 48,
                                  height: 48,
                                  decoration: BoxDecoration(
                                    color: cs.primary,
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: T20SvgIcon(
                                    assetPath:
                                        T20AssetResolver.classeSvgPath(classe.id),
                                    size: 26,
                                    color: cs.onPrimary,
                                  ),
                                ),
                                const SizedBox(width: T20Space.md),
                                Expanded(
                                  child: Wrap(
                                    spacing: T20Space.xs,
                                    runSpacing: T20Space.xs,
                                    children: [
                                      T20Badge(
                                        texto:
                                            'PV ${classe.initialHp} (+${classe.hpPerLevel}/nív)',
                                        tom: T20BadgeTom.erro,
                                      ),
                                      T20Badge(
                                        texto: 'PM +${classe.pmPerLevel}/nív',
                                        tom: T20BadgeTom.destaque,
                                      ),
                                      if (classe.isSpellcaster)
                                        const T20Badge(
                                          texto: 'Conjurador',
                                          tom: T20BadgeTom.magia,
                                        ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (resumo.isNotEmpty) ...[
                              const SizedBox(height: T20Space.md),
                              Text(
                                resumo,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: tokens.textoSuave,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: T20Space.lg),
                      T20Secao(
                        titulo: 'Proficiências',
                        child: Wrap(
                          spacing: T20Space.sm,
                          runSpacing: T20Space.sm,
                          children: [
                            const T20Badge(texto: 'Armas simples'),
                            if (temMarciais)
                              const T20Badge(
                                texto: 'Armas marciais',
                                tom: T20BadgeTom.destaque,
                              ),
                            if (temLeves)
                              const T20Badge(texto: 'Armaduras leves'),
                            if (temPesadas)
                              const T20Badge(
                                texto: 'Armaduras pesadas',
                                tom: T20BadgeTom.destaque,
                              ),
                            if (temEscudos)
                              const T20Badge(
                                texto: 'Escudos',
                                tom: T20BadgeTom.destaque,
                              ),
                          ],
                        ),
                      ),
                      if (classe.id == 'arcanista') ...[
                        const SizedBox(height: T20Space.lg),
                        _buildOpcoesArcanista(context, state, cubit),
                      ],
                      if (classe.id == 'bardo' || classe.id == 'druida') ...[
                        const SizedBox(height: T20Space.lg),
                        _buildEscolasMagiaClasse(context, state, cubit),
                      ],
                      if (_habilidadesVisiveis(classe).isNotEmpty) ...[
                        const SizedBox(height: T20Space.lg),
                        T20Secao(
                          titulo:
                              'Habilidades de classe (${_habilidadesVisiveis(classe).length})',
                          child: Column(
                            children: _habilidadesVisiveis(classe).map((id) {
                              final poder = state.resolverPoder(id);
                              return Padding(
                                padding: const EdgeInsets.only(
                                  bottom: T20Space.sm,
                                ),
                                child: T20SurfaceCard(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        poder?.name ?? _formatarId(id),
                                        style: textTheme.titleSmall?.copyWith(
                                          color: tokens.destaque,
                                        ),
                                      ),
                                      if (poder != null &&
                                          poder.description.isNotEmpty) ...[
                                        const SizedBox(height: T20Space.xs),
                                        Text(
                                          poder.description,
                                          style: textTheme.bodyMedium,
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                      if (classe.powers.isNotEmpty) ...[
                        const SizedBox(height: T20Space.lg),
                        T20SurfaceCard(
                          padding: EdgeInsets.zero,
                          child: ExpansionTile(
                            title: Text(
                              'Poderes de classe (${classe.powers.length})',
                              style: textTheme.titleSmall,
                            ),
                            subtitle: Text(
                              'Escolhidos a partir do 2º nível',
                              style: textTheme.bodySmall?.copyWith(
                                color: tokens.textoSuave,
                              ),
                            ),
                            childrenPadding: const EdgeInsets.fromLTRB(
                              T20Space.lg,
                              0,
                              T20Space.lg,
                              T20Space.lg,
                            ),
                            children: classe.powers.map((id) {
                              final poder = state.resolverPoder(id);
                              return Padding(
                                padding: const EdgeInsets.only(top: T20Space.sm),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      poder?.name ?? _formatarId(id),
                                      style: textTheme.titleSmall?.copyWith(
                                        color: tokens.destaque,
                                      ),
                                    ),
                                    if (poder != null &&
                                        poder.description.isNotEmpty) ...[
                                      const SizedBox(height: T20Space.xs),
                                      Text(
                                        poder.description,
                                        style: textTheme.bodySmall?.copyWith(
                                          color: tokens.textoSuave,
                                        ),
                                      ),
                                    ],
                                    const SizedBox(height: T20Space.xs),
                                    Divider(height: 1, color: tokens.bordaSutil),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(T20Space.lg),
                  decoration: BoxDecoration(
                    color: cs.surface,
                    border: Border(
                      top: BorderSide(
                        color: tokens.bordaSutil,
                        width: T20Stroke.sutil,
                      ),
                    ),
                  ),
                  child: FilledButton.icon(
                    onPressed: () async {
                      if (!selecionada) {
                        await cubit.selecionarClasse(classe.id);
                      }
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    icon: Icon(
                      selecionada ? Icons.check_circle : Icons.check,
                      size: 18,
                    ),
                    label: Text(
                      selecionada
                          ? 'Manter ${classe.name}'
                          : 'Escolher ${classe.name}',
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildOpcoesArcanista(
    BuildContext context,
    WizardState state,
    WizardCubit cubit,
  ) {
    final isArcanistaAtivo = state.classeSelecionada?.id == 'arcanista';
    final caminho = isArcanistaAtivo
        ? state.rascunho.classes.firstOrNull?.caminho
        : null;
    final linhagem =
        isArcanistaAtivo ? state.rascunho.linhagemFeiticeiro : null;
    final elemento =
        isArcanistaAtivo ? state.rascunho.elementoDraconico : null;
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    final estiloBotao = ButtonStyle(
      visualDensity: VisualDensity.compact,
      padding: const WidgetStatePropertyAll(
        EdgeInsets.symmetric(horizontal: T20Space.xs),
      ),
      textStyle: WidgetStatePropertyAll(textTheme.labelMedium),
    );

    final descCaminho = switch (caminho) {
      'mago' =>
        'Você lança magias por meio de estudo. Só pode usar as magias que memorizou: '
            'para memorizar, estude seu grimório por 1 hora e escolha metade das magias que conhece '
            '(uma vez por dia). Sem grimório ou tempo de estudo, não é possível trocar as memorizadas. '
            'O grimório funciona como um foco e é recuperado da mesma forma. '
            'Você começa com uma magia a mais (4 no total) e aprende mais uma a cada novo círculo. '
            'Atributo-chave: Inteligência.',
      'feiticeiro' =>
        'Você lança magias por um poder inato, herdado do sangue. Escolha uma linhagem '
            'e receba sua herança básica. Não depende de itens nem de estudo, mas aprende '
            'magias mais devagar: uma nova a cada nível ímpar (3º, 5º, 7º…). '
            'Atributo-chave: Carisma.',
      'bruxo' =>
        'Você lança magias por meio de um foco (varinha, cajado, chapéu…). Para lançar, '
            'segure o foco com uma mão ou faça um teste de Misticismo '
            '(CD 20 + custo em PM; se falhar, a magia não funciona e os PM são gastos). '
            'O foco tem RD 10 e metade dos seus PV; se danificado, é restaurado quando você '
            'recupera PM. Se destruído, você fica atordoado por uma rodada e pode recuperá-lo '
            'com uma semana de trabalho e T\$ 100. Atributo-chave: Inteligência.',
      _ =>
        'Escolha um caminho acima (Bruxo, Mago ou Feiticeiro) — obrigatório para avançar.',
    };

    Future<void> garantirArcanista(String novoCaminho) async {
      if (!isArcanistaAtivo) {
        await cubit.selecionarClasse('arcanista', caminho: novoCaminho);
      } else {
        await cubit.definirCaminhoArcanista(novoCaminho);
      }
    }

    return T20Secao(
      titulo: 'Caminho do Arcanista (obrigatório)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'A magia é um poder incrível, capaz de alterar a realidade, e cada '
            'arcanista a acessa de um jeito. Escolha um caminho abaixo — '
            'a escolha não pode ser mudada depois.',
            style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
          ),
          const SizedBox(height: T20Space.md),
          SegmentedButton<String>(
            emptySelectionAllowed: true,
            showSelectedIcon: false,
            style: estiloBotao,
            segments: const [
              ButtonSegment(value: 'bruxo', label: Text('Bruxo')),
              ButtonSegment(value: 'mago', label: Text('Mago')),
              ButtonSegment(value: 'feiticeiro', label: Text('Feiticeiro')),
            ],
            selected: caminho == null ? const <String>{} : {caminho},
            onSelectionChanged: (s) {
              if (s.isNotEmpty) garantirArcanista(s.first);
            },
          ),
          const SizedBox(height: T20Space.sm),
          Text(
            descCaminho,
            style: textTheme.bodySmall?.copyWith(
              color: caminho == null ? tokens.aviso : null,
            ),
          ),
          if (caminho == 'feiticeiro') ...[
            const SizedBox(height: T20Space.md),
            Text('Linhagem sobrenatural', style: textTheme.titleSmall),
            const SizedBox(height: T20Space.sm),
            SegmentedButton<String>(
              emptySelectionAllowed: true,
              showSelectedIcon: false,
              style: estiloBotao,
              segments: const [
                ButtonSegment(value: 'draconica', label: Text('Dracônica')),
                ButtonSegment(value: 'feerica', label: Text('Feérica')),
                ButtonSegment(value: 'rubra', label: Text('Rubra')),
              ],
              selected: linhagem == null ? const <String>{} : {linhagem},
              onSelectionChanged: (s) {
                if (s.isNotEmpty) cubit.definirLinhagemFeiticeiro(s.first);
              },
            ),
            if (linhagem == 'draconica') ...[
              const SizedBox(height: T20Space.md),
              Text('Tipo de dragão (elemento)', style: textTheme.titleSmall),
              const SizedBox(height: T20Space.sm),
              Wrap(
                spacing: T20Space.xs,
                runSpacing: T20Space.xs,
                children: const [
                  ('acido', 'Ácido'),
                  ('eletricidade', 'Eletricidade'),
                  ('fogo', 'Fogo'),
                  ('frio', 'Frio'),
                ].map((pair) {
                  return ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    labelStyle: textTheme.labelMedium,
                    label: Text(pair.$2),
                    selected: elemento == pair.$1,
                    onSelected: (_) => cubit.definirElementoDraconico(pair.$1),
                  );
                }).toList(),
              ),
            ],
            if (linhagem == 'rubra') ...[
              const SizedBox(height: T20Space.md),
              Text(
                'Atributo que perde ponto pela Tormenta (padrão: CAR)',
                style: textTheme.titleSmall,
              ),
              const SizedBox(height: T20Space.xs),
              Wrap(
                spacing: T20Space.xs,
                runSpacing: T20Space.xs,
                children: AtributosT20.siglas.map((sigla) {
                  final atualAttr = (state.rascunho
                              .escolhasHooks['linhagem_rubra_atributo']
                          as String?) ??
                      'CAR';
                  return ChoiceChip(
                    visualDensity: VisualDensity.compact,
                    labelStyle: textTheme.labelMedium,
                    label: Text(sigla),
                    selected: atualAttr == sigla,
                    onSelected: (_) => cubit.definirEscolhaHook(
                      'linhagem_rubra_atributo',
                      sigla,
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: T20Space.md),
              Builder(
                builder: (context) {
                  final poderId = state.rascunho
                      .escolhasHooks['linhagem_rubra_poder'] as String?;
                  final poder =
                      poderId == null ? null : state.resolverPoder(poderId);
                  return T20SlotEscolhaCard(
                    rotulo: 'Poder da Tormenta (Linhagem Rubra)',
                    titulo: poder?.name ??
                        'Toque para escolher 1 poder da Tormenta',
                    badgeTexto: poder == null ? null : 'Tormenta',
                    descricao: poder?.description,
                    selecionado: poder != null,
                    onTap: () async {
                      final escolhido = await abrirSeletorPoderT20(
                        context,
                        state: state,
                        poderes: state.poderesTormenta,
                        atualId: poderId,
                        titulo: 'Escolher poder da Tormenta',
                        mostrarCategorias: false,
                        bloquearPorRequisitos: false,
                      );
                      if (escolhido != null) {
                        await cubit.definirEscolhaHook(
                          'linhagem_rubra_poder',
                          escolhido,
                        );
                      }
                    },
                  );
                },
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildEscolasMagiaClasse(
    BuildContext context,
    WizardState state,
    WizardCubit cubit,
  ) {
    final selecionada = state.classeSelecionada?.id == classe.id;
    final escolhidas =
        selecionada ? state.escolasMagiaEscolhidas : const <String>[];
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    return T20Secao(
      titulo: 'Escolas de magia (${escolhidas.length}/3 · obrigatório)',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${classe.name}s escolhem 3 escolas de magia no 1º nível. '
            'Você só poderá aprender magias das escolas escolhidas.',
            style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
          ),
          const SizedBox(height: T20Space.sm),
          OutlinedButton.icon(
            onPressed: () => _abrirEscolasSugeridas(context, cubit),
            style: OutlinedButton.styleFrom(
              foregroundColor: tokens.sucesso,
              side: BorderSide(color: tokens.sucesso.withValues(alpha: 0.5)),
            ),
            icon: Icon(Icons.thumb_up_outlined, size: 18, color: tokens.sucesso),
            label: const Text('Escolas sugeridas'),
          ),
          const SizedBox(height: T20Space.md),
          ..._escolasMagiaT20.map((escola) {
            final sel = escolhidas.contains(escola.id);
            final podeTocar = !selecionada || sel || escolhidas.length < 3;
            return _buildCardEscola(
              context,
              escola: escola,
              selecionada: sel,
              podeTocar: podeTocar,
              onTap: () async {
                if (!selecionada) {
                  await cubit.selecionarClasse(classe.id);
                }
                await cubit.alternarEscolaMagiaClasse(escola.id);
              },
            );
          }),
        ],
      ),
    );
  }

  Widget _buildCardEscola(
    BuildContext context, {
    required _EscolaMagiaInfo escola,
    required bool selecionada,
    required bool podeTocar,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    final tokens = context.t20;
    final textTheme = Theme.of(context).textTheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: T20Space.sm),
      child: Opacity(
        opacity: podeTocar ? 1 : 0.55,
        child: T20SurfaceCard(
          enfase: selecionada,
          superficieAlt: !podeTocar,
          onTap: podeTocar ? onTap : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      escola.nome,
                      style: textTheme.titleSmall?.copyWith(
                        color: selecionada ? cs.primary : tokens.destaque,
                      ),
                    ),
                  ),
                  T20Badge(
                    texto: escola.sigla,
                    tom: selecionada
                        ? T20BadgeTom.magia
                        : T20BadgeTom.destaque,
                  ),
                  const SizedBox(width: T20Space.xs),
                  Icon(
                    selecionada
                        ? Icons.check_box
                        : Icons.check_box_outline_blank,
                    size: 20,
                    color: selecionada ? cs.primary : tokens.textoSuave,
                  ),
                ],
              ),
              const SizedBox(height: T20Space.xs),
              Text(
                escola.descricao,
                style: textTheme.bodySmall?.copyWith(color: tokens.textoSuave),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _abrirEscolasSugeridas(
    BuildContext context,
    WizardCubit cubit,
  ) async {
    final isBardo = classe.id == 'bardo';
    final idsSugeridos = isBardo
        ? const ['evoc', 'adiv', 'abjur', 'ilus']
        : const ['evoc', 'adiv', 'abjur', 'trans'];
    final sugeridas = _escolasMagiaT20
        .where((e) => idsSugeridos.contains(e.id))
        .toList(growable: false);

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => BlocProvider.value(
        value: cubit,
        child: BlocBuilder<WizardCubit, WizardState>(
          builder: (sheetCtx, state) {
            final tokens = sheetCtx.t20;
            final textTheme = Theme.of(sheetCtx).textTheme;
            final selecionada = state.classeSelecionada?.id == classe.id;
            final escolhidas = selecionada
                ? state.escolasMagiaEscolhidas
                : const <String>[];

            return Container(
              decoration: BoxDecoration(
                color: tokens.sucesso.withValues(alpha: 0.08),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(T20Radius.grande),
                ),
              ),
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(T20Space.lg),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.thumb_up_outlined,
                            color: tokens.sucesso,
                            size: 20,
                          ),
                          const SizedBox(width: T20Space.xs),
                          Expanded(
                            child: Text(
                              'Escolas sugeridas (${classe.name})',
                              style: textTheme.titleMedium,
                            ),
                          ),
                          T20Badge(
                            texto: '${escolhidas.length}/3',
                            tom: T20BadgeTom.sucesso,
                          ),
                        ],
                      ),
                      const SizedBox(height: T20Space.xs),
                      Text(
                        'Sugestão para iniciantes (escolha até 3):',
                        style: textTheme.bodySmall?.copyWith(
                          color: tokens.textoSuave,
                        ),
                      ),
                      const SizedBox(height: T20Space.md),
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: sugeridas.map((escola) {
                              final sel = escolhidas.contains(escola.id);
                              final podeTocar =
                                  !selecionada || sel || escolhidas.length < 3;
                              return _buildCardEscola(
                                sheetCtx,
                                escola: escola,
                                selecionada: sel,
                                podeTocar: podeTocar,
                                onTap: () async {
                                  if (!selecionada) {
                                    await cubit.selecionarClasse(classe.id);
                                  }
                                  await cubit.alternarEscolaMagiaClasse(
                                    escola.id,
                                  );
                                },
                              );
                            }).toList(),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _EscolaMagiaInfo {
  final String id;
  final String nome;
  final String sigla;
  final String descricao;

  const _EscolaMagiaInfo({
    required this.id,
    required this.nome,
    required this.sigla,
    required this.descricao,
  });
}

const List<_EscolaMagiaInfo> _escolasMagiaT20 = [
  _EscolaMagiaInfo(
    id: 'abjur',
    nome: 'Abjuração',
    sigla: 'Abjur',
    descricao:
        'Magias de proteção, que anulam outras magias ou expulsam criaturas invocadas de volta a seus planos de existência nativos.',
  ),
  _EscolaMagiaInfo(
    id: 'adiv',
    nome: 'Adivinhação',
    sigla: 'Adiv',
    descricao: 'Magias de detecção ou que vasculham passado e futuro.',
  ),
  _EscolaMagiaInfo(
    id: 'conv',
    nome: 'Convocação',
    sigla: 'Conv',
    descricao:
        'Magias que transportam matéria através do Éter Entre Mundos; qualquer efeito que bloqueia viagens etéreas também impede convocações. Criaturas convocadas surgem em uma superfície desocupada e, quando destruídas, desaparecem e voltam a seus mundos nativos.',
  ),
  _EscolaMagiaInfo(
    id: 'encan',
    nome: 'Encantamento',
    sigla: 'Encan',
    descricao:
        'Magias que afetam a mente. Todas as magias de encantamento são efeitos mentais.',
  ),
  _EscolaMagiaInfo(
    id: 'evoc',
    nome: 'Evocação',
    sigla: 'Evoc',
    descricao:
        'Magias que manipulam ou geram energia pura: ácido (terra), eletricidade (ar), fogo (funciona sob a água criando vapor quente), frio (água), luz (energia positiva que ilumina, cura e causa dano de luz) e essência (energia mágica pura).',
  ),
  _EscolaMagiaInfo(
    id: 'ilus',
    nome: 'Ilusão',
    sigla: 'Ilus',
    descricao:
        'Essas magias fazem outros perceberem algo que não existe ou ignorarem algo real. Todas as magias de ilusão são efeitos mentais.',
  ),
  _EscolaMagiaInfo(
    id: 'necro',
    nome: 'Necromancia',
    sigla: 'Necro',
    descricao:
        'Magias que canalizam energia negativa, criando escuridão, drenando a força vital de criaturas vivas e criando mortos-vivos. Magias de necromancia são efeitos de trevas.',
  ),
  _EscolaMagiaInfo(
    id: 'trans',
    nome: 'Transmutação',
    sigla: 'Trans',
    descricao:
        'Magias que alteram as propriedades físicas de uma criatura ou objeto.',
  ),
];

/// `caminho_do_arcanista` já é exibido (reescrito) junto ao seletor do caminho.
List<String> _habilidadesVisiveis(ClasseEntry classe) =>
    classe.abilities.where((id) => id != 'caminho_do_arcanista').toList();

String _formatarId(String id) {
  return id
      .split('_')
      .where((s) => s.isNotEmpty)
      .map((s) => s[0].toUpperCase() + s.substring(1))
      .join(' ');
}
