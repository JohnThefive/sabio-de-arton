import 'package:flutter/material.dart';

/// Tokens semânticos que o ColorScheme do Material não cobre.
/// Nomeados pela FUNÇÃO (vitalPv, magia, sucesso, aviso), não pela cor, porque
/// a mesma função muda de cor conforme o contexto (ficha / magia / mestre).
@immutable
class T20Tokens extends ThemeExtension<T20Tokens> {
  const T20Tokens({
    required this.superficieAlt,
    required this.bordaEnfase,
    required this.bordaSutil,
    required this.textoSuave,
    required this.destaque,
    required this.vitalPv,
    required this.vitalPm,
    required this.magia,
    required this.sucesso,
    required this.aviso,
  });

  final Color superficieAlt; // cabeçalhos de seção, trilhas de barra
  final Color bordaEnfase; // contêiner principal, seleção
  final Color bordaSutil; // divisórias e contêineres secundários
  final Color textoSuave; // texto secundário
  final Color destaque; // ícones/títulos de destaque legíveis como texto
  final Color vitalPv;
  final Color vitalPm;
  final Color magia; // roxo escuro em fundo claro, azul claro em fundo escuro
  final Color sucesso; // pré-requisito atendido, status online
  final Color aviso; // alerta, escolha pendente, atenção

  @override
  T20Tokens copyWith({
    Color? superficieAlt,
    Color? bordaEnfase,
    Color? bordaSutil,
    Color? textoSuave,
    Color? destaque,
    Color? vitalPv,
    Color? vitalPm,
    Color? magia,
    Color? sucesso,
    Color? aviso,
  }) => T20Tokens(
    superficieAlt: superficieAlt ?? this.superficieAlt,
    bordaEnfase: bordaEnfase ?? this.bordaEnfase,
    bordaSutil: bordaSutil ?? this.bordaSutil,
    textoSuave: textoSuave ?? this.textoSuave,
    destaque: destaque ?? this.destaque,
    vitalPv: vitalPv ?? this.vitalPv,
    vitalPm: vitalPm ?? this.vitalPm,
    magia: magia ?? this.magia,
    sucesso: sucesso ?? this.sucesso,
    aviso: aviso ?? this.aviso,
  );

  @override
  T20Tokens lerp(ThemeExtension<T20Tokens>? other, double t) {
    if (other is! T20Tokens) return this;
    return T20Tokens(
      superficieAlt: Color.lerp(superficieAlt, other.superficieAlt, t)!,
      bordaEnfase: Color.lerp(bordaEnfase, other.bordaEnfase, t)!,
      bordaSutil: Color.lerp(bordaSutil, other.bordaSutil, t)!,
      textoSuave: Color.lerp(textoSuave, other.textoSuave, t)!,
      destaque: Color.lerp(destaque, other.destaque, t)!,
      vitalPv: Color.lerp(vitalPv, other.vitalPv, t)!,
      vitalPm: Color.lerp(vitalPm, other.vitalPm, t)!,
      magia: Color.lerp(magia, other.magia, t)!,
      sucesso: Color.lerp(sucesso, other.sucesso, t)!,
      aviso: Color.lerp(aviso, other.aviso, t)!,
    );
  }
}

/// Espaçamentos (escala de 4).
abstract final class T20Space {
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double xl = 24;
  static const double xxl = 32;
}

/// Raios com hierarquia: não use o mesmo raio em tudo.
abstract final class T20Radius {
  static const double pequeno = 4; // chips, botões, badges
  static const double medio = 8; // cards e seções
  static const double grande = 14; // bottom sheets (só o topo)
}

abstract final class T20Stroke {
  static const double sutil = 1;
  static const double enfase = 1.5;
}

extension T20ContextoX on BuildContext {
  /// Tokens do tema atual. Exige T20Theme no MaterialApp ou T20Tema acima na árvore.
  T20Tokens get t20 {
    final t = Theme.of(this).extension<T20Tokens>();
    assert(t != null, 'Configure T20Theme no MaterialApp ou envolva a tela em T20Tema.');
    return t!;
  }
}
