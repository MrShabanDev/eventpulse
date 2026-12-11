/// Quote a user-entered discovery query as one PostgREST logic-filter value.
/// Commas, parentheses and quotes must not become filter syntax. Backslashes
/// are escaped twice: first for ILIKE, then for PostgREST's quoted-value parser.
/// PostgREST/ILIKE still treats %, _ and * as pattern characters, as before.
String eventSearchFilter(String query) {
  final value = query.trim().replaceAll(r'\', r'\\\\').replaceAll('"', r'\"');
  final pattern = '"%$value%"';
  return 'title.ilike.$pattern,description.ilike.$pattern,venue.ilike.$pattern';
}
