enum ReactionKind { quick, animated }

class ReactionCatalogItem {
  const ReactionCatalogItem({
    required this.id,
    required this.glyph,
    required this.label,
    required this.kind,
  });

  final String id;
  final String glyph;
  final String label;
  final ReactionKind kind;
}

class ReactionCatalog {
  ReactionCatalog._();

  static const List<ReactionCatalogItem> animated = [
    ReactionCatalogItem(
      id: 'heart',
      glyph: '❤️',
      label: 'Heart',
      kind: ReactionKind.animated,
    ),
    ReactionCatalogItem(
      id: 'fire',
      glyph: '🔥',
      label: 'Fire',
      kind: ReactionKind.animated,
    ),
    ReactionCatalogItem(
      id: 'laugh',
      glyph: '😂',
      label: 'Laugh',
      kind: ReactionKind.animated,
    ),
    ReactionCatalogItem(
      id: 'clap',
      glyph: '👏',
      label: 'Clap',
      kind: ReactionKind.animated,
    ),
    ReactionCatalogItem(
      id: 'party',
      glyph: '🎉',
      label: 'Party',
      kind: ReactionKind.animated,
    ),
  ];

  static const List<ReactionCatalogItem> quick = [
    ReactionCatalogItem(
      id: 'like',
      glyph: '👍',
      label: 'Like',
      kind: ReactionKind.quick,
    ),
    ReactionCatalogItem(
      id: 'love',
      glyph: '❤️',
      label: 'Love',
      kind: ReactionKind.quick,
    ),
    ReactionCatalogItem(
      id: 'haha',
      glyph: '😂',
      label: 'Haha',
      kind: ReactionKind.quick,
    ),
    ReactionCatalogItem(
      id: 'wow',
      glyph: '😮',
      label: 'Wow',
      kind: ReactionKind.quick,
    ),
    ReactionCatalogItem(
      id: 'sad',
      glyph: '😢',
      label: 'Sad',
      kind: ReactionKind.quick,
    ),
    ReactionCatalogItem(
      id: 'thanks',
      glyph: '🙏',
      label: 'Thanks',
      kind: ReactionKind.quick,
    ),
    ReactionCatalogItem(
      id: 'hundred',
      glyph: '💯',
      label: '100',
      kind: ReactionKind.quick,
    ),
    ReactionCatalogItem(
      id: 'eyes',
      glyph: '👀',
      label: 'Eyes',
      kind: ReactionKind.quick,
    ),
  ];

  static bool isAnimated(String glyph) =>
      animated.any((e) => e.glyph == glyph);

  static String? idForGlyph(String glyph) {
    for (final item in [...animated, ...quick]) {
      if (item.glyph == glyph) return item.id;
    }
    return null;
  }
}
