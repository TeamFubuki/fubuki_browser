class AdblockFilterService {
  const AdblockFilterService._();

  static const List<String> defaultFilters = [
    '||doubleclick.net^',
    '||googlesyndication.com^',
    '||googleadservices.com^',
    '||adnxs.com^',
    '||taboola.com^',
    '||outbrain.com^',
    '||criteo.com^',
    '||amazon-adsystem.com^',
    '||ads-twitter.com^',
    '||adservice.google.com^',
    '||scorecardresearch.com^',
    '*/ads/*',
    '*?ad_unit=*',
    '*&ad_unit=*',
    '*bannerads*',
    '*prebid*',
  ];
}

class AdblockFilterRule {
  const AdblockFilterRule._({
    required this.raw,
    required _AdblockFilterKind kind,
    this.pattern = '',
  }) : _kind = kind;

  factory AdblockFilterRule.parse(String raw) {
    final normalized = raw.trim();
    if (normalized.startsWith('||') && normalized.endsWith('^')) {
      return AdblockFilterRule._(
        raw: normalized,
        kind: _AdblockFilterKind.hostAnchored,
        pattern: normalized.substring(2, normalized.length - 1).toLowerCase(),
      );
    }
    if (normalized.contains('*')) {
      return AdblockFilterRule._(
        raw: normalized,
        kind: _AdblockFilterKind.urlWildcard,
        pattern: normalized.toLowerCase(),
      );
    }
    return AdblockFilterRule._(
      raw: normalized,
      kind: _AdblockFilterKind.hostContains,
      pattern: normalized.toLowerCase(),
    );
  }

  final String raw;
  final _AdblockFilterKind _kind;
  final String pattern;

  bool matches(String url) {
    final uri = Uri.tryParse(url);
    final host = uri?.host.toLowerCase() ?? '';
    final normalizedUrl = url.toLowerCase();

    return switch (_kind) {
      _AdblockFilterKind.hostAnchored =>
        host == pattern || host.endsWith('.$pattern'),
      _AdblockFilterKind.hostContains =>
        host.isNotEmpty && host.contains(pattern),
      _AdblockFilterKind.urlWildcard => _matchWildcard(normalizedUrl, pattern),
    };
  }

  static bool _matchWildcard(String value, String pattern) {
    final segments = pattern.split('*');
    var cursor = 0;
    for (final segment in segments) {
      if (segment.isEmpty) {
        continue;
      }
      final index = value.indexOf(segment, cursor);
      if (index == -1) {
        return false;
      }
      cursor = index + segment.length;
    }
    return true;
  }
}

enum _AdblockFilterKind {
  hostAnchored,
  hostContains,
  urlWildcard,
}
