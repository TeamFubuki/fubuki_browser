class FtsSearchHelper {
  const FtsSearchHelper._();

  static String escapeAndPrefix(String query) {
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      return '';
    }
    final terms = trimmed.split(RegExp(r'\s+')).where((t) => t.isNotEmpty);
    final escaped = terms.map(_escapeTerm).join(' ');
    return '$escaped*';
  }

  static String _escapeTerm(String term) {
    final buffer = StringBuffer();
    for (int i = 0; i < term.length; i++) {
      final char = term[i];
      if (_isFtsSpecialChar(char)) {
        buffer.write('"');
        buffer.write(char);
        buffer.write('"');
      } else {
        buffer.write(char);
      }
    }
    return buffer.toString();
  }

  static bool _isFtsSpecialChar(String char) {
    return char == '"' ||
        char == '+' ||
        char == '-' ||
        char == '(' ||
        char == ')' ||
        char == ':' ||
        char == '*' ||
        char == '?' ||
        char == '<' ||
        char == '>' ||
        char == '[' ||
        char == ']' ||
        char == '{' ||
        char == '}' ||
        char == '^' ||
        char == '@' ||
        char == '~';
  }
}
