import 'package:flutter/material.dart';

import 't20_palette.dart';
import 't20_tokens.dart';

/// Os três contextos visuais do Sábio de Arton:
/// - `ficha`: Home, Wizard de Criação e Ficha Viva (tema base do MaterialApp)
/// - `magia`: Grimório e Seleção de Magias
/// - `mestre`: Modo Mestre e Arena de Combate
enum T20Contexto { ficha, magia, mestre }

/// Nomes das famílias declaradas no pubspec.yaml (veja DESIGN.md).
/// Se o arquivo da fonte não existir, o Flutter usa a fonte padrão sem quebrar.
abstract final class T20Fontes {
  static const titulo = 'Cinzel'; // só títulos curtos e números grandes
  static const texto = 'SourceSans3'; // regras, descrições, rótulos
}

/// Aplica um contexto visual específico (`magia` ou `mestre`, ou `ficha` explícito)
/// sobre uma subárvore. O `MaterialApp` usa `T20Theme.de(T20Contexto.ficha)` como padrão.
class T20Tema extends StatelessWidget {
  const T20Tema({super.key, required this.contexto, required this.child});

  final T20Contexto contexto;
  final Widget child;

  @override
  Widget build(BuildContext context) =>
      Theme(data: T20Theme.de(contexto), child: child);
}

abstract final class T20Theme {
  static final _cache = <T20Contexto, ThemeData>{};

  static ThemeData de(T20Contexto c) => _cache.putIfAbsent(c, () => _build(c));

  static ThemeData _build(T20Contexto c) {
    final s = _spec(c);
    final tt = _textTheme(s.texto, s.textoSuave);
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(T20Radius.pequeno),
    );
    final formaCard = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(T20Radius.medio),
      side: BorderSide(color: s.bordaSutil, width: T20Stroke.sutil),
    );

    final scheme = ColorScheme(
      brightness: s.brilho,
      primary: s.primary,
      onPrimary: s.onPrimary,
      secondary: s.secondary,
      onSecondary: s.onSecondary,
      error: s.erro,
      onError: s.onErro,
      surface: s.superficie,
      onSurface: s.texto,
      onSurfaceVariant: s.textoSuave,
      outline: s.bordaEnfase,
      outlineVariant: s.bordaSutil,
      surfaceContainerLowest: s.superficie,
      surfaceContainerLow: s.superficie,
      surfaceContainer: s.superficieAlt,
      surfaceContainerHigh: s.superficieAlt,
      surfaceContainerHighest: s.superficieAlt,
    );

    return ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: s.fundo,
      textTheme: tt,
      extensions: [
        T20Tokens(
          superficieAlt: s.superficieAlt,
          bordaEnfase: s.bordaEnfase,
          bordaSutil: s.bordaSutil,
          textoSuave: s.textoSuave,
          destaque: s.destaque,
          vitalPv: s.vitalPv,
          vitalPm: s.vitalPm,
          magia: s.magia,
          sucesso: s.sucesso,
          aviso: s.aviso,
        ),
      ],
      cardTheme: CardThemeData(
        color: s.superficie,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: formaCard,
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: s.superficieAlt,
        hintStyle: tt.bodyMedium?.copyWith(color: s.textoSuave),
        labelStyle: tt.bodyMedium?.copyWith(color: s.textoSuave),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: T20Space.md,
          vertical: T20Space.md,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(T20Radius.pequeno),
          borderSide: BorderSide(color: s.bordaSutil, width: T20Stroke.sutil),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(T20Radius.pequeno),
          borderSide: BorderSide(color: s.bordaSutil, width: T20Stroke.sutil),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(T20Radius.pequeno),
          borderSide: BorderSide(color: s.bordaEnfase, width: T20Stroke.enfase),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(T20Radius.pequeno),
          borderSide: BorderSide(color: s.erro, width: T20Stroke.enfase),
        ),
      ),
      dividerTheme: DividerThemeData(
        color: s.bordaSutil,
        thickness: T20Stroke.sutil,
        space: T20Stroke.sutil,
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: s.appBarFundo,
        foregroundColor: s.appBarTexto,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: tt.titleLarge?.copyWith(color: s.appBarTexto),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: s.superficie,
        elevation: 0,
        indicatorColor: s.primary,
        iconTheme: WidgetStateProperty.resolveWith(
          (st) => IconThemeData(
            color: st.contains(WidgetState.selected)
                ? s.onPrimary
                : s.textoSuave,
          ),
        ),
        labelTextStyle: WidgetStateProperty.resolveWith(
          (st) => tt.labelMedium?.copyWith(
            color: st.contains(WidgetState.selected) ? s.texto : s.textoSuave,
          ),
        ),
      ),
      expansionTileTheme: ExpansionTileThemeData(
        iconColor: s.destaque,
        collapsedIconColor: s.textoSuave,
        textColor: s.texto,
        collapsedTextColor: s.texto,
        shape: const Border(),
        collapsedShape: const Border(),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: s.primary,
          foregroundColor: s.onPrimary,
          minimumSize: const Size(48, 48),
          shape: forma,
          textStyle: tt.labelLarge,
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: s.texto,
          minimumSize: const Size(48, 48),
          side: BorderSide(color: s.bordaEnfase, width: T20Stroke.enfase),
          shape: forma,
          textStyle: tt.labelLarge,
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: s.superficieAlt,
        side: BorderSide(color: s.bordaSutil),
        shape: forma,
        labelStyle: tt.labelMedium?.copyWith(color: s.texto),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: s.superficie,
        modalBackgroundColor: s.superficie,
        elevation: 0,
        showDragHandle: true,
        dragHandleColor: s.bordaEnfase,
        shape: RoundedRectangleBorder(
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(T20Radius.grande),
          ),
          side: BorderSide(color: s.bordaEnfase),
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: SegmentedButton.styleFrom(
          foregroundColor: s.texto,
          selectedBackgroundColor: s.primary,
          selectedForegroundColor: s.onPrimary,
          side: BorderSide(color: s.bordaEnfase),
          shape: forma,
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: s.primary,
        linearTrackColor: s.superficieAlt,
      ),
    );
  }

  /// Escala tipográfica. displaySmall = número grande (dígitos tabulares).
  static TextTheme _textTheme(Color cor, Color suave) {
    const tab = [FontFeature.tabularFigures()];
    TextStyle t(
      String familia,
      double tamanho,
      FontWeight peso, {
      double altura = 1.3,
      double espaco = 0,
      Color? cor2,
      List<FontFeature>? ff,
    }) => TextStyle(
      fontFamily: familia,
      fontSize: tamanho,
      fontWeight: peso,
      height: altura,
      letterSpacing: espaco,
      color: cor2 ?? cor,
      fontFeatures: ff,
    );

    const ti = T20Fontes.titulo;
    const tx = T20Fontes.texto;
    return TextTheme(
      displaySmall: t(ti, 32, FontWeight.w700, altura: 1.1, ff: tab),
      headlineSmall: t(ti, 22, FontWeight.w600),
      titleLarge: t(ti, 18, FontWeight.w700),
      titleMedium: t(ti, 15, FontWeight.w600),
      titleSmall: t(tx, 14, FontWeight.w600),
      bodyLarge: t(tx, 16, FontWeight.w400, altura: 1.5),
      bodyMedium: t(tx, 14, FontWeight.w400, altura: 1.5),
      bodySmall: t(tx, 12, FontWeight.w400, altura: 1.4, cor2: suave),
      labelLarge: t(tx, 14, FontWeight.w600, espaco: 0.2),
      labelMedium: t(tx, 12, FontWeight.w600, cor2: suave),
      labelSmall: t(tx, 11, FontWeight.w500, cor2: suave),
    );
  }

  static _Spec _spec(T20Contexto c) => switch (c) {
    T20Contexto.ficha => const _Spec(
      brilho: Brightness.light,
      fundo: T20Palette.papel,
      superficie: T20Palette.papel,
      superficieAlt: T20Palette.pergaminho,
      texto: T20Palette.tinta,
      textoSuave: T20Palette.tintaSuave,
      primary: T20Palette.rubi,
      onPrimary: T20Palette.onRubi,
      secondary: T20Palette.pergaminhoEscuro,
      onSecondary: T20Palette.tinta,
      erro: T20Palette.erro,
      onErro: T20Palette.papel,
      bordaSutil: T20Palette.pergaminhoEscuro,
      bordaEnfase: T20Palette.ouroBorda,
      destaque: T20Palette.ouroTexto,
      vitalPv: T20Palette.rubi,
      vitalPm: T20Palette.roxoMagia,
      magia: T20Palette.roxoMagia,
      sucesso: T20Palette.sucessoClaro,
      aviso: T20Palette.avisoClaro,
      appBarFundo: T20Palette.rubi,
      appBarTexto: T20Palette.onRubi,
    ),
    T20Contexto.magia => const _Spec(
      brilho: Brightness.dark,
      fundo: T20Palette.fundoMagia,
      superficie: T20Palette.superficieMagia,
      superficieAlt: T20Palette.superficieAltMagia,
      texto: T20Palette.textoMagia,
      textoSuave: T20Palette.textoSuaveMagia,
      primary: T20Palette.azulMagia,
      onPrimary: T20Palette.onAzul,
      secondary: T20Palette.bordaMagia,
      onSecondary: T20Palette.textoMagia,
      erro: T20Palette.erroEscuro,
      onErro: T20Palette.onErroEscuro,
      bordaSutil: T20Palette.bordaMagia,
      bordaEnfase: T20Palette.azulMagia,
      destaque: T20Palette.azulMagia,
      vitalPv: T20Palette.pvClaro,
      vitalPm: T20Palette.azulMagia,
      magia: T20Palette.azulMagia,
      sucesso: T20Palette.sucessoEscuro,
      aviso: T20Palette.avisoEscuro,
      appBarFundo: T20Palette.superficieMagia,
      appBarTexto: T20Palette.textoMagia,
    ),
    T20Contexto.mestre => const _Spec(
      brilho: Brightness.dark,
      fundo: T20Palette.vinhoFundo,
      superficie: T20Palette.vinhoSuperficie,
      superficieAlt: T20Palette.vinhoAlt,
      texto: T20Palette.textoMestre,
      textoSuave: T20Palette.textoSuaveMestre,
      primary: T20Palette.vermelho,
      onPrimary: T20Palette.onVermelho,
      secondary: T20Palette.ouro,
      onSecondary: T20Palette.vinhoFundo,
      erro: T20Palette.erroEscuro,
      onErro: T20Palette.onErroEscuro,
      bordaSutil: T20Palette.vinhoBorda,
      bordaEnfase: T20Palette.ouro,
      destaque: T20Palette.ouro,
      vitalPv: T20Palette.pvMestre,
      vitalPm: T20Palette.azulMagia,
      magia: T20Palette.azulMagia,
      sucesso: T20Palette.sucessoEscuro,
      aviso: T20Palette.avisoEscuro,
      appBarFundo: T20Palette.vinhoSuperficie,
      appBarTexto: T20Palette.ouro,
    ),
  };
}

class _Spec {
  const _Spec({
    required this.brilho,
    required this.fundo,
    required this.superficie,
    required this.superficieAlt,
    required this.texto,
    required this.textoSuave,
    required this.primary,
    required this.onPrimary,
    required this.secondary,
    required this.onSecondary,
    required this.erro,
    required this.onErro,
    required this.bordaSutil,
    required this.bordaEnfase,
    required this.destaque,
    required this.vitalPv,
    required this.vitalPm,
    required this.magia,
    required this.sucesso,
    required this.aviso,
    required this.appBarFundo,
    required this.appBarTexto,
  });

  final Brightness brilho;
  final Color fundo, superficie, superficieAlt, texto, textoSuave;
  final Color primary, onPrimary, secondary, onSecondary, erro, onErro;
  final Color bordaSutil, bordaEnfase, destaque;
  final Color vitalPv, vitalPm, magia, sucesso, aviso, appBarFundo, appBarTexto;
}
