import 'dart:math';

/// Normalização canônica das siglas de atributos de Tormenta20 JdA.
class AtributosT20 {
  AtributosT20._();

  static const List<String> siglas = ['FOR', 'DES', 'CON', 'INT', 'SAB', 'CAR'];

  static const Map<String, String> nomes = {
    'FOR': 'Força',
    'DES': 'Destreza',
    'CON': 'Constituição',
    'INT': 'Inteligência',
    'SAB': 'Sabedoria',
    'CAR': 'Carisma',
  };

  static const Map<String, String> _aliases = {
    'for': 'FOR',
    'forca': 'FOR',
    'força': 'FOR',
    'des': 'DES',
    'destreza': 'DES',
    'con': 'CON',
    'cos': 'CON',
    'constituicao': 'CON',
    'constituição': 'CON',
    'int': 'INT',
    'inteligencia': 'INT',
    'inteligência': 'INT',
    'sab': 'SAB',
    'sabedoria': 'SAB',
    'car': 'CAR',
    'carisma': 'CAR',
  };

  static String? normalizar(String? raw) {
    if (raw == null) return null;
    final key = raw.trim().toLowerCase();
    return _aliases[key];
  }
}

/// Regras oficiais de geração de atributos de Tormenta20 — Edição Jogo do Ano.
class RegrasAtributos {
  RegrasAtributos._();

  /// Tabela oficial de compra de pontos (T20 JdA).
  static const Map<int, int> custoPontos = {
    -1: -1, // Reduzir para -1 devolve 1 ponto
    0: 0,
    1: 1,
    2: 2,
    3: 4,
    4: 7,
  };

  static const int pontosIniciais = 10;

  static bool valorEhValidoParaCompra(int valor) =>
      custoPontos.containsKey(valor);

  /// Retorna o custo total gasto em um mapa de atributos base.
  static int calcularCustoTotal(Map<String, int> atributosBase) {
    var total = 0;
    for (final sigla in AtributosT20.siglas) {
      final valor = atributosBase[sigla] ?? 0;
      final custo = custoPontos[valor];
      if (custo == null) {
        throw ArgumentError('Valor de atributo inválido para compra: $sigla=$valor');
      }
      total += custo;
    }
    return total;
  }

  /// Retorna quantos pontos restam na compra de 10 pontos.
  static int pontosRestantes(Map<String, int> atributosBase) =>
      pontosIniciais - calcularCustoTotal(atributosBase);

  /// Verifica se uma distribuição de compra de pontos é válida (valores entre -1 e 4, custo <= 10).
  static bool compraEhValida(Map<String, int> atributosBase) {
    for (final sigla in AtributosT20.siglas) {
      final valor = atributosBase[sigla] ?? 0;
      if (!valorEhValidoParaCompra(valor)) return false;
    }
    return pontosRestantes(atributosBase) >= 0;
  }

  /// Converte a soma de 3d6 (após 4d6 drop menor) para modificador JdA.
  static int converterRolagemParaModificador(int somaDados) {
    if (somaDados <= 7) return -2;
    if (somaDados <= 9) return -1;
    if (somaDados <= 11) return 0;
    if (somaDados <= 13) return 1;
    if (somaDados <= 15) return 2;
    if (somaDados <= 17) return 3;
    return 4; // 18+
  }

  /// Rola 4d6 e descarta o menor dado.
  static int rolar4d6DropMenor({Random? random}) {
    final rng = random ?? Random();
    final dados = List<int>.generate(4, (_) => rng.nextInt(6) + 1)..sort();
    return dados[1] + dados[2] + dados[3];
  }

  /// Gera 6 modificadores via 4d6 drop menor garantindo a regra oficial "soma >= 6".
  static List<int> gerarKitRolagem({Random? random}) {
    final rng = random ?? Random();
    final modificadores = List<int>.generate(
      6,
      (_) => converterRolagemParaModificador(rolar4d6DropMenor(random: rng)),
    );

    while (modificadores.reduce((a, b) => a + b) < 6) {
      modificadores.sort();
      modificadores[0] = converterRolagemParaModificador(
        rolar4d6DropMenor(random: rng),
      );
    }

    return modificadores;
  }
}
