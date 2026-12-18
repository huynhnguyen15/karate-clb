// Japanese national holidays and Vietnamese public holidays.
// Japanese names are red. Vietnamese names are gold with a red star.

String? japaneseHolidayOn(DateTime day) {
  final year = _japaneseByYear[day.year] ??= _japaneseHolidays(day.year);
  return year['${day.month}-${day.day}'];
}

String? vietnameseHolidayOn(DateTime day) {
  if (day.month == 1 && day.day == 1) return 'Tết Dương lịch';
  if (day.month == 4 && day.day == 30) return 'Giải phóng';
  if (day.month == 5 && day.day == 1) return 'Lao động';
  if (day.month == 9 && day.day == 2) return 'Quốc khánh';

  final tet = _tetMung1[day.year];
  if (tet != null) {
    final start = DateTime(day.year, tet.$1, tet.$2);
    final delta = DateTime(day.year, day.month, day.day).difference(start).inDays;
    if (delta == 0) return 'Tết Nguyên Đán';
    if (delta == 1 || delta == 2) return 'Tết';
  }

  final gioTo = _gioToHungVuong[day.year];
  if (gioTo != null && day.month == gioTo.$1 && day.day == gioTo.$2) {
    return 'Giỗ Tổ';
  }
  return null;
}

final _japaneseByYear = <int, Map<String, String>>{};

/// Mùng 1 Tết, solar date, for the years the calendar can show.
const _tetMung1 = <int, (int, int)>{
  2024: (2, 10),
  2025: (1, 29),
  2026: (2, 17),
  2027: (2, 6),
  2028: (1, 26),
  2029: (2, 13),
  2030: (2, 2),
};

/// 10 tháng 3 âm lịch.
const _gioToHungVuong = <int, (int, int)>{
  2024: (4, 18),
  2025: (4, 7),
  2026: (4, 26),
  2027: (4, 16),
  2028: (4, 4),
  2029: (4, 23),
  2030: (4, 12),
};

Map<String, String> _japaneseHolidays(int year) {
  final names = <DateTime, String>{};
  void add(int month, int day, String name) {
    names[DateTime(year, month, day)] = name;
  }

  add(1, 1, '元日');
  add(1, _nthWeekday(year, 1, DateTime.monday, 2), '成人の日');
  add(2, 11, '建国記念の日');
  add(2, 23, '天皇誕生日');
  add(3, _equinoxDay(year, spring: true), '春分の日');
  add(4, 29, '昭和の日');
  add(5, 3, '憲法記念日');
  add(5, 4, 'みどりの日');
  add(5, 5, 'こどもの日');
  add(7, _nthWeekday(year, 7, DateTime.monday, 3), '海の日');
  add(8, 11, '山の日');
  add(9, _nthWeekday(year, 9, DateTime.monday, 3), '敬老の日');
  add(9, _equinoxDay(year, spring: false), '秋分の日');
  add(10, _nthWeekday(year, 10, DateTime.monday, 2), 'スポーツの日');
  add(11, 3, '文化の日');
  add(11, 23, '勤労感謝の日');

  final base = names.keys.toList();
  for (final day in base) {
    if (day.weekday != DateTime.sunday) continue;
    var substitute = day.add(const Duration(days: 1));
    while (names.containsKey(substitute)) {
      substitute = substitute.add(const Duration(days: 1));
    }
    names[substitute] = '振替休日';
  }

  final marked = names.keys.toList();
  for (final day in marked) {
    final between = day.add(const Duration(days: 1));
    final after = day.add(const Duration(days: 2));
    if (names.containsKey(after) && !names.containsKey(between)) {
      names[between] = '国民の休日';
    }
  }

  return {
    for (final entry in names.entries) '${entry.key.month}-${entry.key.day}': entry.value,
  };
}

int _nthWeekday(int year, int month, int weekday, int n) {
  final first = DateTime(year, month, 1);
  final delta = (weekday - first.weekday + 7) % 7;
  return 1 + delta + (n - 1) * 7;
}

/// Official equinox rule used for 1980–2099.
int _equinoxDay(int year, {required bool spring}) {
  final from1980 = year - 1980;
  final base = spring ? 20.8431 : 23.2488;
  return (base + 0.242194 * from1980).floor() - (from1980 / 4).floor();
}
