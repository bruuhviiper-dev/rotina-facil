import 'package:flutter/material.dart';

/// 10 cores predefinidas para os hábitos.
class HabitColors {
  HabitColors._();

  static const List<Color> palette = [
    Color(0xFF6C63FF), // roxo
    Color(0xFF3B82F6), // azul
    Color(0xFF22C55E), // verde
    Color(0xFFF59E0B), // amarelo
    Color(0xFFF4845F), // laranja
    Color(0xFFF72585), // rosa
    Color(0xFFEF4444), // vermelho
    Color(0xFF0EA5E9), // ciano
    Color(0xFF14B8A6), // teal
    Color(0xFF8B5CF6), // violeta
  ];

  static Color byValue(int value) => Color(value);
}
