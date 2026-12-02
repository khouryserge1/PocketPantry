class Rules {
  final int threshold;
  final bool byExpiry;
  final int extra;
  const Rules(this.threshold, this.byExpiry, this.extra);
  factory Rules.fromId(String id) {
    if (!RegExp(r'^\d{2,}$').hasMatch(id)) {
      throw FormatException('Enter a valid numeric student ID');
    }
    final digits = id.split('').map(int.parse).toList();
    return Rules(
      2 + digits.last % 5,
      digits[digits.length - 2].isEven,
      digits.reduce((a, b) => a + b) % 3,
    );
  }
  String get extraLabel =>
      ['Price', 'Storage location', 'Quantity and unit'][extra];
}

String dateString(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
int daysLeft(DateTime expiry, DateTime today) => DateTime.utc(
      expiry.year,
      expiry.month,
      expiry.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
String status(int days, int threshold) => days < 0
    ? 'Expired'
    : days <= threshold
        ? 'Soon'
        : 'OK';
String daysText(int d) => d == 0
    ? 'today'
    : d > 0
        ? 'in $d ${d == 1 ? 'day' : 'days'}'
        : '${-d} ${d == -1 ? 'day' : 'days'} ago';

class Food {
  final String id, name, expiry, barcode, extra, unit;
  const Food({
    required this.id,
    required this.name,
    required this.expiry,
    this.barcode = '',
    required this.extra,
    this.unit = 'pcs',
  });
  DateTime get date => DateTime.parse(expiry);
  String extraText(Rules r) => r.extra == 0
      ? '${double.parse(extra).toStringAsFixed(2)} USD'
      : r.extra == 1
          ? extra
          : '$extra $unit';
  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'expiry': expiry,
        'barcode': barcode,
        'extra': extra,
        'unit': unit,
      };
  factory Food.fromJson(Map<String, dynamic> j) => Food(
        id: j['id'],
        name: j['name'],
        expiry: j['expiry'],
        barcode: j['barcode'] ?? '',
        extra: j['extra'],
        unit: j['unit'] ?? 'pcs',
      );
}

List<Food> sortedFoods(List<Food> items, Rules r, DateTime today) =>
    [...items]..sort((a, b) {
        final n = a.name.toLowerCase().compareTo(b.name.toLowerCase());
        final d = daysLeft(a.date, today).compareTo(daysLeft(b.date, today));
        return r.byExpiry ? (d == 0 ? n : d) : (n == 0 ? d : n);
      });
String? validateExtra(String v, int type) {
  if (type == 0) {
    final n = double.tryParse(v.trim());
    if (n == null || !n.isFinite || n < 0) return 'Enter a price of 0 or more';
  }
  if (type == 1 && !['Fridge', 'Freezer', 'Pantry'].contains(v)) {
    return 'Choose a storage location';
  }
  if (type == 2 && (int.tryParse(v.trim()) ?? 0) <= 0) {
    return 'Enter a whole number greater than 0';
  }
  return null;
}
