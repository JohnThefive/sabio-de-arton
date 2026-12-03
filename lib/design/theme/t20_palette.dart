import 'package:flutter/painting.dart';

/// ÚNICO arquivo do projeto autorizado a ter cores literais.
/// Os componentes nunca usam estas cores direto — use Theme.of(context) e context.t20.
/// Razões de contraste (WCAG) conferidas estão no DESIGN.md.
abstract final class T20Palette {
  static const transparente = Color(0x00000000);

  // ── Ficha: branco papel + rubi + pergaminho ──
  static const papel = Color(0xFFFBF8F1);
  static const pergaminho = Color(0xFFF1E6CC);
  static const pergaminhoEscuro = Color(0xFFC9B78D);
  static const tinta = Color(0xFF2B2420);
  static const tintaSuave = Color(0xFF5C534B);
  static const rubi = Color(0xFF9B111E);
  static const onRubi = Color(0xFFFFF8F0);
  static const ouroBorda = Color(
    0xFFA9791C,
  ); // só borda/ornamento (não é texto)
  static const ouroTexto = Color(0xFF7A5A12);
  static const roxoMagia = Color(0xFF4A2A8C); // magia sobre superfície clara
  static const erro = Color(0xFFB3261E);
  static const sucessoClaro = Color(0xFF1B6E3B);
  static const avisoClaro = Color(0xFF9A5600);

  // ── Magia: roxo escuro + azul claro ──
  static const fundoMagia = Color(0xFF1C1236);
  static const superficieMagia = Color(0xFF2A1B52);
  static const superficieAltMagia = Color(0xFF35236A);
  static const bordaMagia = Color(0xFF4A3A82);
  static const azulMagia = Color(0xFF8FD3FF); // magia sobre superfície escura
  static const onAzul = Color(0xFF10243A);
  static const textoMagia = Color(0xFFEDE8FF);
  static const textoSuaveMagia = Color(0xFFB9B0DA);
  static const pvClaro = Color(0xFFFF8F99);

  // ── Mestre / Arena: vinho + vermelho + claro + ouro ──
  static const vinhoFundo = Color(0xFF2E0C16);
  static const vinhoSuperficie = Color(0xFF44121F);
  static const vinhoAlt = Color(0xFF561A2A);
  static const vinhoBorda = Color(0xFF6B2232);
  static const vermelho = Color(0xFFC8283A);
  static const onVermelho = Color(0xFFFFF6F0);
  static const pvMestre = Color(0xFFE0475A);
  static const ouro = Color(0xFFE6B93C);
  static const textoMestre = Color(0xFFF6EDE3);
  static const textoSuaveMestre = Color(0xFFD2B9B4);

  // ── Semânticas em contextos escuros ──
  static const erroEscuro = Color(0xFFFFB4AB);
  static const onErroEscuro = Color(0xFF690005);
  static const sucessoEscuro = Color(0xFF3DDC97);
  static const avisoEscuro = Color(0xFFFFB74D);
}
