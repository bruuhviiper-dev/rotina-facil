import 'package:flutter/material.dart';

/// Um ícone selecionável para um hábito.
class IconOption {
  final String key;
  final IconData icon;
  const IconOption(this.key, this.icon);
}

/// Categoria de ícones exibida no seletor.
class IconCategory {
  final String name;
  final List<IconOption> icons;
  const IconCategory(this.name, this.icons);
}

/// Catálogo de ícones vetoriais (Material) usados como ícone do hábito.
///
/// Substitui o antigo sistema baseado em emoji. O hábito guarda apenas a
/// [IconOption.key] (string), resolvida em [IconData] por [resolve].
class AppIcons {
  AppIcons._();

  static const List<IconCategory> categories = [
    IconCategory('Saúde', [
      IconOption('water', Icons.water_drop_rounded),
      IconOption('run', Icons.directions_run_rounded),
      IconOption('gym', Icons.fitness_center_rounded),
      IconOption('meditate', Icons.self_improvement_rounded),
      IconOption('bike', Icons.directions_bike_rounded),
      IconOption('food', Icons.restaurant_rounded),
      IconOption('medication', Icons.medication_rounded),
      IconOption('sleep', Icons.bedtime_rounded),
      IconOption('mind', Icons.psychology_rounded),
      IconOption('heartbeat', Icons.monitor_heart_rounded),
    ]),
    IconCategory('Estudo', [
      IconOption('book', Icons.menu_book_rounded),
      IconOption('write', Icons.edit_rounded),
      IconOption('laptop', Icons.laptop_mac_rounded),
      IconOption('school', Icons.school_rounded),
      IconOption('note', Icons.description_rounded),
      IconOption('science', Icons.science_rounded),
      IconOption('language', Icons.record_voice_over_rounded),
      IconOption('listen', Icons.headphones_rounded),
      IconOption('reading', Icons.auto_stories_rounded),
      IconOption('math', Icons.calculate_rounded),
    ]),
    IconCategory('Trabalho', [
      IconOption('work', Icons.work_rounded),
      IconOption('chart', Icons.bar_chart_rounded),
      IconOption('calendar', Icons.event_rounded),
      IconOption('email', Icons.email_rounded),
      IconOption('coffee', Icons.coffee_rounded),
      IconOption('design', Icons.draw_rounded),
      IconOption('growth', Icons.trending_up_rounded),
      IconOption('meeting', Icons.handshake_rounded),
      IconOption('alarm', Icons.alarm_rounded),
      IconOption('goal', Icons.track_changes_rounded),
    ]),
    IconCategory('Casa', [
      IconOption('clean', Icons.cleaning_services_rounded),
      IconOption('cook', Icons.soup_kitchen_rounded),
      IconOption('laundry', Icons.local_laundry_service_rounded),
      IconOption('plant', Icons.local_florist_rounded),
      IconOption('bed', Icons.bed_rounded),
      IconOption('pet', Icons.pets_rounded),
      IconOption('wash', Icons.wash_rounded),
      IconOption('trash', Icons.delete_rounded),
      IconOption('fix', Icons.build_rounded),
      IconOption('shop', Icons.shopping_cart_rounded),
    ]),
    IconCategory('Bem-estar', [
      IconOption('spa', Icons.spa_rounded),
      IconOption('sunrise', Icons.wb_twilight_rounded),
      IconOption('moon', Icons.nightlight_rounded),
      IconOption('journal', Icons.book_rounded),
      IconOption('art', Icons.palette_rounded),
      IconOption('music', Icons.music_note_rounded),
      IconOption('game', Icons.sports_esports_rounded),
      IconOption('nature', Icons.park_rounded),
      IconOption('sun', Icons.light_mode_rounded),
      IconOption('love', Icons.favorite_rounded),
    ]),
    IconCategory('Hábitos', [
      IconOption('no_smoke', Icons.smoke_free_rounded),
      IconOption('no_drink', Icons.no_drinks_rounded),
      IconOption('no_phone', Icons.mobile_off_rounded),
      IconOption('savings', Icons.savings_rounded),
      IconOption('done', Icons.check_circle_rounded),
      IconOption('streak', Icons.local_fire_department_rounded),
      IconOption('star', Icons.star_rounded),
      IconOption('celebrate', Icons.celebration_rounded),
      IconOption('hydrate', Icons.local_drink_rounded),
      IconOption('treat', Icons.cookie_rounded),
    ]),
  ];

  /// Lista plana de todas as opções.
  static List<IconOption> get all =>
      categories.expand((c) => c.icons).toList();

  static final Map<String, IconData> _byKey = {
    for (final o in all) o.key: o.icon,
  };

  /// Mapa de compatibilidade: dados antigos guardavam emojis.
  static const Map<String, String> _legacyEmoji = {
    '💧': 'water',
    '🏃': 'run',
    '🏋️': 'gym',
    '🧘': 'meditate',
    '🚴': 'bike',
    '🥗': 'food',
    '💊': 'medication',
    '😴': 'sleep',
    '🧠': 'mind',
    '📚': 'book',
    '✏️': 'write',
    '💻': 'laptop',
    '🎓': 'school',
    '📝': 'note',
    '🎧': 'listen',
    '📖': 'reading',
    '💼': 'work',
    '📊': 'chart',
    '📅': 'calendar',
    '🗓️': 'calendar',
    '☕': 'coffee',
    '🤝': 'meeting',
    '⏰': 'alarm',
    '🎯': 'goal',
    '🧹': 'clean',
    '🍳': 'cook',
    '🪴': 'plant',
    '🛏️': 'bed',
    '🐕': 'pet',
    '🛒': 'shop',
    '🙏': 'spa',
    '🌅': 'sunrise',
    '🌙': 'moon',
    '🎨': 'art',
    '🎵': 'music',
    '🎮': 'game',
    '🌳': 'nature',
    '☀️': 'sun',
    '❤️': 'love',
    '🚭': 'no_smoke',
    '🍷': 'no_drink',
    '📵': 'no_phone',
    '💰': 'savings',
    '✅': 'done',
    '🔥': 'streak',
    '⭐': 'star',
    '🎉': 'celebrate',
    '🥤': 'hydrate',
    '🍫': 'treat',
  };

  /// Chave padrão (primeiro ícone).
  static String get defaultKey => categories.first.icons.first.key;

  /// Resolve a chave (ou emoji legado) salva em um [IconData].
  static IconData resolve(String key) {
    final direct = _byKey[key];
    if (direct != null) return direct;
    final legacy = _legacyEmoji[key];
    if (legacy != null) return _byKey[legacy] ?? Icons.bolt_rounded;
    return Icons.bolt_rounded;
  }
}
