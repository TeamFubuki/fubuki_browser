class LibrarySearchFilter {
  const LibrarySearchFilter._();

  static bool matches({
    required String title,
    required String url,
    required String query,
  }) {
    final normalizedQuery = query.trim().toLowerCase();
    if (normalizedQuery.isEmpty) {
      return true;
    }
    return title.toLowerCase().contains(normalizedQuery) ||
        url.toLowerCase().contains(normalizedQuery);
  }
}
