import 'dart:math';

import '../../data/compendium/models/magia_entry.dart';
import 'models/personagem_ficha.dart';

/// Resultado do cálculo de custo de lançamento de uma magia T20 JdA.
class CalculoCustoMagia {
  final int custoBase;
  final int custoAprimoramentos;
  final int custoExtraCondicao;
  final int reducaoCustoPm;
  final int custoFinal;
  final int limitePm;
  final bool excedeLimitePm;
  final bool ehTruque;

  const CalculoCustoMagia({
    required this.custoBase,
    required this.custoAprimoramentos,
    required this.custoExtraCondicao,
    required this.reducaoCustoPm,
    required this.custoFinal,
    required this.limitePm,
    required this.excedeLimitePm,
    required this.ehTruque,
  });
}

/// Configuração de magias iniciais no nível 1 conforme Tormenta20 JdA.
class RegraMagiasIniciais {
  final int limiteInicial;
  final Set<String> tiposPermitidos; // 'arcana', 'divina', 'universal'
  final String atributoChave;
  final String resumo;

  const RegraMagiasIniciais({
    required this.limiteInicial,
    required this.tiposPermitidos,
    required this.atributoChave,
    required this.resumo,
  });

  bool aceitaMagia(MagiaEntry magia) =>
      magia.circleNumber == 1 &&
      tiposPermitidos.contains(magia.type.toLowerCase());
}

class AprendizadoMagiaService {
  static RegraMagiasIniciais? regraParaClasse({
    required String? classeId,
    String? caminhoArcanista,
    String? linhagemFeiticeiro,
  }) {
    switch (classeId) {
      case 'arcanista':
        final caminho = (caminhoArcanista ?? 'bruxo').toLowerCase();
        if (caminho == 'mago') {
          return const RegraMagiasIniciais(
            limiteInicial: 4,
            tiposPermitidos: {'arcana', 'universal'},
            atributoChave: 'INT',
            resumo: 'Mago começa com 4 magias arcanas de 1º círculo (INT).',
          );
        }
        if (caminho == 'feiticeiro') {
          if (linhagemFeiticeiro == 'feerica') {
            return const RegraMagiasIniciais(
              limiteInicial: 4,
              tiposPermitidos: {'arcana', 'universal'},
              atributoChave: 'CAR',
              resumo:
                  'Feiticeiro (Feérica) começa com 4 magias arcanas de 1º círculo (CAR).',
            );
          }
          return const RegraMagiasIniciais(
            limiteInicial: 3,
            tiposPermitidos: {'arcana', 'universal'},
            atributoChave: 'CAR',
            resumo: 'Feiticeiro começa com 3 magias arcanas de 1º círculo (CAR).',
          );
        }
        return const RegraMagiasIniciais(
          limiteInicial: 3,
          tiposPermitidos: {'arcana', 'universal'},
          atributoChave: 'INT',
          resumo: 'Bruxo começa com 3 magias arcanas de 1º círculo (INT).',
        );
      case 'bardo':
        return const RegraMagiasIniciais(
          limiteInicial: 2,
          tiposPermitidos: {'arcana', 'universal'},
          atributoChave: 'CAR',
          resumo: 'Bardo começa com 2 magias arcanas de 1º círculo (CAR).',
        );
      case 'clerigo':
        return const RegraMagiasIniciais(
          limiteInicial: 3,
          tiposPermitidos: {'divina', 'universal'},
          atributoChave: 'SAB',
          resumo: 'Clérigo começa com 3 magias divinas de 1º círculo (SAB).',
        );
      case 'druida':
        return const RegraMagiasIniciais(
          limiteInicial: 3,
          tiposPermitidos: {'divina', 'universal'},
          atributoChave: 'SAB',
          resumo: 'Druida começa com 3 magias divinas de 1º círculo (SAB).',
        );
      default:
        return null;
    }
  }

  /// Tabela oficial T20: XP total necessário para alcançar [nivel] (1..20).
  static int xpTotalParaNivel(int nivel) {
    if (nivel <= 1) return 0;
    if (nivel >= 20) return 190000;
    return (nivel * (nivel - 1) ~/ 2) * 1000;
  }

  /// Círculo máximo de magia desbloqueado para [classeId] no [nivelClasse].
  static int circuloMaximoClasse(String classeId, int nivelClasse) {
    if (nivelClasse < 1) return 0;
    if (classeId == 'arcanista' || classeId == 'clerigo') {
      if (nivelClasse >= 17) return 5;
      if (nivelClasse >= 13) return 4;
      if (nivelClasse >= 9) return 3;
      if (nivelClasse >= 5) return 2;
      return 1;
    }
    if (classeId == 'bardo' || classeId == 'druida') {
      if (nivelClasse >= 14) return 4;
      if (nivelClasse >= 10) return 3;
      if (nivelClasse >= 6) return 2;
      return 1;
    }
    return 0;
  }

  /// Custo oficial em PM por círculo de magia T20 JdA (1: 1, 2: 3, 3: 6, 4: 10, 5: 15).
  static int custoBaseCirculo(int circulo) {
    final c = circulo.clamp(1, 5);
    return c * (c + 1) ~/ 2;
  }

  static int custoAprimoramento(Map<String, dynamic> enh) {
    final raw = enh['cost'];
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString().trim() ?? '') ?? 0;
  }

  static bool aprimoramentoEhTruque(Map<String, dynamic> enh) =>
      custoAprimoramento(enh) == 0;

  static bool aprimoramentoEhRepetivel(Map<String, dynamic> enh) {
    final custo = custoAprimoramento(enh);
    if (custo <= 0) return false;
    final tipo = (enh['type'] ?? '').toString().toLowerCase();
    return tipo.contains('aumenta');
  }

  /// Calcula custo total de lançamento com Truque (0 PM), aprimoramentos repetíveis,
  /// reduções (mínimo 1 PM fora Truque), custo extra de Alquebrado e checagem de limite de PM.
  static CalculoCustoMagia calcularCustoLancamento({
    required MagiaEntry magia,
    required Map<int, int> aprimoramentosQtd,
    required int limitePmConjurador,
    int custoExtraCondicao = 0,
    int reducaoCustoPm = 0,
  }) {
    var temTruque = false;
    var custoAprim = 0;

    for (final entry in aprimoramentosQtd.entries) {
      final idx = entry.key;
      final qtd = entry.value;
      if (qtd <= 0 || idx < 0 || idx >= magia.enhancements.length) continue;
      final enh = magia.enhancements[idx];
      final custoUnit = custoAprimoramento(enh);
      if (custoUnit == 0) {
        temTruque = true;
      } else {
        custoAprim += custoUnit * qtd;
      }
    }

    if (temTruque && custoAprim == 0) {
      return CalculoCustoMagia(
        custoBase: 0,
        custoAprimoramentos: 0,
        custoExtraCondicao: custoExtraCondicao,
        reducaoCustoPm: 0,
        custoFinal: custoExtraCondicao,
        limitePm: limitePmConjurador,
        excedeLimitePm: custoExtraCondicao > limitePmConjurador,
        ehTruque: true,
      );
    }

    final base = custoBaseCirculo(magia.circleNumber);
    final aposReducao = max(1, base + custoAprim - reducaoCustoPm);
    final finalPm = aposReducao + custoExtraCondicao;
    return CalculoCustoMagia(
      custoBase: base,
      custoAprimoramentos: custoAprim,
      custoExtraCondicao: custoExtraCondicao,
      reducaoCustoPm: reducaoCustoPm,
      custoFinal: finalPm,
      limitePm: limitePmConjurador,
      excedeLimitePm: finalPm > limitePmConjurador,
      ehTruque: false,
    );
  }

  /// Limite de PM por magia: maior nível em classe conjuradora + esotéricos equipados.
  static int calcularLimitePm(PersonagemFicha ficha) {
    var maxNivel = 0;
    for (final c in ficha.classes) {
      if (const {'arcanista', 'bardo', 'clerigo', 'druida'}
          .contains(c.classeId)) {
        if (c.nivel > maxNivel) maxNivel = c.nivel;
      }
    }
    var limite = maxNivel > 0 ? maxNivel : ficha.nivelTotal;
    for (final item in ficha.itens) {
      if (!item.equipado) continue;
      if (item.id == 'cajado_arcano' || item.id == 'orbe_cristalino') {
        limite += 1;
      }
      if (item.melhorias.contains('canalizador')) {
        limite += 1;
      }
    }
    return max(1, limite);
  }

  /// Redução de PM por esotéricos equipados (Medalhão de Prata para magias pessoais).
  static int reducaoCustoEsotericos(PersonagemFicha ficha, MagiaEntry magia) {
    var reducao = 0;
    final pessoal = magia.range.toLowerCase().trim() == 'pessoal';
    for (final item in ficha.itens) {
      if (!item.equipado) continue;
      if (item.id == 'medalhao_de_prata' && pessoal) {
        reducao += 1;
      }
    }
    return reducao;
  }

  /// Tradições de magia permitidas para a ficha (inclui Teurgista Místico se ativo).
  static Set<String> tiposPermitidosParaFicha(PersonagemFicha ficha) {
    final tipos = <String>{};
    for (final c in ficha.classes) {
      final regra = regraParaClasse(
        classeId: c.classeId,
        caminhoArcanista: c.caminho,
        linhagemFeiticeiro: ficha.linhagemFeiticeiro,
      );
      if (regra != null) {
        tipos.addAll(regra.tiposPermitidos);
      }
    }
    if (tipos.isNotEmpty &&
        ficha.poderesConcedidosAtivosIds.contains('teurgista_mistico')) {
      tipos.addAll(const {'arcana', 'divina', 'universal'});
    }
    return tipos;
  }

  /// Quantidade de novas magias ganhas ao atingir [nivelClasse] (> 1).
  static int magiasGanhasNoNivel(
    String classeId,
    int nivelClasse, {
    String? caminhoArcanista,
    bool temTeurgistaMistico = false,
  }) {
    if (nivelClasse <= 1) return 0;
    if (classeId == 'arcanista') {
      final caminho = (caminhoArcanista ?? 'bruxo').toLowerCase();
      if (caminho == 'feiticeiro') {
        return nivelClasse.isOdd ? 1 : 0;
      }
      if (caminho == 'mago') {
        final extraCirculo =
            const {5, 9, 13, 17}.contains(nivelClasse) ? 1 : 0;
        return 1 + extraCirculo;
      }
      return 1;
    }
    if (classeId == 'clerigo') return 1;
    if ((classeId == 'bardo' || classeId == 'druida') && nivelClasse.isEven) {
      return 1;
    }
    return 0;
  }
}
