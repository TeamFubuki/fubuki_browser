class SettingsSearchFilter {
  const SettingsSearchFilter._();

  static bool matches({
    required String query,
    required Iterable<String> fields,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) {
      return true;
    }
    return fields.join(' ').toLowerCase().contains(normalizedQuery);
  }
}
