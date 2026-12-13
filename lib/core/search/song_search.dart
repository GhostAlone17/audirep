import 'package:audi_rep/domain/entities/song.dart';

/// Búsqueda tolerante: ignora mayúsculas, acentos y signos, acepta las
/// palabras en cualquier orden y perdona pequeños errores al escribir.

const String _accented = 'áàäâãåéèëêíìïîóòöôõúùüûñçýÿ';
const String _plain = 'aaaaaaeeeeiiiiooooouuuuncyy';

final RegExp _separators = RegExp(r'''[\s_\-.,;:!¡?¿'"’()\[\]{}/\\&+|#*]+''');

String normalizeForSearch(String text) {
  final buffer = StringBuffer();
  for (final char in text.toLowerCase().split('')) {
    final index = _accented.indexOf(char);
    buffer.write(index >= 0 ? _plain[index] : char);
  }
  return buffer.toString().replaceAll(_separators, ' ').trim();
}

/// Devuelve las canciones que coinciden, las mejores primero.
///
/// [field] puede ser `title`, `artist`, `album` o null (todos).
List<Song> searchByRelevance(List<Song> songs, String query, {String? field}) {
  final normalized = normalizeForSearch(query);
  if (normalized.isEmpty) {
    // Solo signos (p. ej. "?"): búsqueda literal.
    final raw = query.trim().toLowerCase();
    if (raw.isEmpty) return songs;
    return songs.where((s) => s.titleLower.contains(raw)).toList();
  }
  final tokens = normalized.split(' ');

  final scored = <(int, Song)>[];
  for (final song in songs) {
    final title = field == null || field == 'title' ? song.titleSearch : '';
    final artist = field == null || field == 'artist' ? song.artistSearch : '';
    final album = field == null || field == 'album' ? song.albumSearch : '';

    var total = 0;
    var matchedAll = true;
    for (final token in tokens) {
      final score = _scoreToken(token, title, artist, album);
      if (score == 0) {
        matchedAll = false;
        break;
      }
      total += score;
    }
    if (!matchedAll) continue;
    if (title.startsWith(normalized)) {
      total += 1000;
    } else if (title.contains(normalized)) {
      total += 500;
    }
    scored.add((total, song));
  }

  scored.sort((a, b) {
    final byScore = b.$1.compareTo(a.$1);
    return byScore != 0 ? byScore : a.$2.titleLower.compareTo(b.$2.titleLower);
  });
  return [for (final entry in scored) entry.$2];
}

int _scoreToken(String token, String title, String artist, String album) {
  if (title.contains(token)) return 100;
  if (artist.contains(token)) return 80;
  if (album.contains(token)) return 60;

  // Errores de tecleo: solo en palabras de 4 letras o más.
  if (token.length < 4) return 0;
  final allowed = token.length < 7 ? 1 : 2;
  for (final text in [title, artist, album]) {
    if (text.isEmpty) continue;
    for (final word in text.split(' ')) {
      if (_distanceToPrefix(token, word) <= allowed) return 20;
    }
  }
  return 0;
}

/// Distancia de edición (con transposiciones) entre [token] y el prefijo de
/// [word] que más se le parezca.
int _distanceToPrefix(String token, String word) {
  if (word.length < token.length - 2) return token.length;
  var previous2 = <int>[];
  var previous = List<int>.generate(word.length + 1, (j) => j);
  for (var i = 1; i <= token.length; i++) {
    final current = List<int>.filled(word.length + 1, i);
    for (var j = 1; j <= word.length; j++) {
      final cost = token[i - 1] == word[j - 1] ? 0 : 1;
      var best = previous[j - 1] + cost;
      if (previous[j] + 1 < best) best = previous[j] + 1;
      if (current[j - 1] + 1 < best) best = current[j - 1] + 1;
      if (i > 1 &&
          j > 1 &&
          token[i - 1] == word[j - 2] &&
          token[i - 2] == word[j - 1] &&
          previous2[j - 2] + 1 < best) {
        best = previous2[j - 2] + 1;
      }
      current[j] = best;
    }
    previous2 = previous;
    previous = current;
  }
  return previous.reduce((a, b) => a < b ? a : b);
}
