import 'dart:math';

/// Resultado de uma rolagem de 1d20 + modificador + ajuste situacional.
class ResultadoRolagemD20 {
  final int d20;
  final int modificador;
  final int situacional;
  final int margemAmeaca;
  final int multiplicadorCritico;

  const ResultadoRolagemD20({
    required this.d20,
    required this.modificador,
    this.situacional = 0,
    this.margemAmeaca = 20,
    this.multiplicadorCritico = 2,
  });

  int get total => d20 + modificador + situacional;
  bool get eh20Natural => d20 == 20;
  bool get eh1Natural => d20 == 1;
  bool get ehAmeacaCritico => d20 >= margemAmeaca;
}

/// Resultado de uma rolagem de dano em Tormenta 20 (crítico multiplica apenas os dados base).
class ResultadoRolagemDano {
  final List<int> dados;
  final int bonus;
  final int multiplicador;

  const ResultadoRolagemDano({
    required this.dados,
    required this.bonus,
    this.multiplicador = 1,
  });

  int get total {
    final somaDados = dados.fold<int>(0, (acc, d) => acc + d);
    return max(1, somaDados + bonus);
  }
}

/// Serviço puro de rolagens de dados, críticos e expressões de dano T20 JdA.
class DiceRollService {
  static final Random _defaultRandom = Random();

  static ({int margem, int multiplicador}) parsearCritico(String? critico) {
    final raw = (critico ?? '').trim().toLowerCase();
    if (raw.isEmpty) return (margem: 20, multiplicador: 2);
    final margemMatch = RegExp(r'\b(1[0-9]|20)\b').firstMatch(raw);
    final multMatch = RegExp(r'x(\d+)').firstMatch(raw);
    return (
      margem: margemMatch != null ? int.parse(margemMatch.group(1)!) : 20,
      multiplicador: multMatch != null ? int.parse(multMatch.group(1)!) : 2,
    );
  }

  static ResultadoRolagemD20 rolarD20(
    int modificador, {
    int situacional = 0,
    int margemAmeaca = 20,
    int multiplicadorCritico = 2,
    Random? random,
  }) {
    final rng = random ?? _defaultRandom;
    return ResultadoRolagemD20(
      d20: rng.nextInt(20) + 1,
      modificador: modificador,
      situacional: situacional,
      margemAmeaca: margemAmeaca,
      multiplicadorCritico: multiplicadorCritico,
    );
  }

  static ResultadoRolagemDano rolarDano(
    String expressao,
    int bonus, {
    int multiplicadorCritico = 1,
    Random? random,
  }) {
    final rng = random ?? _defaultRandom;
    final mult = multiplicadorCritico < 1 ? 1 : multiplicadorCritico;
    final match = RegExp(r'^(\d+)d(\d+)(?:\s*([+-]\s*\d+))?$')
        .firstMatch(expressao.trim().toLowerCase());
    if (match == null) {
      return ResultadoRolagemDano(
        dados: const [],
        bonus: bonus,
        multiplicador: mult,
      );
    }

    final qtd = int.parse(match.group(1)!) * mult;
    final faces = int.parse(match.group(2)!);
    final fixoExpr = match.group(3) != null
        ? int.parse(match.group(3)!.replaceAll(' ', ''))
        : 0;
    final dados = List<int>.generate(qtd, (_) => rng.nextInt(faces) + 1);
    return ResultadoRolagemDano(
      dados: dados,
      bonus: bonus + fixoExpr,
      multiplicador: mult,
    );
  }
}
