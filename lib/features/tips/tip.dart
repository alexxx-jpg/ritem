/// A short, bundled health tip (`assets/tips/tips_<lang>.json`).
library;

/// Cycle phase or state a tip fits. [any] fits every day.
enum TipWhen {
  inPeriod,
  follicular,
  ovulation,
  luteal,
  late,
  postpartum,
  perimenopause,
  any,
}

/// Known tip topics; the content test keeps the JSON inside this set.
const kTipTopics = {
  'cramps', 'headache', 'back', 'breasts', 'fatigue', 'sleep', 'movement', //
  'food', 'bloating', 'pms', 'mood', 'anxiety', 'skin', 'discharge',
  'hotFlashes', 'nightSweats', 'postpartum', 'late', 'hygiene', 'doctor',
  'general',
};

/// Shape names a tip card can draw.
const kTipIcons = {
  'circle',
  'moon',
  'drop',
  'leaf',
  'wave',
  'heart',
  'sun',
  'cup',
};

/// The only domains a tip source may link to (bare or with `www.`).
const kTipDomains = {'nhs.uk', 'nijz.si', 'who.int', 'acog.org'};

/// Where a tip comes from; [url] opens in the external browser.
class TipSource {
  const TipSource({required this.name, required this.title, required this.url});

  factory TipSource.fromJson(Map<String, Object?> json) => TipSource(
    name: json['name']! as String,
    title: json['title']! as String,
    url: json['url']! as String,
  );

  final String name, title, url;
}

class Tip {
  const Tip({
    required this.id,
    required this.title,
    required this.tag,
    required this.paragraphs,
    required this.bullets,
    required this.seeDoctor,
    required this.calm,
    required this.source,
    required this.topics,
    required this.when,
    required this.color,
    required this.icon,
  });

  /// Throws on a missing or mistyped field, or an unknown [TipWhen] name.
  factory Tip.fromJson(Map<String, Object?> json) {
    List<String> strings(String key) => [
      for (final s in (json[key] as List<Object?>?) ?? const []) s! as String,
    ];
    return Tip(
      id: json['id']! as String,
      title: json['title']! as String,
      tag: json['tag']! as String,
      paragraphs: strings('paragraphs'),
      bullets: strings('bullets'),
      seeDoctor: (json['seeDoctor'] as bool?) ?? false,
      calm: (json['calm'] as bool?) ?? false,
      source: TipSource.fromJson(json['source']! as Map<String, Object?>),
      topics: strings('topics').toSet(),
      when: {for (final w in strings('when')) TipWhen.values.byName(w)},
      color: json['color']! as int,
      icon: json['icon']! as String,
    );
  }

  final String id, title, tag;
  final List<String> paragraphs, bullets;
  final bool seeDoctor, calm;
  final TipSource source;
  final Set<String> topics;
  final Set<TipWhen> when;

  /// Card colour index, 0..3 (into the Fun palette).
  final int color;

  /// One of [kTipIcons].
  final String icon;
}
