import 'package:flutter/material.dart';

Color hexColor(String hex, [Color fallback = const Color(0xFFE6E0F7)]) {
  var h = hex.replaceFirst('#', '');
  if (h.length == 6) h = 'FF$h';
  final v = int.tryParse(h, radix: 16);
  return v == null ? fallback : Color(v);
}

/// Waktu sekarang di WIB (UTC+7), tanpa paket timezone.
DateTime nowWib() => DateTime.now().toUtc().add(const Duration(hours: 7));

DateTime toWib(DateTime t) => t.toUtc().add(const Duration(hours: 7));

String clockWib([DateTime? t]) {
  final w = t == null ? nowWib() : toWib(t);
  return '${w.hour.toString().padLeft(2, '0')}.${w.minute.toString().padLeft(2, '0')}';
}

String ymd(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

/// Sisa hari menuju tanggal ketemuan (YYYY-MM-DD, WIB). null kalau belum diisi.
int? daysUntil(String? ymdStr) {
  if (ymdStr == null || ymdStr.length < 10) return null;
  final t = DateTime.tryParse(ymdStr.substring(0, 10));
  if (t == null) return null;
  final today = nowWib();
  final a = DateTime.utc(today.year, today.month, today.day);
  final b = DateTime.utc(t.year, t.month, t.day);
  final d = b.difference(a).inDays;
  return d < 0 ? 0 : d;
}

String hLabel(int? days) => days == null ? '—' : (days == 0 ? 'Hari H!' : 'H-$days');

const _bulan = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String tglPendek(DateTime? t) {
  if (t == null) return '—';
  final w = toWib(t);
  return '${w.day} ${_bulan[w.month - 1]} ${w.year}';
}

/// "Pagi ini · 07.15 WIB", "Kemarin · 21.40", "3 Des · 08.12".
String waktuRelatif(DateTime? t) {
  if (t == null) return '';
  final w = toWib(t);
  final n = nowWib();
  final dayDiff = DateTime.utc(n.year, n.month, n.day).difference(DateTime.utc(w.year, w.month, w.day)).inDays;
  final jam = clockWib(t);
  if (dayDiff == 0) return 'Hari ini · $jam WIB';
  if (dayDiff == 1) return 'Kemarin · $jam WIB';
  return '${w.day} ${_bulan[w.month - 1]} · $jam WIB';
}

String kapital(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

const speciesNames = {
  'kucing': 'Kucing',
  'kelinci': 'Kelinci',
  'anjing': 'Anjing',
  'penguin': 'Penguin',
  'beruang': 'Beruang',
  'rubah': 'Rubah',
  'unicorn': 'Kucing Unicorn',
};

const speciesTraits = {
  'kucing': 'Manja · senang kalau sering dielus',
  'kelinci': 'Pemalu · cepat lapar',
  'anjing': 'Setia · butuh sering diajak main',
  'penguin': 'Kalem · paling suka tidur',
  'beruang': 'Santai · porsi makannya besar',
  'rubah': 'Usil · energinya tak habis-habis',
  'unicorn': 'Langka · bulunya berkilau pelangi',
};

const speciesShortTrait = {
  'kucing': 'Manja',
  'kelinci': 'Pemalu',
  'anjing': 'Setia',
  'penguin': 'Kalem',
  'beruang': 'Santai',
  'rubah': 'Usil',
  'unicorn': 'Langka, berkilau',
};
