import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import 'core.dart';

const green = Color(0xff205B47);
const cream = Color(0xffF4F6EF);
void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(PantryApp(prefs: prefs));
}

class PantryApp extends StatefulWidget {
  final SharedPreferences prefs;
  const PantryApp({super.key, required this.prefs});
  @override
  State<PantryApp> createState() => _PantryAppState();
}

class _PantryAppState extends State<PantryApp> {
  String? studentId;
  List<Food> foods = [];
  Timer? timer;
  @override
  void initState() {
    super.initState();
    studentId = widget.prefs.getString('studentId');
    final raw = widget.prefs.getString('foods');
    if (raw != null) {
      foods = (jsonDecode(raw) as List)
          .map((e) => Food.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    }
    timer = Timer.periodic(const Duration(minutes: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  Future<void> setup(String id) async {
    await widget.prefs.setString('studentId', id);
    if (mounted) setState(() => studentId = id);
  }

  Future<void> save(List<Food> next) async {
    final ok = await widget.prefs.setString(
      'foods',
      jsonEncode(next.map((e) => e.toJson()).toList()),
    );
    if (!ok) throw Exception('Could not save items');
    if (mounted) setState(() => foods = next);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        title: 'PocketPantry',
        theme: ThemeData(
          useMaterial3: true,
          colorScheme: ColorScheme.fromSeed(seedColor: green),
          scaffoldBackgroundColor: cream,
          appBarTheme: const AppBarTheme(
            backgroundColor: cream,
            foregroundColor: green,
            centerTitle: false,
            titleTextStyle: TextStyle(
              color: green,
              fontSize: 23,
              fontWeight: FontWeight.w800,
            ),
          ),
          cardTheme: CardThemeData(
            elevation: 0,
            margin: EdgeInsets.zero,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: const BorderSide(color: Color(0xffE3E8DD)),
            ),
          ),
          filledButtonTheme: FilledButtonThemeData(
            style: FilledButton.styleFrom(
              minimumSize: const Size(0, 54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          inputDecorationTheme: InputDecorationTheme(
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(18),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xffDCE4D8)),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: const BorderSide(color: Color(0xffDCE4D8)),
            ),
          ),
        ),
        home: studentId == null
            ? SetupScreen(onSave: setup)
            : PantryScreen(
                rules: Rules.fromId(studentId!),
                foods: foods,
                onSave: save,
              ),
      );
}

class SetupScreen extends StatefulWidget {
  final Future<void> Function(String) onSave;
  const SetupScreen({super.key, required this.onSave});
  @override
  State<SetupScreen> createState() => _SetupScreenState();
}

class _SetupScreenState extends State<SetupScreen> {
  final id = TextEditingController();
  String? error;
  bool busy = false;
  @override
  void dispose() {
    id.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Icon(Icons.eco_rounded, size: 80, color: green),
                  const SizedBox(height: 20),
                  Text(
                    'PocketPantry',
                    textAlign: TextAlign.center,
                    style: Theme.of(context)
                        .textTheme
                        .headlineLarge
                        ?.copyWith(fontWeight: FontWeight.bold, color: green),
                  ),
                  const Text('Eat well. Waste less.',
                      textAlign: TextAlign.center),
                  const SizedBox(height: 40),
                  Text(
                    'Set up your pantry',
                    style: Theme.of(context).textTheme.headlineSmall,
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Enter your student ID to calculate your personal expiry, sorting and extra-field rules. Your ID stays on this device.',
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: id,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: 'Student ID',
                      errorText: error,
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: busy
                        ? null
                        : () async {
                            try {
                              Rules.fromId(id.text.trim());
                            } catch (_) {
                              setState(
                                  () => error = 'Enter at least two digits');
                              return;
                            }
                            setState(() => busy = true);
                            try {
                              await widget.onSave(id.text.trim());
                            } catch (_) {
                              if (mounted) {
                                setState(() {
                                  busy = false;
                                  error = 'Could not save. Try again.';
                                });
                              }
                            }
                          },
                    child: const Text('Get started'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

Color statusColor(String s) => s == 'Expired'
    ? const Color(0xffb42318)
    : s == 'Soon'
        ? const Color(0xff9a5800)
        : green;

class StatusChip extends StatelessWidget {
  final String value;
  const StatusChip(this.value, {super.key});
  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: statusColor(value).withValues(alpha: .10),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          value,
          style:
              TextStyle(color: statusColor(value), fontWeight: FontWeight.bold),
        ),
      );
}

class PantryScreen extends StatefulWidget {
  final Rules rules;
  final List<Food> foods;
  final Future<void> Function(List<Food>) onSave;
  const PantryScreen({
    super.key,
    required this.rules,
    required this.foods,
    required this.onSave,
  });
  @override
  State<PantryScreen> createState() => _PantryScreenState();
}

class _PantryScreenState extends State<PantryScreen> {
  String filter = 'All', query = '';
  Rules get rules => widget.rules;
  List<Food> get foods => widget.foods;
  Future<void> change(List<Food> next) async {
    try {
      await widget.onSave(next);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not save. Try again.')),
        );
      }
    }
  }

  Future<void> add() async {
    final food = await Navigator.push<Food>(
      context,
      MaterialPageRoute(
        builder: (_) => FoodForm(rules: rules, knownFoods: foods),
      ),
    );
    if (food != null && mounted) await change([...foods, food]);
  }

  @override
  Widget build(BuildContext context) {
    final today = DateTime.now();
    final sorted = sortedFoods(foods, rules, today);
    String state(Food f) => status(daysLeft(f.date, today), rules.threshold);
    final soon = sorted.where((f) => state(f) == 'Soon').toList()
      ..sort((a, b) => a.date.compareTo(b.date));
    final visible = sorted
        .where(
          (f) =>
              (filter == 'All' || state(f) == filter) &&
              f.name.toLowerCase().contains(query.toLowerCase().trim()),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text('PocketPantry (${foods.length})'),
        actions: [
          IconButton(
            tooltip: 'Your rules',
            icon: const Icon(Icons.tune_rounded),
            onPressed: () => showDialog(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('Your personal rules'),
                content: Text(
                  'Soon: 0–${rules.threshold} days\nSort: ${rules.byExpiry ? 'Expiry date' : 'Name'}\nExtra field: ${rules.extraLabel}',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: const Text('Close'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: green,
        foregroundColor: Colors.white,
        onPressed: add,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add food'),
      ),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 100),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  Container(
                    padding: const EdgeInsets.all(22),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xff164536), Color(0xff32775A)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(28),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Row(
                          children: [
                            Icon(Icons.eco_rounded, color: Color(0xffD9F3A7)),
                            SizedBox(width: 8),
                            Text(
                              'THE FRESH LIFE',
                              style: TextStyle(
                                color: Color(0xffD9F3A7),
                                letterSpacing: 2,
                                fontWeight: FontWeight.w700,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'A little fresher\nevery day.',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 29,
                            height: 1.1,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          'Know what you have. Use what you love.',
                          style: TextStyle(color: Colors.white70),
                        ),
                        const SizedBox(height: 22),
                        Row(
                          children: [
                            for (final st in ['Expired', 'Soon', 'OK'])
                              Expanded(
                                child: Container(
                                  margin: const EdgeInsets.only(right: 5),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: .12),
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Column(
                                    children: [
                                      Icon(
                                        st == 'Expired'
                                            ? Icons.warning_amber_rounded
                                            : st == 'Soon'
                                                ? Icons.schedule_rounded
                                                : Icons.check_circle_outline,
                                        color: st == 'Expired'
                                            ? const Color(0xffFFB7AD)
                                            : st == 'Soon'
                                                ? const Color(0xffFFE0A1)
                                                : const Color(0xffD9F3A7),
                                      ),
                                      Text(
                                        '${foods.where((f) => state(f) == st).length}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 26,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        st,
                                        style: const TextStyle(
                                          color: Colors.white70,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xffE5EDCE),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.lightbulb_outline_rounded,
                          color: green,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                soon.isEmpty
                                    ? 'Small habits, less waste'
                                    : 'Use it first',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  color: green,
                                ),
                              ),
                              Text(
                                soon.isEmpty
                                    ? 'Check your pantry before shopping.'
                                    : '${soon.first.name} expires ${daysText(daysLeft(soon.first.date, today))}.',
                                style: const TextStyle(color: green),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const Text(
                    'Your pantry',
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      color: green,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    rules.byExpiry ? 'Earliest expiry first' : 'Name A–Z',
                    style: const TextStyle(color: Colors.black54),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (v) => setState(() => query = v),
                    decoration: const InputDecoration(
                      hintText: 'Find a food...',
                      prefixIcon: Icon(Icons.search_rounded),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final f in ['All', 'Expired', 'Soon', 'OK'])
                        ChoiceChip(
                          label: Text(f),
                          selected: filter == f,
                          onSelected: (_) => setState(() => filter = f),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (visible.isEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 30),
                      child: Column(
                        children: [
                          const Icon(
                            Icons.inventory_2_outlined,
                            size: 54,
                            color: green,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            foods.isEmpty
                                ? 'Your pantry is empty.'
                                : 'No matching items',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (foods.isEmpty)
                            TextButton(
                              onPressed: add,
                              child: const Text('Add your first food item'),
                            ),
                        ],
                      ),
                    ),
                  for (final f in visible)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Card(
                        color: Colors.white,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 12,
                          ),
                          leading: Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color:
                                  statusColor(state(f)).withValues(alpha: .10),
                              borderRadius: BorderRadius.circular(15),
                            ),
                            child: Icon(
                              foodIcon(f.name),
                              color: statusColor(state(f)),
                            ),
                          ),
                          title: Text(
                            f.name,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          subtitle: Text(
                            '${daysText(daysLeft(f.date, today))} · ${f.extraText(rules)}',
                          ),
                          trailing: StatusChip(state(f)),
                          onTap: () async {
                            final result = await Navigator.push<DetailResult>(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    DetailScreen(food: f, rules: rules),
                              ),
                            );
                            if (result != null && mounted) {
                              await change(
                                result.deleted
                                    ? foods.where((x) => x.id != f.id).toList()
                                    : foods
                                        .map(
                                          (x) =>
                                              x.id == f.id ? result.food! : x,
                                        )
                                        .toList(),
                              );
                            }
                          },
                        ),
                      ),
                    ),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

IconData foodIcon(String name) {
  final n = name.toLowerCase();
  if (RegExp('milk|yogurt|cheese|cream').hasMatch(n)) {
    return Icons.local_drink_outlined;
  }
  if (RegExp('apple|banana|fruit|vegetable|salad').hasMatch(n)) {
    return Icons.eco_outlined;
  }
  if (RegExp('bread|cake|toast').hasMatch(n)) {
    return Icons.bakery_dining_outlined;
  }
  if (RegExp('meat|chicken|fish').hasMatch(n)) return Icons.restaurant_outlined;
  return Icons.shopping_basket_outlined;
}

class DetailResult {
  final bool deleted;
  final Food? food;
  const DetailResult({this.deleted = false, this.food});
}

class DetailScreen extends StatelessWidget {
  final Food food;
  final Rules rules;
  const DetailScreen({super.key, required this.food, required this.rules});
  @override
  Widget build(BuildContext context) {
    final d = daysLeft(food.date, DateTime.now());
    return Scaffold(
      appBar: AppBar(title: const Text('Item details')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: const Color(0xffE5EDCE),
                        borderRadius: BorderRadius.circular(22),
                      ),
                      child: Icon(foodIcon(food.name), color: green, size: 48),
                    ),
                    const SizedBox(height: 20),
                    Text(
                      food.name,
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                    const SizedBox(height: 12),
                    StatusChip(status(d, rules.threshold)),
                    const Divider(height: 40),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Expiry date'),
                      subtitle: Text('${food.expiry} · ${daysText(d)}'),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(rules.extraLabel),
                      subtitle: Text(food.extraText(rules)),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Barcode'),
                      subtitle: Text(
                        food.barcode.isEmpty ? 'Not entered' : food.barcode,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              icon: const Icon(Icons.edit),
              label: const Text('Edit'),
              onPressed: () async {
                final edited = await Navigator.push<Food>(
                  context,
                  MaterialPageRoute(
                    builder: (_) => FoodForm(rules: rules, food: food),
                  ),
                );
                if (edited != null && context.mounted) {
                  Navigator.pop(context, DetailResult(food: edited));
                }
              },
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.red.shade800,
              ),
              icon: const Icon(Icons.delete_outline),
              label: const Text('Delete'),
              onPressed: () async {
                final yes = await showDialog<bool>(
                  context: context,
                  builder: (c) => AlertDialog(
                    title: Text('Delete ${food.name}?'),
                    content: const Text(
                      'This item will be removed from your pantry.',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(c, false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(c, true),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
                if (yes == true && context.mounted) {
                  Navigator.pop(context, const DetailResult(deleted: true));
                }
              },
            ),
          ],
        ),
      ),
    );
  }
}

class FoodForm extends StatefulWidget {
  final Rules rules;
  final Food? food;
  final List<Food> knownFoods;
  const FoodForm({
    super.key,
    required this.rules,
    this.food,
    this.knownFoods = const [],
  });
  @override
  State<FoodForm> createState() => _FoodFormState();
}

class _FoodFormState extends State<FoodForm> {
  final key = GlobalKey<FormState>();
  late final TextEditingController name, barcode, extra;
  DateTime? expiry;
  String? location;
  String unit = 'pcs';
  bool loading = false;
  String? lookupMessage;
  String? dateError;
  @override
  void initState() {
    super.initState();
    final f = widget.food;
    name = TextEditingController(text: f?.name ?? '');
    barcode = TextEditingController(text: f?.barcode ?? '');
    extra = TextEditingController(text: f?.extra ?? '');
    expiry = f?.date;
    location = widget.rules.extra == 1 ? f?.extra : null;
    unit = f?.unit ?? 'pcs';
  }

  @override
  void dispose() {
    name.dispose();
    barcode.dispose();
    extra.dispose();
    super.dispose();
  }

  Future<void> lookup() async {
    final code = barcode.text.replaceAll(RegExp(r'[\s-]'), '');
    if (code.isEmpty) {
      setState(() => lookupMessage = 'Enter a barcode first');
      return;
    }
    if (!RegExp(r'^\d+$').hasMatch(code)) {
      setState(() => lookupMessage = 'Enter digits only');
      return;
    }
    barcode.text = code;
    setState(() {
      loading = true;
      lookupMessage = null;
    });
    try {
      final candidates = <String>{
        code,
        if (code.length == 12) '0$code',
        if (code.length == 13 && code.startsWith('0')) code.substring(1),
      };
      String? found;
      for (final candidate in candidates) {
        final url = Uri.https(
          'world.openfoodfacts.org',
          '/api/v2/product/$candidate.json',
          {'fields': 'product_name'},
        );
        final res = await http.get(url, headers: {
          'Accept': 'application/json'
        }).timeout(const Duration(seconds: 15));
        if (res.statusCode == 404) continue;
        if (res.statusCode != 200) throw Exception('HTTP error');
        final j = jsonDecode(res.body);
        final value = j['product']?['product_name'];
        if (j['status'] != 0 && value is String && value.trim().isNotEmpty) {
          found = value.trim();
          break;
        }
      }
      if (!mounted) return;
      setState(() {
        if (found == null) {
          lookupMessage = 'Product not found';
        } else {
          name.text = found;
          lookupMessage = 'Product found';
        }
      });
    } catch (_) {
      if (mounted) setState(() => lookupMessage = 'No connection, try again');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> pickDate() async {
    final now = DateUtils.dateOnly(DateTime.now());
    final first = widget.food == null ? now : DateTime(1900);
    final initial = expiry ?? now;
    final picked = await showDatePicker(
      context: context,
      initialDate: initial.isBefore(first) ? first : initial,
      firstDate: first,
      lastDate: DateTime(2200),
    );
    if (picked != null && mounted) {
      setState(() {
        expiry = picked;
        dateError = null;
      });
    }
  }

  void submit() {
    final valid = key.currentState!.validate();
    final invalidDate = expiry == null ||
        (widget.food == null && daysLeft(expiry!, DateTime.now()) < 0);
    setState(
      () => dateError = invalidDate ? 'Choose a valid expiry date' : null,
    );
    if (!valid || invalidDate) return;
    final v = widget.rules.extra == 1
        ? location!
        : widget.rules.extra == 2
            ? int.parse(extra.text.trim()).toString()
            : extra.text.trim();
    Navigator.pop(
      context,
      Food(
        id: widget.food?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
        name: name.text.trim(),
        expiry: dateString(expiry!),
        barcode: barcode.text.trim(),
        extra: v,
        unit: unit,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar:
            AppBar(title: Text(widget.food == null ? 'Add food' : 'Edit food')),
        body: SafeArea(
          child: Form(
            key: key,
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Food information',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 8),
                const Text('Keep track of what you have and when to use it.'),
                const SizedBox(height: 24),
                TextField(
                  controller: barcode,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Barcode (optional)',
                    prefixIcon: Icon(Icons.qr_code),
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[0-9\s-]')),
                  ],
                ),
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: loading ? null : lookup,
                  icon: loading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.search),
                  label: Text(loading ? 'Looking up…' : 'Look up'),
                ),
                if (lookupMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      lookupMessage!,
                      style: TextStyle(
                        color: lookupMessage == 'Product found'
                            ? green
                            : Colors.red.shade800,
                      ),
                    ),
                  ),
                if (lookupMessage == 'Product not found' ||
                    lookupMessage == 'No connection, try again')
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: Text(
                      'You can still enter the product name manually and save it.',
                    ),
                  ),
                if (widget.knownFoods.any((f) => f.barcode.isNotEmpty))
                  TextButton.icon(
                    onPressed: loading
                        ? null
                        : () {
                            final code = barcode.text.replaceAll(
                              RegExp(r'[\s-]'),
                              '',
                            );
                            for (final f in widget.knownFoods) {
                              if (f.barcode == code && code.isNotEmpty) {
                                setState(() => name.text = f.name);
                                return;
                              }
                            }
                            setState(
                              () => lookupMessage =
                                  'No saved match. Try Look up or enter the name.',
                            );
                          },
                    icon: const Icon(Icons.history),
                    label: const Text('Reuse saved product name'),
                  ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'Name *'),
                  validator: (v) {
                    final s = v?.trim() ?? '';
                    return s.isEmpty
                        ? 'Name is required'
                        : s.characters.length > 40
                            ? 'Name must be at most 40 characters'
                            : null;
                  },
                ),
                const SizedBox(height: 20),
                InkWell(
                  onTap: pickDate,
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: 'Expiry date *',
                      errorText: dateError,
                      suffixIcon: const Icon(Icons.calendar_today),
                    ),
                    child: Text(
                      expiry == null ? 'Choose a date' : dateString(expiry!),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final d in [0, 1, 3, 7])
                      ActionChip(
                        label: Text(
                          d == 0
                              ? 'Today'
                              : d == 1
                                  ? 'Tomorrow'
                                  : '+$d days',
                        ),
                        onPressed: () => setState(() {
                          expiry = DateUtils.dateOnly(DateTime.now())
                              .add(Duration(days: d));
                          dateError = null;
                        }),
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                if (widget.rules.extra == 1)
                  DropdownButtonFormField<String>(
                    initialValue: location,
                    decoration: const InputDecoration(
                      labelText: 'Storage location *',
                    ),
                    items: ['Fridge', 'Freezer', 'Pantry']
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) => setState(() => location = v),
                    validator: (v) => validateExtra(v ?? '', 1),
                  )
                else
                  TextFormField(
                    controller: extra,
                    keyboardType: TextInputType.numberWithOptions(
                      decimal: widget.rules.extra == 0,
                    ),
                    decoration: InputDecoration(
                      labelText: widget.rules.extra == 0
                          ? 'Price (USD) *'
                          : 'Quantity *',
                    ),
                    validator: (v) =>
                        validateExtra(v ?? '', widget.rules.extra),
                  ),
                if (widget.rules.extra == 2) ...[
                  const SizedBox(height: 20),
                  DropdownButtonFormField<String>(
                    initialValue: unit,
                    decoration: const InputDecoration(labelText: 'Unit *'),
                    items: ['pcs', 'kg', 'L']
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) => setState(() => unit = v!),
                  ),
                ],
                const SizedBox(height: 32),
                FilledButton(
                  onPressed: loading ? null : submit,
                  child: const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Save item'),
                  ),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ],
            ),
          ),
        ),
      );
}
