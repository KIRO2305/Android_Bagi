import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:path_provider/path_provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:provider/provider.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';

const kDarkModeKey = 'app_theme_dark_mode';
const kUserNameKey = 'user_display_name';
const kNotesKey = 'lab11_notes_json';
const purple = Color(0xFF6458E8);
const canvas = Color(0xFFF5F6FA);
final darkModeNotifier = ValueNotifier<bool>(false);
final userNameNotifier = ValueNotifier<String>('Guest User');

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    final prefs = await SharedPreferences.getInstance();
    darkModeNotifier.value = prefs.getBool(kDarkModeKey) ?? false;
    final name = (
        prefs.getString(kUserNameKey) ?? 'Guest User'
    ).trim();
    userNameNotifier.value = name.isEmpty ? 'Guest User' : name;
  } catch (e) {
    debugPrint('Pre-load error: $e');
  }
  runApp(
      MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => CartProvider()),
            ChangeNotifierProvider(create: (_) => CloudCartProvider()),
          ],
          child: const StudentHubCompleteApp()
      )
  );
}

bool darkOf(BuildContext c) => Theme.of(c).brightness == Brightness.dark;
Color cardColor(BuildContext c) => darkOf(c) ? const Color(0xFF1F1F2B) : Colors.white;
Color softColor(BuildContext c) => darkOf(c) ? const Color(0xFF2B2B3A) : canvas;
String cash(double value) {
  final s = value.toStringAsFixed(value % 1 == 0 ? 0 : 2);
  final parts = s.split('.');
  final whole = parts.first.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (_) => ' '
  );
  return '${[whole, ...parts.skip(1)].join('.')} ₸';
}
String usd(double v) => '\$${v.toStringAsFixed(2)}';
String dateLabel(DateTime d) => '${d.day.toString().padLeft(2, '0')}.${d.month.toString().padLeft(2, '0')}.${d.year}';

class StudentHubCompleteApp extends StatelessWidget {
  const StudentHubCompleteApp({
    super.key
  });
  ThemeData theme(Brightness brightness) => ThemeData(
    useMaterial3: true,
    scaffoldBackgroundColor: brightness == Brightness.dark ? const Color(0xFF121218) : canvas,
    colorScheme: ColorScheme.fromSeed(
        seedColor: purple,
        brightness: brightness
    ),
    appBarTheme: const AppBarTheme(
        backgroundColor: purple,
        foregroundColor: Colors.white
    ),
  );
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: darkModeNotifier,
    builder: (context, dark, _) => MaterialApp(
      title: 'Student Hub Bagi',
      debugShowCheckedModeBanner: false,
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: const StudentHubHome(),
    ),
  );
}

class Course {
  final int id;
  final String title,
      category,
      description;
  final double price,
      rating;
  final IconData icon;
  final Color color;
  const Course(
      this.id,
      this.title,
      this.category,
      this.description,
      this.price,
      this.rating,
      this.icon,
      this.color
      );
}

final List<Course> allCourses = List.generate(
    32,
        (i) {
      const names = [
        'Probability Theory',
        'Digital Transformation',
        'iOS Development',
        'Android Development',
        'Operations Management',
        'UI/UX Design',
        'Flutter Fundamentals',
        'Dart Programming',
        'Python Basics',
        'Web Development',
        'React Fundamentals',
        'Data Analytics',
        'Digital Marketing',
        'Project Management',
        'Business Strategy',
        'Database Systems',
        'Machine Learning',
        'Cybersecurity',
        'Cloud Computing',
        'Graphic Design',
        'Product Design',
        'Financial Literacy',
        'Statistics',
        'Leadership',
        'Mobile UI Design',
        'Computer Vision',
        'Java Fundamentals',
        'Algorithms',
        'E-Commerce',
        'Entrepreneurship',
        'Excel Analytics',
        'Public Speaking'
      ];
      const cats = [
        'Technology',
        'Business',
        'Design',
        'Mathematics'
      ];
      const icons = [
        Icons.computer,
        Icons.business_center,
        Icons.palette,
        Icons.calculate
      ];
      const colors = [
        Color(0xFF4E88DE),
        Color(0xFF8F62CC),
        Color(0xFFE59A45),
        Color(0xFF36A48C)
      ];
      final k = i % 4;
      return Course(
          i + 1,
          names[i],
          cats[k],
          'Learn ${names[i].toLowerCase()} through practical examples, guided exercises and hands-on projects. Build real-world skills and follow your progress in Student Hub.',
          15000.0 + (i % 7) * 5000,
          4.2 + (i % 8) * 0.1,
          icons[k],
          colors[k]
      );
    }
);

class TaskItem {
  final int id;
  String title;
  bool done;
  TaskItem(
      {
        required this.id,
        required this.title,
        this.done = false
      }
      );
  Map<String,
      dynamic> toJson() => {
    'id': id,
    'title': title,
    'done': done
  };
  factory TaskItem.fromJson(Map<String, dynamic> m) => TaskItem(
      id: (m['id'] as num).toInt(),
      title: (m['title'] ?? '').toString(),
      done: m['done'] == true
  );
}

class NoteItem {
  final int id;
  String title,
      dateText;
  bool isCompleted;
  NoteItem(
      {
        required this.id,
        required this.title,
        required this.dateText,
        this.isCompleted = false
      }
      );
  Map<String,
      dynamic> toJson() => {
    'id': id,
    'title': title,
    'dateText': dateText,
    'isCompleted': isCompleted
  };
  factory NoteItem.fromJson(Map<String, dynamic> m) => NoteItem(
      id: (m['id'] as num).toInt(),
      title: (m['title'] ?? '').toString(),
      dateText: (m['dateText'] ?? '').toString(),
      isCompleted: m['isCompleted'] == true
  );
}

class MoneyItem {
  final int id;
  final String title,
      category;
  final double amount;
  final bool income;
  final DateTime date;
  MoneyItem(
      {
        required this.id,
        required this.title,
        required this.category,
        required this.amount,
        required this.income,
        required this.date
      }
      );
  Map<String,
      dynamic> toJson() => {
    'id': id,
    'title': title,
    'category': category,
    'amount': amount,
    'income': income,
    'date': date.toIso8601String()
  };
  factory MoneyItem.fromJson(Map<String, dynamic> m) => MoneyItem(
      id: int.tryParse('${m['id']}') ?? 0,
      title: '${m['title']}',
      category: '${m['category']}',
      amount: (m['amount'] as num).toDouble(),
      income: (m['isIncome'] ?? m['income']) == true,
      date: DateTime.parse('${m['date']}')
  );
}

class Product {
  final int id;
  final String name,
      category;
  final double price;
  final IconData icon;
  final Color color;
  const Product(
      {
        required this.id,
        required this.name,
        required this.category,
        required this.price,
        required this.icon,
        required this.color
      }
      );
}

const cartProducts = <Product>[
  Product(
      id: 1,
      name: 'Wireless Headphones',
      category: 'Audio',
      price: 40000,
      icon: Icons.headphones,
      color: Color(0xFF6C5CE7)
  ),
  Product(
      id: 2,
      name: 'Smart Watch',
      category: 'Wearable',
      price: 55000,
      icon: Icons.watch,
      color: Color(0xFF2D9CDB)
  ),
  Product(
      id: 3,
      name: 'Laptop Stand',
      category: 'Accessories',
      price: 18000,
      icon: Icons.laptop,
      color: Color(0xFFE59A45)
  ),
  Product(
      id: 4,
      name: 'Mechanical Keyboard',
      category: 'PC',
      price: 32000,
      icon: Icons.keyboard,
      color: Color(0xFFE056FD)
  ),
  Product(
      id: 5,
      name: 'USB-C Hub',
      category: 'Accessories',
      price: 15000,
      icon: Icons.usb,
      color: Color(0xFFE056FD)
  ),
  Product(
      id: 6,
      name: 'Power Bank',
      category: 'Gadgets',
      price: 22000,
      icon: Icons.battery_charging_full,
      color: Color(0xFFEB5757)
  ),
];

class CartProvider extends ChangeNotifier {
  final List<Product> _items = [];
  List<Product> get items => List.unmodifiable(_items);
  int get count => _items.length;
  double get total => _items.fold<double>(0, (sum, p) => sum + p.price);
  bool contains(Product p) => _items.any((e) => e.id == p.id);
  void toggle(Product p) {
    if (contains(p)) {
      remove(p);
    } else {
      _items.add(p);
      notifyListeners();
    }
  }
  void remove(Product p) {
    _items.removeWhere((e) => e.id == p.id);
    notifyListeners();
  }
  void clear() {
    if (_items.isNotEmpty) {
      _items.clear();
      notifyListeners();
    }
  }
}

Widget coloredIcon(
    IconData icon,
    Color color,
    {
      double size = 54
    }
    ) => Container(
  width: size,
  height: size,
  decoration: BoxDecoration(
      color: color.withAlpha(28),
      borderRadius: BorderRadius.circular(12)
  ),
  child: Icon(icon, color: color, size: size * .55),
);
Widget heading(String text) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
        text,
        style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold
        )
    )
);
Widget banner(Widget child) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
        color: purple,
        borderRadius: BorderRadius.circular(20)
    ),
    child: DefaultTextStyle(
        style: const TextStyle(color: Colors.white, fontSize: 15),
        child: child
    )
);
void message(BuildContext c, String text) => ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(text)));
Future<T?> openPage<T>(BuildContext c, Widget page) => Navigator.of(c).push<T>(
    MaterialPageRoute(builder: (_) => page)
);

class StudentHubHome extends StatefulWidget {
  const StudentHubHome({
    super.key
  });
  @override
  State<StudentHubHome> createState() => _StudentHubHomeState();
}

class _StudentHubHomeState extends State<StudentHubHome> {
  int tab = 0;
  bool loading = true;
  final Set<int> saved = {},
      enrolled = {
        1,
        2,
        3,
        4
      },
      completed = {};
  final List<TaskItem> tasks = [];
  final List<MoneyItem> money = [];
  @override
  void initState() {
    super.initState();
    _load();
  }
  Future<void> _load() async {
    try {
      final p = await SharedPreferences.getInstance();
      final f = p.getStringList('hub_favorites'),
          c = p.getStringList('hub_enrolled'),
          d = p.getStringList('hub_completed');
      final t = p.getString('hub_tasks'),
          w = p.getString('wallet_transactions_v1') ?? p.getString('student_wallet_v1');
      if (!mounted) return;
      if (f != null) saved.addAll(f.map(int.tryParse).whereType<int>());
      if (c != null) {
        enrolled.clear();
        enrolled.addAll(c.map(int.tryParse).whereType<int>());
      }
      if (d != null) completed.addAll(d.map(int.tryParse).whereType<int>().where(enrolled.contains));
      if (t != null) tasks.addAll(
          (jsonDecode(t) as List).map(
                  (v) => TaskItem.fromJson(Map<String, dynamic>.from(v as Map))
          )
      );
      if (w != null) money.addAll(
          (jsonDecode(w) as List).map(
                  (v) => MoneyItem.fromJson(Map<String, dynamic>.from(v as Map))
          )
      );
    } catch (e) {
      debugPrint('Load: $e');
    }
    if (mounted) setState(() => loading = false);
  }
  Future<void> _saveQueue = Future<void>.value();
  Future<void> _save() {
    final favoritesSnapshot = saved.map((e) => '$e').toList();
    final enrolledSnapshot = enrolled.map((e) => '$e').toList();
    final completedSnapshot = completed.map((e) => '$e').toList();
    final tasksSnapshot = jsonEncode(tasks.map((e) => e.toJson()).toList());
    final walletSnapshot = jsonEncode(money.map((e) => e.toJson()).toList());
    _saveQueue = _saveQueue.then((_) async {
      try {
        final p = await SharedPreferences.getInstance();
        final results = await Future.wait<bool>([
          p.setStringList('hub_favorites', favoritesSnapshot),
          p.setStringList('hub_enrolled', enrolledSnapshot),
          p.setStringList('hub_completed', completedSnapshot),
          p.setString('hub_tasks', tasksSnapshot),
          p.setString('wallet_transactions_v1', walletSnapshot),
        ]);
        if (results.contains(false)) throw StateError('Preferences not saved');
      } catch (e) {
        debugPrint('Save: $e');
        if (mounted) message(context, 'Ошибка сохранения данных');
      }
    });
    return _saveQueue;
  }
  void _update(VoidCallback action) {
    setState(action);
    _save();
  }
  void _favorite(Course c) => _update(
          () {
        if (!saved.add(c.id)) saved.remove(c.id);
      }
  );
  Future<void> _detail(Course c) async {
    await openPage<void>(
        context,
        CourseDetail(
            course: c,
            favorite: saved.contains(c.id),
            enrolled: enrolled.contains(c.id),
            complete: completed.contains(c.id),
            onFavorite: () => _favorite(c),
            onEnroll: () => _update(
                    () {
                  if (!enrolled.add(c.id)) {
                    enrolled.remove(c.id);
                    completed.remove(c.id);
                  }
                }
            ),
            onComplete: () => _update(
                    () {
                  if (!completed.add(c.id)) completed.remove(c.id);
                }
            )
        )
    );
  }
  Future<void> _addTask() async {
    String name = '';
    final result = await showDialog<String>(
        context: context,
        builder: (ctx) => AlertDialog(
            title: const Text('Новая задача'),
            content: TextField(
                autofocus: true,
                maxLength: 100,
                onChanged: (s) => name = s,
                onSubmitted: (s) => Navigator.pop(ctx, s.trim()),
                decoration: const InputDecoration(
                    hintText: 'Что нужно сделать?',
                    border: OutlineInputBorder()
                )
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Отмена')
              ),
              FilledButton(
                  onPressed: () => Navigator.pop(ctx, name.trim()),
                  child: const Text('Добавить')
              )
            ]
        )
    );
    if (
    !mounted || result == null || result.trim().isEmpty
    ) return;
    _update(
            () => tasks.insert(
            0,
            TaskItem(
                id: DateTime.now().microsecondsSinceEpoch,
                title: result.trim()
            )
        )
    );
  }
  void _toggleTask(TaskItem t) => _update(() => t.done = !t.done);
  void _deleteTask(TaskItem t) => _update(
          () => tasks.removeWhere((e) => e.id == t.id)
  );
  void _wallet() => openPage<void>(
      context,
      WalletPage(
          items: money,
          add: (e) => _update(() => money.insert(0, e)),
          remove: (id) => _update(
                  () => money.removeWhere((e) => e.id == id)
          )
      )
  );
  Widget _courseTile(Course c) => CourseTile(
      course: c,
      favorite: saved.contains(c.id),
      onOpen: () => _detail(c),
      onFavorite: () => _favorite(c)
  );
  Widget _dashboard() {
    final my = allCourses.where((c) => enrolled.contains(c.id)).toList();
    final certs = my.where((c) => completed.contains(c.id)).toList();
    return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          banner(
              Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                        'Student Hub',
                        style: TextStyle(
                            fontSize: 25,
                            fontWeight: FontWeight.bold,
                            color: Colors.white
                        )
                    ),
                    const SizedBox(height: 8),
                    Text(
                        '${my.length} моих курсов  •  ${tasks.where((e) => e.done).length}/${tasks.length} задач выполнено'
                    )
                  ]
              )
          ),
          const SizedBox(height: 18),
          Row(
              children: [
                Expanded(
                    child: FilledButton.icon(
                        onPressed: () => setState(() => tab = 1),
                        icon: const Icon(Icons.library_books),
                        label: const Text('Каталог')
                    )
                ),
                const SizedBox(width: 8),
                Expanded(
                    child: OutlinedButton.icon(
                        onPressed: _addTask,
                        icon: const Icon(Icons.add_task),
                        label: const Text('Add Task')
                    )
                )
              ]
          ),
          OutlinedButton.icon(
              onPressed: () => openPage<void>(
                  context,
                  const CloudProductListScreen()
              ),
              icon: const Icon(Icons.cloud_outlined),
              label: const Text('Cloud Store')
          ),
          OutlinedButton.icon(
              onPressed: () => openPage<void>(context, const Lab11VaultPage()),
              icon: const Icon(Icons.storage_outlined),
              label: const Text('Notes Vault')
          ),
          OutlinedButton.icon(
              onPressed: () => openPage<void>(context, const Lab12LoginScreen()),
              icon: const Icon(Icons.account_tree_outlined),
              label: const Text('Bloc Auth & Cart')
          ),
          OutlinedButton.icon(
              onPressed: () => openPage<void>(context, const Lab13PhotoDiaryPage()),
              icon: const Icon(Icons.photo_camera_outlined),
              label: const Text('Photo Diareya')
          ),
          heading('Мои курсы'),
          if (my.isEmpty) const Text('Пока пусто. Добавь курс из каталога.'),
          ...my.map(_courseTile),
          heading('Мои сертификаты'),
          if (certs.isEmpty) const Text(
              'Заверши курс, чтобы открыть сертификат.'
          ),
          ...certs.map(
                  (c) => Card(
                  color: cardColor(context),
                  child: ListTile(
                      leading: const Icon(
                          Icons.workspace_premium,
                          color: purple,
                          size: 32
                      ),
                      title: Text(c.title),
                      subtitle: const Text('Курс завершён · Сертификат доступен'),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => openPage<void>(context, CertificateScreen(course: c))
                  )
              )
          ),
          Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                heading('Мои задачи'),
                IconButton(
                    onPressed: _addTask,
                    icon: const Icon(Icons.add_circle, color: purple)
                )
              ]
          ),
          if (tasks.isEmpty) const Text('Задач нет. Нажми Add Task.'),
          ...tasks.map(
                  (t) => TaskTile(
                  task: t,
                  toggle: () => _toggleTask(t),
                  delete: () => _deleteTask(t)
              )
          ),
        ]
    );
  }
  Widget _favorites() => ListView(
      padding: const EdgeInsets.all(16),
      children: [
        heading('Избранные курсы'),
        if (saved.isEmpty) const Text('Нажми сердечко возле курса.'),
        ...allCourses.where((c) => saved.contains(c.id)).map(_courseTile)
      ]
  );
  Widget _profile() => ListView(
      padding: const EdgeInsets.all(20),
      children: const [
        SizedBox(height: 15),
        CircleAvatar(
            radius: 44,
            child: Icon(Icons.person, size: 50)
        ),
        SizedBox(height: 16),
        Center(
            child: Text(
                'Kanatbek Bakzhol',
                style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.bold
                )
            )
        ),
        Center(
            child: Text('Digital Management & Design')
        ),
        SizedBox(height: 25),
        Card(
            child: Column(
                children: [
                  ListTile(
                      leading: Icon(Icons.school),
                      title: Text('University'),
                      subtitle: Text('Narxoz University')
                  ),
                  ListTile(
                      leading: Icon(Icons.badge_outlined),
                      title: Text('Role'),
                      subtitle: Text('Student')
                  )
                ]
            )
        )
      ]
  );
  Widget _drawerItem(
      IconData icon,
      String text,
      VoidCallback action,
      {
        String? subtitle
      }
      ) => ListTile(
      leading: Icon(icon),
      title: Text(text),
      subtitle: subtitle == null ? null : Text(subtitle),
      onTap: () {
        Navigator.pop(context);
        action();
      }
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
        title: const Text('Student Hub'),
        actions: [
          Consumer<CartProvider>(
              builder: (context, cart, _) => IconButton(
                  tooltip: 'Корзина',
                  onPressed: () => openPage<void>(context, const CartPage()),
                  icon: Badge(
                      isLabelVisible: cart.count > 0,
                      label: Text('${cart.count}'),
                      child: const Icon(Icons.shopping_cart_outlined)
                  )
              )
          )
        ]
    ),
    drawer: Drawer(
        child: SafeArea(
            child: ListView(
                children: [
                  const UserAccountsDrawerHeader(
                      decoration: BoxDecoration(color: purple),
                      accountName: Text('Kanatbek Bakzhol'),
                      accountEmail: Text('Student Hub'),
                      currentAccountPicture: CircleAvatar(child: Icon(Icons.person))
                  ),
                  _drawerItem(
                      Icons.home,
                      'Главная',
                          () => setState(() => tab = 0)
                  ),
                  _drawerItem(
                      Icons.menu_book,
                      'Каталог курсов',
                          () => setState(() => tab = 1)
                  ),
                  _drawerItem(
                      Icons.task_alt,
                      'Задачи',
                          () => setState(() => tab = 2)
                  ),
                  _drawerItem(
                      Icons.shopping_cart_outlined,
                      'Корзина',
                          () => openPage<void>(context, const CartPage()),
                      subtitle: 'Global Cart · Provider'
                  ),
                  _drawerItem(
                      Icons.cloud_outlined,
                      'Cloud Store',
                          () => openPage<void>(
                          context,
                          const CloudProductListScreen()
                      ),
                      subtitle: 'Lab 10 · REST API, Hero, карусель'
                  ),
                  _drawerItem(
                      Icons.storage_outlined,
                      'Notes Vault',
                          () => openPage<void>(context, const Lab11VaultPage()),
                      subtitle: 'Lab 11 · SharedPreferences, JSON'
                  ),
                  _drawerItem(
                      Icons.account_tree_outlined,
                      'BLoC Auth & Cart',
                          () => openPage<void>(context, const Lab12LoginScreen()),
                      subtitle: 'Lab 12 · Cubit, BLoC, Equatable'
                  ),
                  _drawerItem(
                      Icons.photo_camera_outlined,
                      'Photo Diary',
                          () => openPage<void>(context, const Lab13PhotoDiaryPage()),
                      subtitle: 'Lab 13 · Camera, Gallery, GPS'
                  ),
                  _drawerItem(
                      Icons.account_balance_wallet,
                      'Кошелёк',
                      _wallet,
                      subtitle: 'Доходы, расходы, статистика'
                  ),
                  _drawerItem(
                      Icons.favorite_border,
                      'Избранное',
                          () => setState(() => tab = 3)
                  ),
                  _drawerItem(
                      Icons.person,
                      'Профиль',
                          () => setState(() => tab = 4)
                  ),
                ]
            )
        )
    ),
    body: loading ? const Center(child: CircularProgressIndicator()) : IndexedStack(
        index: tab,
        children: [
          _dashboard(),
          CatalogPage(
              key: const ValueKey('catalog-page'),
              all: allCourses,
              saved: saved,
              enrolled: enrolled,
              open: _detail,
              toggleFavorite: _favorite
          ),
          TasksPage(
              tasks: tasks,
              add: _addTask,
              toggle: _toggleTask,
              delete: _deleteTask
          ),
          _favorites(),
          _profile()
        ]
    ),
    bottomNavigationBar: NavigationBar(
        selectedIndex: tab,
        onDestinationSelected: (i) => setState(() => tab = i),
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.home_outlined),
              label: 'Главная'
          ),
          NavigationDestination(
              icon: Icon(Icons.grid_view),
              label: 'Каталог'
          ),
          NavigationDestination(
              icon: Icon(Icons.checklist),
              label: 'Задачи'
          ),
          NavigationDestination(
              icon: Icon(Icons.favorite_border),
              label: 'Избранное'
          ),
          NavigationDestination(
              icon: Icon(Icons.person_outline),
              label: 'Профиль'
          )
        ]
    ),
  );
}

class CourseTile extends StatelessWidget {
  final Course course;
  final bool favorite;
  final VoidCallback onOpen,
      onFavorite;
  const CourseTile(
      {
        super.key,
        required this.course,
        required this.favorite,
        required this.onOpen,
        required this.onFavorite
      }
      );
  @override
  Widget build(BuildContext context) => Card(
      color: cardColor(context),
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
          contentPadding: const EdgeInsets.all(12),
          leading: coloredIcon(course.icon, course.color, size: 64),
          title: Text(
              course.title,
              style: const TextStyle(fontWeight: FontWeight.bold)
          ),
          subtitle: Text(
              '${course.category} · ★ ${course.rating.toStringAsFixed(1)}\n${cash(course.price)}'
          ),
          isThreeLine: true,
          trailing: IconButton(
              onPressed: onFavorite,
              icon: Icon(
                  favorite ? Icons.favorite : Icons.favorite_border,
                  color: favorite ? Colors.red : null
              )
          ),
          onTap: onOpen
      )
  );
}

class TaskTile extends StatelessWidget {
  final TaskItem task;
  final VoidCallback toggle,
      delete;
  const TaskTile(
      {
        super.key,
        required this.task,
        required this.toggle,
        required this.delete
      }
      );
  @override
  Widget build(BuildContext context) => Card(
      color: cardColor(context),
      child: ListTile(
          leading: Checkbox(
              value: task.done,
              onChanged: (_) => toggle()
          ),
          title: Text(
              task.title,
              style: TextStyle(
                  decoration: task.done ? TextDecoration.lineThrough : null
              )
          ),
          trailing: IconButton(
              onPressed: delete,
              icon: const Icon(Icons.delete_outline)
          ),
          onTap: toggle
      )
  );
}

class TasksPage extends StatelessWidget {
  final List<TaskItem> tasks;
  final VoidCallback add;
  final void Function(TaskItem) toggle,
      delete;
  const TasksPage(
      {
        super.key,
        required this.tasks,
        required this.add,
        required this.toggle,
        required this.delete
      }
      );
  @override
  Widget build(BuildContext context) => Column(
      children: [
        Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
                children: [
                  Expanded(child: heading('Мои задачи')),
                  FilledButton.icon(
                      onPressed: add,
                      icon: const Icon(Icons.add),
                      label: const Text('Add Task')
                  )
                ]
            )
        ),
        Expanded(
            child: tasks.isEmpty ? const Center(
                child: Text('Задач пока нет. Добавь первую!')
            ) : ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                itemCount: tasks.length,
                itemBuilder: (_, i) => TaskTile(
                    task: tasks[i],
                    toggle: () => toggle(tasks[i]),
                    delete: () => delete(tasks[i])
                )
            )
        )
      ]
  );
}

class CatalogPage extends StatefulWidget {
  final List<Course> all;
  final Set<int> saved,
      enrolled;
  final void Function(Course) open,
      toggleFavorite;
  const CatalogPage(
      {
        super.key,
        required this.all,
        required this.saved,
        required this.enrolled,
        required this.open,
        required this.toggleFavorite
      }
      );
  @override
  State<CatalogPage> createState() => _CatalogPageState();
}
class _CatalogPageState extends State<CatalogPage> {
  bool grid = false;
  String query = '';
  @override
  Widget build(BuildContext context) {
    final q = query.toLowerCase();
    final results = widget.all.where(
            (c) => c.title.toLowerCase().contains(q) || c.category.toLowerCase().contains(q)
    ).toList();
    return CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
              child: Column(
                  children: [
                    Padding(
                        padding: const EdgeInsets.fromLTRB(16, 14, 16, 4),
                        child: Row(
                            children: [
                              const Expanded(
                                  child: Text(
                                      'Global Cart Lab',
                                      style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold
                                      )
                                  )
                              ),
                              Consumer<CartProvider>(
                                  builder: (_, cart, __) => Text(
                                      '${cart.count} selected · ${cash(cart.total)}',
                                      style: const TextStyle(
                                          color: purple,
                                          fontWeight: FontWeight.w600
                                      )
                                  )
                              )
                            ]
                        )
                    ),
                    SizedBox(
                        height: 210,
                        child: ListView.separated(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                            scrollDirection: Axis.horizontal,
                            itemCount: cartProducts.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 10),
                            itemBuilder: (_, i) => ProductCard(product: cartProducts[i])
                        )
                    ),
                    const Divider(),
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: Row(
                            children: [
                              Expanded(child: heading('Каталог курсов')),
                              IconButton(
                                  onPressed: () => setState(() => grid = !grid),
                                  icon: Icon(
                                      grid ? Icons.view_list : Icons.grid_view
                                  )
                              )
                            ]
                        )
                    ),
                    Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: TextField(
                            onChanged: (s) => setState(() => query = s),
                            decoration: const InputDecoration(
                                prefixIcon: Icon(Icons.search),
                                hintText: 'Поиск курсов',
                                border: OutlineInputBorder()
                            )
                        )
                    ),
                    Padding(
                        padding: const EdgeInsets.all(12),
                        child: Align(
                            alignment: Alignment.centerLeft,
                            child: Text(
                                'Найдено: ${results.length} · ${grid ? 'Grid View' : 'List View'}'
                            )
                        )
                    ),
                  ]
              )
          ),
          if (results.isEmpty) const SliverToBoxAdapter(
              child: Center(child: Text('Курсы не найдены'))
          )
          else if (grid) SliverPadding(
              padding: const EdgeInsets.all(12),
              sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                          (_, i) => _gridCard(results[i]),
                      childCount: results.length
                  ),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 10,
                      mainAxisSpacing: 10,
                      mainAxisExtent: 225
                  )
              )
          )
          else SliverPadding(
                padding: const EdgeInsets.all(12),
                sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                            (_, i) {
                          final c = results[i];
                          return CourseTile(
                              course: c,
                              favorite: widget.saved.contains(c.id),
                              onOpen: () => widget.open(c),
                              onFavorite: () => widget.toggleFavorite(c)
                          );
                        },
                        childCount: results.length
                    )
                )
            ),
        ]
    );
  }
  Widget _gridCard(Course c) => Card(
      color: cardColor(context),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
          onTap: () => widget.open(c),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                    height: 82,
                    width: double.infinity,
                    color: c.color.withAlpha(28),
                    child: Stack(
                        children: [
                          Center(
                              child: Icon(c.icon, color: c.color, size: 45)
                          ),
                          Positioned(
                              right: 4,
                              top: 4,
                              child: IconButton(
                                  onPressed: () => widget.toggleFavorite(c),
                                  icon: Icon(
                                      widget.saved.contains(c.id) ? Icons.favorite : Icons.favorite_border,
                                      color: widget.saved.contains(c.id) ? Colors.red : purple
                                  )
                              )
                          )
                        ]
                    )
                ),
                Padding(
                    padding: const EdgeInsets.all(9),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              c.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13
                              )
                          ),
                          const SizedBox(height: 5),
                          Text(
                              '★ ${c.rating.toStringAsFixed(1)} · ${c.category}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 11, color: Colors.grey)
                          ),
                          Text(
                              cash(c.price),
                              style: const TextStyle(
                                  color: purple,
                                  fontWeight: FontWeight.bold
                              )
                          ),
                          if (widget.enrolled.contains(c.id)) const Text(
                              '✓ Мой курс',
                              style: TextStyle(color: Colors.green, fontSize: 11)
                          )
                        ]
                    )
                )
              ]
          )
      )
  );
}

class ProductCard extends StatelessWidget {
  final Product product;
  const ProductCard({
    super.key,
    required this.product
  });
  @override
  Widget build(BuildContext context) => Consumer<CartProvider>(
      builder: (_, cart, __) {
        final selected = cart.contains(product);
        return SizedBox(
            width: 205,
            child: Card(
                color: cardColor(context),
                margin: EdgeInsets.zero,
                child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                              children: [
                                coloredIcon(product.icon, product.color, size: 38),
                                const Spacer(),
                                Icon(
                                    selected ? Icons.check_circle : Icons.shopping_cart_outlined,
                                    color: selected ? Colors.green : Colors.grey
                                )
                              ]
                          ),
                          const SizedBox(height: 8),
                          Text(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontWeight: FontWeight.bold)
                          ),
                          Text(
                              product.category,
                              style: const TextStyle(fontSize: 11, color: Colors.grey)
                          ),
                          const Spacer(),
                          Text(
                              cash(product.price),
                              style: const TextStyle(
                                  color: purple,
                                  fontWeight: FontWeight.bold
                              )
                          ),
                          SizedBox(
                              width: double.infinity,
                              child: OutlinedButton(
                                  onPressed: () => cart.toggle(product),
                                  child: Text(selected ? 'Remove' : 'Add to Cart')
                              )
                          )
                        ]
                    )
                )
            )
        );
      }
  );
}

class CartPage extends StatelessWidget {
  const CartPage({
    super.key
  });
  @override
  Widget build(BuildContext context) => Consumer<CartProvider>(
      builder: (_, cart, __) => Scaffold(
          appBar: AppBar(
              title: const Text('Cart View'),
              actions: [
                if (cart.count > 0) IconButton(
                    tooltip: 'Clear All',
                    onPressed: cart.clear,
                    icon: const Icon(Icons.delete_sweep_outlined)
                )
              ]
          ),
          body: cart.count == 0 ? const Center(
              child: Text(
                  'Корзина пустая\nДобавь товар из каталога',
                  textAlign: TextAlign.center
              )
          ) : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                banner(
                    Row(
                        children: [
                          const Icon(
                              Icons.shopping_cart,
                              color: Colors.white
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                              child: Text(
                                  '${cart.count} products\nGlobal cart · live sync'
                              )
                          ),
                          Text(
                              cash(cart.total),
                              style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 20
                              )
                          )
                        ]
                    )
                ),
                const SizedBox(height: 16),
                ...cart.items.map(
                        (p) => Card(
                        color: cardColor(context),
                        child: ListTile(
                            leading: coloredIcon(p.icon, p.color),
                            title: Text(p.name),
                            subtitle: Text('${p.category} · ${cash(p.price)}'),
                            trailing: IconButton(
                                onPressed: () => cart.remove(p),
                                icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red
                                )
                            )
                        )
                    )
                ),
                heading('Total: ${cash(cart.total)}'),
                OutlinedButton.icon(
                    onPressed: cart.clear,
                    icon: const Icon(Icons.delete_sweep_outlined),
                    label: const Text('Clear All')
                )
              ]
          )
      )
  );
}

class CourseDetail extends StatefulWidget {
  final Course course;
  final bool favorite,
      enrolled,
      complete;
  final VoidCallback onFavorite,
      onEnroll,
      onComplete;
  const CourseDetail(
      {
        super.key,
        required this.course,
        required this.favorite,
        required this.enrolled,
        required this.complete,
        required this.onFavorite,
        required this.onEnroll,
        required this.onComplete
      }
      );
  @override
  State<CourseDetail> createState() => _CourseDetailState();
}
class _CourseDetailState extends State<CourseDetail> {
  late bool favorite,
      enrolled,
      complete;
  @override
  void initState() {
    super.initState();
    favorite = widget.favorite;
    enrolled = widget.enrolled;
    complete = widget.complete;
  }
  @override
  Widget build(BuildContext context) {
    final c = widget.course;
    return Scaffold(
        appBar: AppBar(
            title: const Text('Детали курса'),
            actions: [
              IconButton(
                  onPressed: () {
                    widget.onFavorite();
                    setState(() => favorite = !favorite);
                  },
                  icon: Icon(
                      favorite ? Icons.favorite : Icons.favorite_border
                  )
              )
            ]
        ),
        body: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Container(
                  height: 210,
                  decoration: BoxDecoration(
                      color: c.color.withAlpha(30),
                      borderRadius: BorderRadius.circular(20)
                  ),
                  child: Icon(c.icon, size: 95, color: c.color)
              ),
              const SizedBox(height: 20),
              Text(
                  c.title,
                  style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold
                  )
              ),
              Text(
                  '${c.category} · ★ ${c.rating.toStringAsFixed(1)}'
              ),
              Text(
                  cash(c.price),
                  style: const TextStyle(
                      color: purple,
                      fontSize: 23,
                      fontWeight: FontWeight.bold
                  )
              ),
              heading('Описание'),
              Text(
                  c.description,
                  style: const TextStyle(fontSize: 16, height: 1.5)
              ),
              const SizedBox(height: 18),
              if (enrolled) SwitchListTile(
                  title: const Text('Курс пройден'),
                  value: complete,
                  onChanged: (v) {
                    widget.onComplete();
                    setState(() => complete = v);
                  }
              ),
              if (enrolled && complete) FilledButton.icon(
                  onPressed: () => openPage<void>(context, CertificateScreen(course: c)),
                  icon: const Icon(Icons.workspace_premium),
                  label: const Text('Показать сертификат')
              ),
              FilledButton.icon(
                  onPressed: () {
                    widget.onEnroll();
                    setState(
                            () {
                          enrolled = !enrolled;
                          if (!enrolled) complete = false;
                        }
                    );
                    message(
                        context,
                        enrolled ? 'Курс добавлен в «Мои курсы»' : 'Курс удалён из «Мои курсы»'
                    );
                  },
                  icon: Icon(
                      enrolled ? Icons.remove_circle_outline : Icons.add_circle_outline
                  ),
                  label: Text(
                      enrolled ? 'Удалить из моих курсов' : 'Добавить в мои курсы'
                  )
              ),
              OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('Назад')
              )
            ]
        )
    );
  }
}

class CertificateScreen extends StatelessWidget {
  final Course course;
  const CertificateScreen({
    super.key,
    required this.course
  });
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(title: const Text('Сертификат')),
      body: SafeArea(
          child: Center(
              child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 600),
                      child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 34),
                          decoration: BoxDecoration(
                              color: const Color(0xFFFFFCF5),
                              border: Border.all(
                                  color: const Color(0xFFD5C28D),
                                  width: 6
                              ),
                              borderRadius: BorderRadius.circular(18)
                          ),
                          child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                    Icons.workspace_premium,
                                    size: 66,
                                    color: Color(0xFFB58A34)
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                    'STUDENT HUB',
                                    style: TextStyle(
                                        letterSpacing: 4,
                                        color: purple,
                                        fontWeight: FontWeight.bold
                                    )
                                ),
                                const SizedBox(height: 24),
                                const Text(
                                    'CERTIFICATE',
                                    style: TextStyle(
                                        fontSize: 29,
                                        fontWeight: FontWeight.bold,
                                        color: Color(0xFF30295E)
                                    )
                                ),
                                const Text(
                                    'OF COURSE COMPLETION',
                                    style: TextStyle(color: Color(0xFF807454))
                                ),
                                const SizedBox(height: 29),
                                const Text(
                                    'This certificate is presented to',
                                    style: TextStyle(color: Colors.black54)
                                ),
                                const SizedBox(height: 12),
                                const Text(
                                    'Kanatbek Bakzhol',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                        fontSize: 26,
                                        color: Color(0xFF30295E),
                                        fontWeight: FontWeight.bold
                                    )
                                ),
                                const Divider(color: Color(0xFFD5C28D)),
                                const Text(
                                    'For successfully completing the course',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(color: Colors.black54)
                                ),
                                const SizedBox(height: 14),
                                Text(
                                    course.title,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                        fontSize: 23,
                                        color: purple,
                                        fontWeight: FontWeight.bold
                                    )
                                ),
                                const SizedBox(height: 28),
                                const Icon(
                                    Icons.verified,
                                    size: 33,
                                    color: Color(0xFFB58A34)
                                ),
                                const Text(
                                    'COMPLETED',
                                    style: TextStyle(
                                        letterSpacing: 3,
                                        color: Color(0xFF8A6D35),
                                        fontWeight: FontWeight.bold
                                    )
                                ),
                                const SizedBox(height: 18),
                                const Text(
                                    'Generated by Student Hub · Personal progress record',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 10, color: Colors.black45)
                                )
                              ]
                          )
                      )
                  )
              )
          )
      )
  );
}

class Lab11VaultPage extends StatefulWidget {
  const Lab11VaultPage({
    super.key
  });
  @override
  State<Lab11VaultPage> createState() => _Lab11VaultPageState();
}
class _Lab11VaultPageState extends State<Lab11VaultPage> {
  final nameCtrl = TextEditingController();
  final noteCtrl = TextEditingController();
  final List<NoteItem> notes = [];
  bool loading = true;
  @override
  void initState() {
    super.initState();
    nameCtrl.text = userNameNotifier.value == 'Guest User' ? '' : userNameNotifier.value;
    _loadNotes();
  }
  @override
  void dispose() {
    nameCtrl.dispose();
    noteCtrl.dispose();
    super.dispose();
  }
  Future<void> _loadNotes() async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString(kNotesKey);
      if (!mounted) return;
      if (raw != null && raw.isNotEmpty) notes.addAll(
          (jsonDecode(raw) as List).map(
                  (v) => NoteItem.fromJson(Map<String, dynamic>.from(v as Map))
          )
      );
    } catch (e) {
      debugPrint('Lab11 load: $e');
    }
    if (mounted) setState(() => loading = false);
  }
  Future<void> _saveNotes() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(
          kNotesKey,
          jsonEncode(notes.map((e) => e.toJson()).toList())
      );
    }
    catch (e) {
      debugPrint('Lab11 save: $e');
      if (mounted) message(context, 'Ошибка сохранения заметок');
    }
  }
  Future<void> _toggleDark(bool value) async {
    darkModeNotifier.value = value;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setBool(kDarkModeKey, value);
    }
    catch (e) {
      debugPrint('Lab11 theme save: $e');
    }
  }
  Future<void> _saveName() async {
    final name = nameCtrl.text.trim();
    FocusScope.of(context).unfocus();
    if (name.isEmpty) {
      message(context, 'Введите имя');
      return;
    }
    userNameNotifier.value = name;
    try {
      final p = await SharedPreferences.getInstance();
      await p.setString(kUserNameKey, name);
      if (mounted) message(context, 'Имя сохранено');
    }
    catch (e) {
      debugPrint('Lab11 name save: $e');
      if (mounted) message(context, 'Ошибка сохранения имени');
    }
  }
  void _addNote() {
    final text = noteCtrl.text.trim();
    if (text.isEmpty) return;
    final now = DateTime.now();
    setState(
            () => notes.insert(
            0,
            NoteItem(
                id: now.microsecondsSinceEpoch,
                title: text,
                dateText: '${dateLabel(now)} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}'
            )
        )
    );
    noteCtrl.clear();
    _saveNotes();
  }
  void _toggleNote(NoteItem n, bool? value) {
    setState(() => n.isCompleted = value ?? false);
    _saveNotes();
  }
  void _deleteNote(NoteItem n) {
    setState(
            () => notes.removeWhere((e) => e.id == n.id)
    );
    _saveNotes();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: const Text('Lab 11 · Notes & Settings Vault')
      ),
      body: loading ? const Center(child: CircularProgressIndicator()) : ListView(
          padding: const EdgeInsets.all(16),
          children: [
            banner(
                Row(
                    children: [
                      const CircleAvatar(
                          radius: 28,
                          child: Icon(Icons.person, size: 30)
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                    'Добро пожаловать',
                                    style: TextStyle(color: Colors.white70)
                                ),
                                ValueListenableBuilder<String>(
                                    valueListenable: userNameNotifier,
                                    builder: (_, name, __) => Text(
                                        name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold
                                        )
                                    )
                                )
                              ]
                          )
                      )
                    ]
                )
            ),
            const SizedBox(height: 16),
            Card(
                color: cardColor(context),
                child: ValueListenableBuilder<bool>(
                    valueListenable: darkModeNotifier,
                    builder: (_, dark, __) => SwitchListTile(
                        secondary: Icon(
                            dark ? Icons.dark_mode : Icons.light_mode,
                            color: purple
                        ),
                        title: const Text('Dark Mode'),
                        subtitle: const Text('Ключ: $kDarkModeKey'),
                        value: dark,
                        onChanged: _toggleDark
                    )
                )
            ),
            Card(
                color: cardColor(context),
                child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          heading('Профиль'),
                          Row(
                              children: [
                                Expanded(
                                    child: TextField(
                                        controller: nameCtrl,
                                        maxLength: 30,
                                        textInputAction: TextInputAction.done,
                                        onSubmitted: (_) => _saveName(),
                                        decoration: const InputDecoration(
                                            labelText: 'Имя пользователя',
                                            counterText: '',
                                            border: OutlineInputBorder()
                                        )
                                    )
                                ),
                                const SizedBox(width: 10),
                                FilledButton(
                                    onPressed: _saveName,
                                    child: const Text('Save')
                                )
                              ]
                          )
                        ]
                    )
                )
            ),
            Card(
                color: cardColor(context),
                child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                        children: [
                          Row(
                              children: [
                                Expanded(child: heading('Заметки')),
                                Text(
                                    '${notes.where((n) => n.isCompleted).length}/${notes.length} выполнено',
                                    style: const TextStyle(
                                        color: purple,
                                        fontWeight: FontWeight.w600
                                    )
                                )
                              ]
                          ),
                          Row(
                              children: [
                                Expanded(
                                    child: TextField(
                                        controller: noteCtrl,
                                        maxLength: 100,
                                        onSubmitted: (_) => _addNote(),
                                        decoration: const InputDecoration(
                                            hintText: 'Новая заметка',
                                            counterText: '',
                                            border: OutlineInputBorder()
                                        )
                                    )
                                ),
                                const SizedBox(width: 10),
                                FilledButton.icon(
                                    onPressed: _addNote,
                                    icon: const Icon(Icons.add),
                                    label: const Text('Add')
                                )
                              ]
                          ),
                          if (notes.isEmpty) const Padding(
                              padding: EdgeInsets.all(14),
                              child: Text('Заметок пока нет.')
                          ),
                          ...notes.map(
                                  (n) => Container(
                                  key: ValueKey(n.id),
                                  margin: const EdgeInsets.only(top: 8),
                                  decoration: BoxDecoration(
                                      color: softColor(context),
                                      borderRadius: BorderRadius.circular(12)
                                  ),
                                  child: ListTile(
                                      leading: Checkbox(
                                          value: n.isCompleted,
                                          onChanged: (v) => _toggleNote(n, v)
                                      ),
                                      title: Text(
                                          n.title,
                                          style: TextStyle(
                                              decoration: n.isCompleted ? TextDecoration.lineThrough : null
                                          )
                                      ),
                                      subtitle: Text(
                                          n.dateText,
                                          style: const TextStyle(fontSize: 11)
                                      ),
                                      trailing: IconButton(
                                          onPressed: () => _deleteNote(n),
                                          icon: const Icon(Icons.delete_outline)
                                      ),
                                      onTap: () => _toggleNote(n, !n.isCompleted)
                                  )
                              )
                          )
                        ]
                    )
                )
            ),
            const SizedBox(height: 16),
            const Text(
                'Cold Restart Test: добавь 2 заметки, включи Dark Mode, полностью закрой приложение и открой снова.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Colors.grey)
            ),
          ]
      )
  );
}

const expenseCategories = [
  'Еда',
  'Дорога',
  'Покупки',
  'Учёба',
  'Развлечения',
  'Здоровье',
  'Другое'
];
const incomeCategories = [
  'Работа',
  'Зарплата',
  'Стипендия',
  'Подарок',
  'Другое'
];
class WalletPage extends StatefulWidget {
  final List<MoneyItem> items;
  final void Function(MoneyItem) add;
  final void Function(int) remove;
  const WalletPage(
      {
        super.key,
        required this.items,
        required this.add,
        required this.remove
      }
      );
  @override
  State<WalletPage> createState() => _WalletPageState();
}
class _WalletPageState extends State<WalletPage> {
  DateTime month = DateTime(
      DateTime.now().year,
      DateTime.now().month
  );
  Future<void> _new(bool income) async {
    final item = await openPage<MoneyItem>(context, AddMoneyPage(income: income));
    if (item != null && mounted) {
      widget.add(item);
      setState(() {});
    }
  }
  double sum(Iterable<MoneyItem> items) => items.fold<double>(0, (s, e) => s + e.amount);
  Widget _metric(String label, double v, Color color) => Expanded(
      child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: cardColor(context),
              borderRadius: BorderRadius.circular(16)
          ),
          child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                    label,
                    style: const TextStyle(fontSize: 12, color: Colors.grey)
                ),
                const SizedBox(height: 8),
                FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                        cash(v),
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: color
                        )
                    )
                )
              ]
          )
      )
  );
  Future<void> _remove(MoneyItem e) async {
    final yes = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
            title: const Text('Удалить операцию?'),
            content: Text(e.title),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx, false),
                  child: const Text('Отмена')
              ),
              TextButton(
                  onPressed: () => Navigator.pop(ctx, true),
                  child: const Text('Удалить')
              )
            ]
        )
    );
    if (yes == true && mounted) {
      widget.remove(e.id);
      setState(() {});
    }
  }
  @override
  Widget build(BuildContext context) {
    final items = widget.items;
    final incomes = sum(items.where((e) => e.income)),
        expenses = sum(items.where((e) => !e.income));
    final selected = items.where(
            (e) => e.date.year == month.year && e.date.month == month.month
    ).toList();
    final monthIncome = sum(selected.where((e) => e.income)),
        monthExpenses = sum(selected.where((e) => !e.income));
    final categories = <String,
        double>{};
    for (
    final e in selected.where((e) => !e.income)
    ) {
      categories[e.category] = (categories[e.category] ?? 0) + e.amount;
    }
    final groups = categories.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final history = List<MoneyItem>.of(items)..sort((a, b) => b.date.compareTo(a.date));
    return Scaffold(
        appBar: AppBar(title: const Text('Мой кошелёк')),
        body: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              banner(
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                            'Общий баланс',
                            style: TextStyle(color: Colors.white70)
                        ),
                        const SizedBox(height: 8),
                        FittedBox(
                            child: Text(
                                cash(incomes - expenses),
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 34,
                                    fontWeight: FontWeight.bold
                                )
                            )
                        )
                      ]
                  )
              ),
              const SizedBox(height: 16),
              Row(
                  children: [
                    IconButton(
                        onPressed: () => setState(
                                () => month = DateTime(month.year, month.month - 1)
                        ),
                        icon: const Icon(Icons.chevron_left)
                    ),
                    Expanded(
                        child: Center(
                            child: Text(
                                '${month.month.toString().padLeft(2, '0')}.${month.year}',
                                style: const TextStyle(
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold
                                )
                            )
                        )
                    ),
                    IconButton(
                        onPressed: () => setState(
                                () => month = DateTime(month.year, month.month + 1)
                        ),
                        icon: const Icon(Icons.chevron_right)
                    )
                  ]
              ),
              Row(
                  children: [
                    _metric(
                        'Доходы за месяц',
                        monthIncome,
                        Colors.green
                    ),
                    const SizedBox(width: 10),
                    _metric(
                        'Расходы за месяц',
                        monthExpenses,
                        Colors.red
                    )
                  ]
              ),
              const SizedBox(height: 16),
              Row(
                  children: [
                    Expanded(
                        child: FilledButton.icon(
                            onPressed: () => _new(true),
                            icon: const Icon(Icons.add),
                            style: FilledButton.styleFrom(backgroundColor: Colors.green),
                            label: const Text('Доход')
                        )
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                        child: FilledButton.icon(
                            onPressed: () => _new(false),
                            icon: const Icon(Icons.remove),
                            style: FilledButton.styleFrom(backgroundColor: Colors.red),
                            label: const Text('Расход')
                        )
                    )
                  ]
              ),
              const SizedBox(height: 20),
              Card(
                  color: cardColor(context),
                  child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            heading('Статистика расходов'),
                            if (groups.isEmpty) const Text('Нет расходов за выбранный месяц'),
                            ...groups.map(
                                    (e) => Padding(
                                    padding: const EdgeInsets.only(bottom: 15),
                                    child: Column(
                                        children: [
                                          Row(
                                              children: [
                                                Expanded(child: Text(e.key)),
                                                Text(
                                                    '${cash(e.value)} · ${(monthExpenses > 0 ? e.value / monthExpenses * 100 : 0).toStringAsFixed(1)}%'
                                                )
                                              ]
                                          ),
                                          const SizedBox(height: 7),
                                          LinearProgressIndicator(
                                              value: monthExpenses > 0 ? e.value / monthExpenses : 0,
                                              minHeight: 9,
                                              borderRadius: BorderRadius.circular(8)
                                          )
                                        ]
                                    )
                                )
                            )
                          ]
                      )
                  )
              ),
              heading('История операций (${history.length})'),
              if (history.isEmpty) const Text('История пока пуста'),
              ...history.map(
                      (e) => Card(
                      color: cardColor(context),
                      child: ListTile(
                          leading: CircleAvatar(
                              child: Icon(
                                  e.income ? Icons.arrow_downward : Icons.arrow_upward,
                                  color: e.income ? Colors.green : Colors.red
                              )
                          ),
                          title: Text(e.title),
                          subtitle: Text('${e.category} · ${dateLabel(e.date)}'),
                          trailing: SizedBox(
                              width: 143,
                              child: Row(
                                  children: [
                                    Expanded(
                                        child: FittedBox(
                                            fit: BoxFit.scaleDown,
                                            alignment: Alignment.centerRight,
                                            child: Text(
                                                '${e.income ? '+' : '-'}${cash(e.amount)}',
                                                style: TextStyle(
                                                    fontWeight: FontWeight.bold,
                                                    color: e.income ? Colors.green : Colors.red
                                                )
                                            )
                                        )
                                    ),
                                    IconButton(
                                        onPressed: () => _remove(e),
                                        icon: const Icon(Icons.delete_outline)
                                    )
                                  ]
                              )
                          )
                      )
                  )
              ),
            ]
        )
    );
  }
}
class AddMoneyPage extends StatefulWidget {
  final bool income;
  const AddMoneyPage({
    super.key,
    required this.income
  });
  @override
  State<AddMoneyPage> createState() => _AddMoneyPageState();
}
class _AddMoneyPageState extends State<AddMoneyPage> {
  final keyForm = GlobalKey<FormState>();
  final title = TextEditingController(),
      amount = TextEditingController();
  late String category;
  DateTime date = DateTime.now();
  @override
  void initState() {
    super.initState();
    category = (
        widget.income ? incomeCategories : expenseCategories
    ).first;
  }
  @override
  void dispose() {
    title.dispose();
    amount.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: Text(
              widget.income ? 'Добавить доход' : 'Добавить расход'
          )
      ),
      body: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
              key: keyForm,
              child: Column(
                  children: [
                    TextFormField(
                        controller: title,
                        decoration: const InputDecoration(
                            labelText: 'Название',
                            hintText: 'Например: Обед',
                            border: OutlineInputBorder()
                        ),
                        validator: (v) => v == null || v.trim().isEmpty ? 'Введите название' : null
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                        controller: amount,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                            labelText: 'Сумма в ₸',
                            border: OutlineInputBorder()
                        ),
                        validator: (v) {
                          final n = double.tryParse((v ?? '').trim().replaceAll(',', '.'));
                          return n == null || !n.isFinite || n <= 0 ? 'Введите сумму больше нуля' : null;
                        }
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                        value: category,
                        isExpanded: true,
                        decoration: const InputDecoration(
                            labelText: 'Категория',
                            border: OutlineInputBorder()
                        ),
                        items: (
                            widget.income ? incomeCategories : expenseCategories
                        ).map(
                                (c) => DropdownMenuItem(value: c, child: Text(c))
                        ).toList(),
                        onChanged: (v) {
                          if (v != null) setState(() => category = v);
                        }
                    ),
                    const SizedBox(height: 16),
                    ListTile(
                        leading: const Icon(Icons.calendar_today),
                        title: Text('Дата: ${dateLabel(date)}'),
                        trailing: const Icon(Icons.edit_calendar),
                        onTap: () async {
                          final picked = await showDatePicker(
                              context: context,
                              initialDate: date,
                              firstDate: DateTime(2020),
                              lastDate: DateTime(2100)
                          );
                          if (picked != null && mounted) setState(() => date = picked);
                        }
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: FilledButton.icon(
                            icon: const Icon(Icons.check),
                            label: const Text('Сохранить'),
                            onPressed: () {
                              if (!keyForm.currentState!.validate()) return;
                              Navigator.pop(
                                  context,
                                  MoneyItem(
                                      id: DateTime.now().microsecondsSinceEpoch,
                                      title: title.text.trim(),
                                      category: category,
                                      amount: double.parse(
                                          amount.text.trim().replaceAll(',', '.')
                                      ),
                                      income: widget.income,
                                      date: date
                                  )
                              );
                            }
                        )
                    ),
                  ]
              )
          )
      )
  );
}

const galleryCount = 3;
class CloudProduct {
  final int id,
      reviewCount;
  final String title,
      description,
      category,
      imageUrl;
  final double price,
      rating;
  const CloudProduct(
      {
        required this.id,
        required this.title,
        required this.price,
        required this.description,
        required this.category,
        required this.imageUrl,
        required this.rating,
        required this.reviewCount
      }
      );
  factory CloudProduct.fromJson(Map<String, dynamic> json) {
    final r = json['rating'];
    final rate = r is Map ? r : const {};
    return CloudProduct(
        id: (json['id'] as num?)?.toInt() ?? 0,
        title: (json['title'] ?? 'Без названия').toString(),
        price: (json['price'] as num?)?.toDouble() ?? 0.0,
        description: (json['description'] ?? '').toString(),
        category: (json['category'] ?? 'other').toString(),
        imageUrl: (json['image'] ?? '').toString(),
        rating: (rate['rate'] as num?)?.toDouble() ?? 0.0,
        reviewCount: (rate['count'] as num?)?.toInt() ?? 0
    );
  }
}
class ApiException implements Exception {
  final String message;
  ApiException(this.message);
}
String errorText(Object e) {
  if (e is ApiException) return e.message;
  if (e is TimeoutException) return 'Превышено время ожидания (10 сек)';
  if (e is FormatException) return 'Сервер вернул некорректные данные';
  return 'Нет подключения к интернету';
}
Future<List<CloudProduct>> fetchCloudProducts() async {
  final res = await http.get(
      Uri.parse('https://fakestoreapi.com/products'),
      headers: {
        'Accept': 'application/json'
      }
  ).timeout(const Duration(seconds: 10));
  if (res.statusCode == 200) {
    final data = jsonDecode(res.body);
    if (data is! List) throw const FormatException('Expected a list');
    return data.map(
            (e) => CloudProduct.fromJson(Map<String, dynamic>.from(e as Map))
    ).toList();
  }
  if (res.statusCode == 404) throw ApiException('Ресурс не найден (404)');
  if (res.statusCode >= 500) throw ApiException('Ошибка сервера (${res.statusCode})');
  throw ApiException('Ошибка запроса (${res.statusCode})');
}
class CloudCartProvider extends ChangeNotifier {
  final Map<int,
      CloudProduct> _items = {};
  int get count => _items.length;
  double get total => _items.values.fold<double>(0, (s, p) => s + p.price);
  bool contains(int id) => _items.containsKey(id);
  void toggle(CloudProduct p) {
    if (_items.remove(p.id) == null) _items[p.id] = p;
    notifyListeners();
  }
}
class CloudImage extends StatelessWidget {
  final String url;
  const CloudImage({
    super.key,
    required this.url
  });
  @override
  Widget build(BuildContext context) => Image.network(
      url,
      fit: BoxFit.contain,
      errorBuilder: (_, __, ___) => const Center(
          child: Icon(
              Icons.broken_image_outlined,
              color: Colors.grey
          )
      ),
      loadingBuilder: (_, child, progress) => progress == null ? child : const Center(
          child: SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(strokeWidth: 2)
          )
      )
  );
}
class CloudProductListScreen extends StatefulWidget {
  const CloudProductListScreen({
    super.key
  });
  @override
  State<CloudProductListScreen> createState() => _CloudProductListScreenState();
}
class _CloudProductListScreenState extends State<CloudProductListScreen> {
  List<CloudProduct> items = [];
  bool loading = true;
  String? error;
  @override
  void initState() {
    super.initState();
    load();
  }
  Future<void> load({
    bool refresh = false
  }) async {
    if (!refresh) setState(() {
      loading = true;
      error = null;
    });
    try {
      final data = await fetchCloudProducts();
      if (!mounted) return;
      setState(
              () {
            items = data;
            loading = false;
            error = null;
          }
      );
    }
    catch (e) {
      if (!mounted) return;
      if (refresh && items.isNotEmpty) {
        message(context, errorText(e));
        return;
      }
      setState(
              () {
            loading = false;
            error = errorText(e);
          }
      );
    }
  }
  Widget _tile(CloudProduct p) => Material(
      color: cardColor(context),
      child: InkWell(
          onTap: () => openPage<void>(
              context,
              CloudProductDetailScreen(product: p)
          ),
          child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                  children: [
                    Container(
                        width: 80,
                        height: 80,
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12)
                        ),
                        child: Hero(
                            tag: 'product_image_${p.id}',
                            child: CloudImage(url: p.imageUrl)
                        )
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  p.title,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontWeight: FontWeight.bold)
                              ),
                              Text(
                                  p.category,
                                  style: const TextStyle(color: Colors.grey, fontSize: 12)
                              ),
                              Row(
                                  children: [
                                    const Icon(
                                        Icons.star,
                                        size: 16,
                                        color: Colors.amber
                                    ),
                                    Text(
                                        '${p.rating.toStringAsFixed(1)} (${p.reviewCount})',
                                        style: const TextStyle(fontSize: 12)
                                    ),
                                    const Spacer(),
                                    Text(
                                        usd(p.price),
                                        style: const TextStyle(
                                            color: purple,
                                            fontWeight: FontWeight.bold
                                        )
                                    )
                                  ]
                              )
                            ]
                        )
                    ),
                    const Icon(
                        Icons.chevron_right,
                        color: Colors.grey
                    )
                  ]
              )
          )
      )
  );
  Widget _body() {
    if (loading) return const Center(child: CircularProgressIndicator());
    if (error != null) return Center(
        child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                      Icons.wifi_off,
                      size: 80,
                      color: Colors.grey
                  ),
                  heading('Что-то пошло не так'),
                  Text(error!, textAlign: TextAlign.center),
                  const SizedBox(height: 20),
                  ElevatedButton.icon(
                      onPressed: () => load(),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry Connection')
                  )
                ]
            )
        )
    );
    return RefreshIndicator(
        onRefresh: () => load(refresh: true),
        child: ListView.separated(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: items.length,
            separatorBuilder: (_, __) => const Divider(height: 1),
            itemBuilder: (_, i) => _tile(items[i])
        )
    );
  }
  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
          title: const Text('Cloud Product Explorer'),
          actions: [
            Consumer<CloudCartProvider>(
                builder: (_, cart, __) => IconButton(
                    tooltip: 'Корзина',
                    onPressed: () => message(
                        context,
                        'В корзине: ${cart.count} · ${usd(cart.total)}'
                    ),
                    icon: Badge(
                        isLabelVisible: cart.count > 0,
                        label: Text('${cart.count}'),
                        child: const Icon(Icons.shopping_cart_outlined)
                    )
                )
            )
          ]
      ),
      body: _body()
  );
}
class CloudProductDetailScreen extends StatefulWidget {
  final CloudProduct product;
  const CloudProductDetailScreen({
    super.key,
    required this.product
  });
  @override
  State<CloudProductDetailScreen> createState() => _CloudProductDetailScreenState();
}
class _CloudProductDetailScreenState extends State<CloudProductDetailScreen> {
  final controller = PageController();
  int page = 0;
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }
  void _share() {
    final link = 'narxoz://store/product/${widget.product.id}';
    final messenger = ScaffoldMessenger.of(context);
    showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (ctx) => SafeArea(
            child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      heading('Поделиться товаром'),
                      Text(
                          widget.product.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis
                      ),
                      const SizedBox(height: 16),
                      Container(
                          padding: const EdgeInsets.only(left: 12),
                          decoration: BoxDecoration(
                              color: softColor(ctx),
                              borderRadius: BorderRadius.circular(12)
                          ),
                          child: Row(
                              children: [
                                const Icon(Icons.link, color: purple),
                                const SizedBox(width: 8),
                                Expanded(child: SelectableText(link)),
                                IconButton(
                                    tooltip: 'Копировать',
                                    icon: const Icon(Icons.copy),
                                    onPressed: () async {
                                      await Clipboard.setData(ClipboardData(text: link));
                                      if (ctx.mounted) Navigator.pop(ctx);
                                      if (mounted) messenger.showSnackBar(
                                          const SnackBar(content: Text('Ссылка скопирована'))
                                      );
                                    }
                                )
                              ]
                          )
                      )
                    ]
                )
            )
        )
    );
  }
  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    return Scaffold(
        appBar: AppBar(
            title: const Text('Детали товара'),
            actions: [
              IconButton(
                  onPressed: _share,
                  icon: const Icon(Icons.share),
                  tooltip: 'Поделиться'
              )
            ]
        ),
        body: ListView(
            children: [
              SizedBox(
                  height: 340,
                  child: Stack(
                      children: [
                        Positioned.fill(
                            child: ColoredBox(
                                color: Colors.white,
                                child: PageView.builder(
                                    controller: controller,
                                    itemCount: galleryCount,
                                    onPageChanged: (i) => setState(() => page = i),
                                    itemBuilder: (_, i) => Padding(
                                        padding: const EdgeInsets.all(28),
                                        child: i == 0 ? Hero(
                                            tag: 'product_image_${p.id}',
                                            child: CloudImage(url: p.imageUrl)
                                        ) : CloudImage(url: p.imageUrl)
                                    )
                                )
                            )
                        ),
                        Positioned(
                            top: 12,
                            right: 12,
                            child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                                decoration: BoxDecoration(
                                    color: Colors.black54,
                                    borderRadius: BorderRadius.circular(20)
                                ),
                                child: Text(
                                    '${page + 1} / $galleryCount',
                                    style: const TextStyle(color: Colors.white)
                                )
                            )
                        ),
                        Positioned(
                            left: 0,
                            right: 0,
                            bottom: 12,
                            child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: List.generate(
                                    galleryCount,
                                        (i) => AnimatedContainer(
                                        duration: const Duration(milliseconds: 250),
                                        margin: const EdgeInsets.symmetric(horizontal: 4),
                                        width: i == page ? 24 : 8,
                                        height: 8,
                                        decoration: BoxDecoration(
                                            color: i == page ? purple : Colors.black26,
                                            borderRadius: BorderRadius.circular(8)
                                        )
                                    )
                                )
                            )
                        )
                      ]
                  )
              ),
              Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                            p.category.toUpperCase(),
                            style: const TextStyle(
                                color: purple,
                                fontWeight: FontWeight.bold
                            )
                        ),
                        const SizedBox(height: 12),
                        Text(
                            p.title,
                            style: const TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.bold
                            )
                        ),
                        const SizedBox(height: 10),
                        Row(
                            children: [
                              const Icon(Icons.star, color: Colors.amber),
                              Text(
                                  '${p.rating.toStringAsFixed(1)} · ${p.reviewCount}'
                              ),
                              const Spacer(),
                              Text(
                                  usd(p.price),
                                  style: const TextStyle(
                                      color: purple,
                                      fontSize: 26,
                                      fontWeight: FontWeight.bold
                                  )
                              )
                            ]
                        ),
                        heading('Описание'),
                        Text(
                            p.description,
                            style: const TextStyle(fontSize: 15, height: 1.5)
                        )
                      ]
                  )
              ),
            ]
        ),
        bottomNavigationBar: Material(
            elevation: 8,
            color: cardColor(context),
            child: SafeArea(
                child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Consumer<CloudCartProvider>(
                        builder: (_, cart, __) {
                          final inCart = cart.contains(p.id);
                          return SizedBox(
                              width: double.infinity,
                              height: 52,
                              child: FilledButton.icon(
                                  onPressed: () => cart.toggle(p),
                                  style: FilledButton.styleFrom(
                                      backgroundColor: inCart ? Colors.green : purple
                                  ),
                                  icon: Icon(
                                      inCart ? Icons.check : Icons.add_shopping_cart
                                  ),
                                  label: Text(inCart ? 'В корзине' : 'Add to Cart')
                              )
                          );
                        }
                    )
                )
            )
        )
    );
  }
}

abstract class AuthState extends Equatable {
  const AuthState();
  @override
  List<Object?> get props => [];
}
class AuthInitial extends AuthState {
  const AuthInitial();
}
class AuthLoading extends AuthState {
  const AuthLoading();
}
class AuthSuccess extends AuthState {
  final String username,
      email;
  const AuthSuccess(
      {
        required this.username,
        required this.email
      }
      );
  @override
  List<Object?> get props => [username, email];
}
class AuthError extends AuthState {
  final String message;
  const AuthError(this.message);
  @override
  List<Object?> get props => [message];
}
class AuthCubit extends Cubit<AuthState> {
  AuthCubit() : super(const AuthInitial());
  static const _validEmail = 'student@narxoz.kz';
  static const _validPassword = '123456';
  Future<void> login(String email, String password) async {
    if (state is AuthLoading || isClosed) return;
    final mail = email.trim();
    emit(const AuthLoading());
    await Future<void>.delayed(const Duration(seconds: 2));
    if (isClosed) return;
    if (mail.isEmpty || password.isEmpty) {
      emit(
          const AuthError('Email and password must not be empty')
      );
    } else if (
    mail.toLowerCase() == _validEmail && password == _validPassword
    ) {
      final name = mail.split('@').first;
      emit(
          AuthSuccess(
              username: '${name[0].toUpperCase()}${name.substring(1)}',
              email: mail
          )
      );
    } else {
      emit(
          const AuthError('Invalid email or password')
      );
    }
  }
}

abstract class CartEvent extends Equatable {
  const CartEvent();
  @override
  List<Object?> get props => [];
}
class AddProductEvent extends CartEvent {
  final Product product;
  const AddProductEvent(this.product);
  @override
  List<Object?> get props => [product.id];
}
class RemoveProductEvent extends CartEvent {
  final int productId;
  const RemoveProductEvent(this.productId);
  @override
  List<Object?> get props => [productId];
}
class ClearCartEvent extends CartEvent {
  const ClearCartEvent();
}
class CartState extends Equatable {
  final List<Product> items;
  final double totalPrice;
  final int count;
  const CartState._(
      {
        required this.items,
        required this.totalPrice,
        required this.count
      }
      );
  const CartState.empty() : items = const [],
        totalPrice = 0,
        count = 0;
  factory CartState.fromItems(List<Product> items) {
    final safe = List<Product>.unmodifiable(items);
    return CartState._(
        items: safe,
        totalPrice: safe.fold<double>(0, (sum, p) => sum + p.price),
        count: safe.length
    );
  }
  @override
  List<Object?> get props => [items, totalPrice, count];
}
class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc() : super(const CartState.empty()) {
    on<AddProductEvent>(_onAdd);
    on<RemoveProductEvent>(_onRemove);
    on<ClearCartEvent>(_onClear);
  }
  void _onAdd(
      AddProductEvent event,
      Emitter<CartState> emit
      ) {
    emit(
        CartState.fromItems([...state.items, event.product])
    );
  }
  void _onRemove(
      RemoveProductEvent event,
      Emitter<CartState> emit
      ) {
    final updated = [...state.items];
    final index = updated.indexWhere((p) => p.id == event.productId);
    if (index == -1) return;
    updated.removeAt(index);
    emit(CartState.fromItems(updated));
  }
  void _onClear(
      ClearCartEvent event,
      Emitter<CartState> emit
      ) {
    if (state.items.isNotEmpty) emit(const CartState.empty());
  }
}
int lab12Qty(CartState s, int id) => s.items.where((p) => p.id == id).length;

class Lab12LoginScreen extends StatelessWidget {
  const Lab12LoginScreen({
    super.key
  });
  @override
  Widget build(BuildContext context) => BlocProvider(
      create: (_) => AuthCubit(),
      child: const _Lab12LoginView()
  );
}
class _Lab12LoginView extends StatefulWidget {
  const _Lab12LoginView();
  @override
  State<_Lab12LoginView> createState() => _Lab12LoginViewState();
}
class _Lab12LoginViewState extends State<_Lab12LoginView> {
  final _formKey = GlobalKey<FormState>();
  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _hidePass = true;
  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    super.dispose();
  }
  void _submit(BuildContext context) {
    if (context.read<AuthCubit>().state is AuthLoading) return;
    if (_formKey.currentState?.validate() != true) return;
    FocusScope.of(context).unfocus();
    context.read<AuthCubit>().login(_emailCtrl.text, _passCtrl.text);
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
        title: const Text('Lab 12 · BLoC Login')
    ),
    body: BlocConsumer<AuthCubit,
        AuthState>(
      listener: (context, state) {
        if (state is AuthError) {
          ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(
              SnackBar(
                  content: Text(state.message),
                  backgroundColor: Colors.red,
                  behavior: SnackBarBehavior.floating
              )
          );
        } else if (state is AuthSuccess) {
          Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                  builder: (_) => BlocProvider(
                      create: (_) => CartBloc(),
                      child: Lab12CatalogScreen(
                          username: state.username,
                          email: state.email
                      )
                  )
              )
          );
        }
      },
      builder: (context, state) {
        final loading = state is AuthLoading;
        return Center(
            child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Form(
                        key: _formKey,
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Icon(
                                  Icons.lock_outline,
                                  size: 72,
                                  color: purple
                              ),
                              const SizedBox(height: 12),
                              const Text(
                                  'Welcome back',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                      fontSize: 26,
                                      fontWeight: FontWeight.bold
                                  )
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                  'Sign in to open the catalog',
                                  textAlign: TextAlign.center,
                                  style: TextStyle(color: Colors.grey)
                              ),
                              const SizedBox(height: 24),
                              TextFormField(
                                  controller: _emailCtrl,
                                  enabled: !loading,
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                      labelText: 'Email',
                                      prefixIcon: Icon(Icons.email_outlined),
                                      border: OutlineInputBorder()
                                  ),
                                  validator: (v) => v == null || v.trim().isEmpty ? 'Enter your email' : null
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                  controller: _passCtrl,
                                  enabled: !loading,
                                  obscureText: _hidePass,
                                  textInputAction: TextInputAction.done,
                                  onFieldSubmitted: (_) {
                                    if (!loading) _submit(context);
                                  },
                                  decoration: InputDecoration(
                                      labelText: 'Password',
                                      prefixIcon: const Icon(Icons.lock_outline),
                                      border: const OutlineInputBorder(),
                                      suffixIcon: IconButton(
                                          onPressed: loading ? null : () => setState(() => _hidePass = !_hidePass),
                                          icon: Icon(
                                              _hidePass ? Icons.visibility_outlined : Icons.visibility_off_outlined
                                          )
                                      )
                                  ),
                                  validator: (v) => v == null || v.isEmpty ? 'Enter your password' : null
                              ),
                              const SizedBox(height: 22),
                              SizedBox(
                                  height: 50,
                                  child: loading ? const Center(child: CircularProgressIndicator()) : FilledButton(
                                      style: FilledButton.styleFrom(backgroundColor: purple),
                                      onPressed: () => _submit(context),
                                      child: const Text(
                                          'Login',
                                          style: TextStyle(fontSize: 16)
                                      )
                                  )
                              ),
                              const SizedBox(height: 18),
                              Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                      color: softColor(context),
                                      borderRadius: BorderRadius.circular(12)
                                  ),
                                  child: const Text(
                                      'Demo account:\nstudent@narxoz.kz  /  123456',
                                      textAlign: TextAlign.center
                                  )
                              ),
                            ]
                        )
                    )
                )
            )
        );
      },
    ),
  );
}
class Lab12CatalogScreen extends StatelessWidget {
  final String username,
      email;
  const Lab12CatalogScreen(
      {
        super.key,
        required this.username,
        required this.email
      }
      );
  void _openCart(BuildContext context) {
    final bloc = context.read<CartBloc>();
    Navigator.push(
        context,
        MaterialPageRoute(
            builder: (_) => BlocProvider.value(
                value: bloc,
                child: const Lab12CartScreen()
            )
        )
    );
  }
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
        title: const Text('Lab 12 · Catalog'),
        actions: [
          BlocBuilder<CartBloc,
              CartState>(
              builder: (context, state) => Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: IconButton(
                      tooltip: 'Cart',
                      onPressed: () => _openCart(context),
                      icon: Badge(
                          isLabelVisible: state.count > 0,
                          label: Text('${state.count}'),
                          child: const Icon(Icons.shopping_cart_outlined)
                      )
                  )
              )
          )
        ]
    ),
    body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          banner(
              Row(
                  children: [
                    const CircleAvatar(
                        backgroundColor: Colors.white24,
                        child: Icon(Icons.person, color: Colors.white)
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                  'Hello, $username!',
                                  style: const TextStyle(
                                      fontSize: 18,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold
                                  )
                              ),
                              Text(
                                  email,
                                  style: const TextStyle(color: Colors.white70)
                              )
                            ]
                        )
                    )
                  ]
              )
          ),
          const SizedBox(height: 16),
          heading('Products'),
          ...cartProducts.map((p) => _Lab12ProductTile(product: p))
        ]
    ),
  );
}
class _Lab12ProductTile extends StatelessWidget {
  final Product product;
  const _Lab12ProductTile({
    required this.product
  });
  @override
  Widget build(BuildContext context) => Card(
      color: cardColor(context),
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
              children: [
                CircleAvatar(
                    radius: 26,
                    backgroundColor: product.color.withAlpha(38),
                    child: Icon(product.icon, color: product.color)
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              product.name,
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600
                              )
                          ),
                          Text(
                              product.category,
                              style: const TextStyle(color: Colors.grey)
                          ),
                          Text(
                              cash(product.price),
                              style: const TextStyle(
                                  color: purple,
                                  fontWeight: FontWeight.bold
                              )
                          ),
                          BlocBuilder<CartBloc,
                              CartState>(
                              buildWhen: (prev, curr) => lab12Qty(prev, product.id) != lab12Qty(curr, product.id),
                              builder: (context, state) {
                                final qty = lab12Qty(state, product.id);
                                return qty == 0 ? const SizedBox.shrink() : Text(
                                    'In cart: $qty',
                                    style: const TextStyle(fontSize: 12, color: Colors.green)
                                );
                              }
                          )
                        ]
                    )
                ),
                FilledButton.icon(
                    style: FilledButton.styleFrom(backgroundColor: purple),
                    onPressed: () => context.read<CartBloc>().add(AddProductEvent(product)),
                    icon: const Icon(Icons.add_shopping_cart, size: 18),
                    label: const Text('Add')
                ),
              ]
          )
      )
  );
}
class Lab12CartScreen extends StatelessWidget {
  const Lab12CartScreen({
    super.key
  });
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Lab 12 · Cart')),
    body: BlocListener<CartBloc,
        CartState>(
      listenWhen: (prev, curr) => prev.count > 0 && curr.count == 0,
      listener: (context, state) => ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Cart is empty'),
              behavior: SnackBarBehavior.floating
          )
      ),
      child: BlocBuilder<CartBloc,
          CartState>(
          builder: (context, state) {
            if (state.items.isEmpty) return const Center(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                          Icons.remove_shopping_cart_outlined,
                          size: 72,
                          color: Colors.grey
                      ),
                      SizedBox(height: 12),
                      Text(
                          'Your cart is empty',
                          style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w600
                          )
                      )
                    ]
                )
            );
            return Column(
                children: [
                  Expanded(
                      child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: state.items.length,
                          itemBuilder: (context, i) {
                            final p = state.items[i];
                            return Card(
                                color: cardColor(context),
                                margin: const EdgeInsets.only(bottom: 10),
                                child: ListTile(
                                    leading: CircleAvatar(
                                        backgroundColor: p.color.withAlpha(38),
                                        child: Icon(p.icon, color: p.color)
                                    ),
                                    title: Text(p.name),
                                    subtitle: Text(cash(p.price)),
                                    trailing: IconButton(
                                        tooltip: 'Remove',
                                        icon: const Icon(
                                            Icons.delete_outline,
                                            color: Colors.red
                                        ),
                                        onPressed: () => context.read<CartBloc>().add(RemoveProductEvent(p.id))
                                    )
                                )
                            );
                          }
                      )
                  ),
                  SafeArea(
                      top: false,
                      child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                              color: cardColor(context),
                              boxShadow: const [
                                BoxShadow(blurRadius: 8, color: Colors.black12)
                              ]
                          ),
                          child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text('Items: ${state.count}'),
                                      Flexible(
                                          child: Text(
                                              'Total: ${cash(state.totalPrice)}',
                                              textAlign: TextAlign.end,
                                              style: const TextStyle(
                                                  fontSize: 20,
                                                  fontWeight: FontWeight.bold,
                                                  color: purple
                                              )
                                          )
                                      )
                                    ]
                                ),
                                const SizedBox(height: 12),
                                SizedBox(
                                    width: double.infinity,
                                    child: OutlinedButton.icon(
                                        style: OutlinedButton.styleFrom(foregroundColor: Colors.red),
                                        onPressed: () => context.read<CartBloc>().add(const ClearCartEvent()),
                                        icon: const Icon(Icons.delete_sweep_outlined),
                                        label: const Text('Clear All')
                                    )
                                )
                              ]
                          )
                      )
                  ),
                ]
            );
          }
      ),
    ),
  );
}

const kPhotoDiaryKey = 'lab13_photo_diary_v1';

class PhotoDiaryEntry {
  final String fileName,
      caption;
  final DateTime timestamp,
      gpsTimestamp;
  final double latitude,
      longitude,
      altitude,
      accuracy;

  const PhotoDiaryEntry(
      {
        required this.fileName,
        required this.caption,
        required this.timestamp,
        required this.gpsTimestamp,
        required this.latitude,
        required this.longitude,
        required this.altitude,
        required this.accuracy,
      }
      );

  Map<String,
      dynamic> toJson() => {
    'fileName': fileName,
    'caption': caption,
    'timestamp': timestamp.toIso8601String(),
    'gpsTimestamp': gpsTimestamp.toIso8601String(),
    'latitude': latitude,
    'longitude': longitude,
    'altitude': altitude,
    'accuracy': accuracy,
  };

  factory PhotoDiaryEntry.fromJson(Map<String, dynamic> json) => PhotoDiaryEntry(
    fileName: json['fileName'] as String,
    caption: json['caption'] as String,
    timestamp: DateTime.parse(json['timestamp'] as String),
    gpsTimestamp: DateTime.parse(json['gpsTimestamp'] as String),
    latitude: (json['latitude'] as num).toDouble(),
    longitude: (json['longitude'] as num).toDouble(),
    altitude: (json['altitude'] as num).toDouble(),
    accuracy: (json['accuracy'] as num).toDouble(),
  );
}

String photoDiaryTime(DateTime time) {
  final d = time.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${d.year}-${two(d.month)}-${two(d.day)} '
      '${two(d.hour)}:${two(d.minute)}:${two(d.second)}';
}

class Lab13PhotoDiaryPage extends StatefulWidget {
  const Lab13PhotoDiaryPage({
    super.key
  });

  @override
  State<Lab13PhotoDiaryPage> createState() => _Lab13PhotoDiaryPageState();
}

class _Lab13PhotoDiaryPageState extends State<Lab13PhotoDiaryPage> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _caption = TextEditingController();
  final List<PhotoDiaryEntry> _entries = [];
  Directory? _directory;
  XFile? _photo;
  DateTime? _photoTime;
  Position? _position;
  bool _loading = true,
      _picking = false,
      _locating = false,
      _saving = false;
  String? _loadError;

  bool get _busy => _loading || _picking || _locating || _saving;
  bool get _mobile => Platform.isAndroid || Platform.isIOS;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _caption.dispose();
    super.dispose();
  }

  void _notify(String text) {
    if (mounted) message(context, text);
  }

  Future<void> _load() async {
    setState(
            () {
          _loading = true;
          _loadError = null;
        }
    );
    try {
      final root = await getApplicationDocumentsDirectory();
      final directory = await Directory(
          '${root.path}${Platform.pathSeparator}lab13_photos'
      ).create(recursive: true);
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(kPhotoDiaryKey);
      final entries = raw == null ? <PhotoDiaryEntry>[] : (jsonDecode(raw) as List)
          .map(
              (e) => PhotoDiaryEntry.fromJson(Map<String, dynamic>.from(e as Map))
      ).toList();
      if (!mounted) return;
      setState(
              () {
            _directory = directory;
            _entries..clear()..addAll(entries);
          }
      );
      if (Platform.isAndroid) {
        try {
          final lost = await _picker.retrieveLostData();
          if (!mounted) return;
          final files = lost.files;
          if (files != null && files.isNotEmpty) {
            setState(
                    () {
                  _photo = files.first;
                  _photoTime = DateTime.now();
                  _position = null;
                }
            );
          } else if (lost.exception != null) {
            _notify(
                'Не удалось восстановить выбранное фото'
            );
          }
        } catch (e) {
          debugPrint('Photo recovery: $e');
        }
      }
    } catch (e) {
      debugPrint('Photo diary load: $e');
      if (mounted) setState(
              () => _loadError = 'Не удалось загрузить дневник'
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _settingsDialog(
      String title,
      String text,
      Future<bool> Function() open
      ) async {
    if (!mounted) return;
    final accepted = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(title),
          content: Text(text),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Отмена')
            ),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Настройки')
            ),
          ],
        )
    );
    if (accepted != true || !mounted) return;
    try {
      if (!await open()) _notify(
          'Откройте настройки устройства вручную'
      );
    } catch (e) {
      _notify('Не удалось открыть настройки');
    }
  }

  Future<bool> _cameraAllowed() async {
    final status = await ph.Permission.camera.request();
    if (status == ph.PermissionStatus.granted) return true;
    if (!mounted) return false;
    if (
    status == ph.PermissionStatus.permanentlyDenied || status == ph.PermissionStatus.restricted
    ) {
      await _settingsDialog(
          'Доступ к камере',
          'Разрешите доступ к камере в настройках приложения.',
          ph.openAppSettings
      );
    } else {
      _notify('Доступ к камере отклонён');
    }
    return false;
  }

  Future<void> _pick(ImageSource source) async {
    if (_busy) return;
    if (!_mobile) {
      _notify(
          'Камера и галерея доступны в мобильной версии Android/iOS'
      );
      return;
    }
    setState(() => _picking = true);
    try {
      if (
      source == ImageSource.camera && !await _cameraAllowed()
      ) return;
      if (!mounted) return;
      final result = await _picker.pickImage(
        source: source,
        imageQuality: 80,
        maxWidth: 1080,
        requestFullMetadata: false,
      );
      if (!mounted || result == null) return;
      setState(
              () {
            _photo = result;
            _photoTime = DateTime.now();
            _position = null;
          }
      );
    }
    on PlatformException catch (e) {
      if (
      e.code.contains('access_denied') || e.code.contains('access_restricted')
      ) {
        await _settingsDialog(
            'Доступ к фотографиям',
            'Проверьте разрешения приложения в настройках.',
            ph.openAppSettings
        );
      } else {
        _notify(
            'Не удалось открыть камеру или галерею'
        );
      }
    } catch (e) {
      debugPrint('Image picker: $e');
      _notify('Не удалось получить фотографию');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _fetchGps() async {
    if (_busy) return;
    if (!_mobile) {
      _notify(
          'GPS доступен в мобильной версии Android/iOS'
      );
      return;
    }
    setState(
            () {
          _locating = true;
          _position = null;
        }
    );
    try {
      if (
      !await Geolocator.isLocationServiceEnabled()
      ) {
        await _settingsDialog(
            'GPS выключен',
            'Включите геолокацию и повторите запрос.',
            Geolocator.openLocationSettings
        );
        return;
      }
      if (!mounted) return;
      var permission = await Geolocator.checkPermission();
      if (
      permission == LocationPermission.denied
      ) {
        permission = await Geolocator.requestPermission();
      }
      if (!mounted) return;
      if (
      permission == LocationPermission.deniedForever
      ) {
        await _settingsDialog(
            'Доступ к GPS запрещён',
            'Разрешите геолокацию в настройках приложения.',
            Geolocator.openAppSettings
        );
        return;
      }
      if (
      permission != LocationPermission.whileInUse && permission != LocationPermission.always
      ) {
        _notify(
            'Разрешение на геолокацию не предоставлено'
        );
        return;
      }
      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
            timeLimit: Duration(seconds: 30)
        ),
      );
      if (mounted) setState(() => _position = position);
    }
    on TimeoutException {
      _notify(
          'GPS не ответил за 30 секунд. Повторите запрос на открытом месте.'
      );
    }
    on LocationServiceDisabledException {
      await _settingsDialog(
          'GPS выключен',
          'Включите геолокацию и повторите запрос.',
          Geolocator.openLocationSettings
      );
    } catch (e) {
      debugPrint('GPS: $e');
      _notify(
          'Не удалось получить координаты. Проверьте разрешения и GPS.'
      );
    } finally {
      if (mounted) setState(() => _locating = false);
    }
  }

  Future<void> _saveEntry() async {
    if (_busy || _loadError != null) return;
    final photo = _photo;
    final position = _position;
    final directory = _directory;
    final caption = _caption.text.trim();
    if (photo == null) {
      _notify('Сначала выберите фото');
      return;
    }
    if (position == null) {
      _notify('Сначала получите координаты GPS');
      return;
    }
    if (caption.isEmpty) {
      _notify('Введите подпись');
      return;
    }
    if (directory == null) {
      _notify('Хранилище недоступно');
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    File? copied;
    bool committed = false;
    try {
      final extensionMatch = RegExp(r'\.[a-zA-Z0-9]{1,8}$').firstMatch(photo.name);
      final fileExtension = extensionMatch?.group(0) ?? '.jpg';
      final fileName = '${DateTime.now().microsecondsSinceEpoch}$fileExtension';
      final destination = File(
          '${directory.path}${Platform.pathSeparator}$fileName'
      );
      copied = destination;
      await File(photo.path).copy(destination.path);
      final entry = PhotoDiaryEntry(
        fileName: fileName,
        caption: caption,
        timestamp: _photoTime ?? DateTime.now(),
        gpsTimestamp: position.timestamp,
        latitude: position.latitude,
        longitude: position.longitude,
        altitude: position.altitude,
        accuracy: position.accuracy,
      );
      final prefs = await SharedPreferences.getInstance();
      final updated = [entry, ..._entries];
      final ok = await prefs.setString(
          kPhotoDiaryKey,
          jsonEncode(
              updated.map((e) => e.toJson()).toList()
          )
      );
      if (!ok) throw StateError('Diary metadata not saved');
      committed = true;
      if (!mounted) return;
      setState(
              () {
            _entries.insert(0, entry);
            _photo = null;
            _photoTime = null;
            _position = null;
          }
      );
      _caption.clear();
      _notify('Запись сохранена в дневник');
    } catch (e) {
      if (!committed && copied != null) {
        try {
          if (await copied.exists()) await copied.delete();
        } catch (_) {}
      }
      debugPrint('Diary save: $e');
      _notify('Не удалось сохранить запись');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Widget _image(
      String path,
      {
        BoxFit fit = BoxFit.cover
      }
      ) => Image.file(
    File(path),
    fit: fit,
    width: double.infinity,
    height: double.infinity,
    errorBuilder: (_, __, ___) => const Center(
        child: Icon(
            Icons.broken_image_outlined,
            size: 32,
            color: Colors.grey
        )
    ),
  );

  Widget _metric(
      IconData icon,
      String label,
      String value
      ) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
        children: [
          Icon(icon, color: purple, size: 19),
          const SizedBox(width: 9),
          Expanded(child: Text(label)),
          Flexible(
              child: Text(
                  value,
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontWeight: FontWeight.w600)
              )
          ),
        ]
    ),
  );

  Widget _entryTile(PhotoDiaryEntry entry) => Card(
    color: cardColor(context),
    margin: const EdgeInsets.only(bottom: 10),
    child: InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Text(entry.caption),
            content: SingleChildScrollView(
                child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(
                          height: 220,
                          width: 300,
                          child: _image(
                              '${_directory!.path}${Platform.pathSeparator}${entry.fileName}',
                              fit: BoxFit.contain
                          )
                      ),
                      const SizedBox(height: 12),
                      Text(
                          'Latitude: ${entry.latitude.toStringAsFixed(6)}'
                      ),
                      Text(
                          'Longitude: ${entry.longitude.toStringAsFixed(6)}'
                      ),
                      Text(
                          'Altitude: ${entry.altitude.toStringAsFixed(1)} m'
                      ),
                      Text(
                          'Accuracy: ± ${entry.accuracy.toStringAsFixed(1)} m'
                      ),
                      Text(
                          'Photo: ${photoDiaryTime(entry.timestamp)}'
                      ),
                      Text(
                          'GPS: ${photoDiaryTime(entry.gpsTimestamp)}'
                      ),
                    ]
                )
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Закрыть')
              )
            ],
          )
      ),
      child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
              children: [
                SizedBox(
                    width: 82,
                    height: 82,
                    child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: _image(
                            '${_directory!.path}${Platform.pathSeparator}${entry.fileName}'
                        )
                    )
                ),
                const SizedBox(width: 12),
                Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              entry.caption,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold
                              )
                          ),
                          const SizedBox(height: 4),
                          Text(
                              '${entry.latitude.toStringAsFixed(4)}°, ${entry.longitude.toStringAsFixed(4)}°'
                          ),
                          Text(
                              photoDiaryTime(entry.timestamp),
                              style: const TextStyle(fontSize: 12, color: Colors.grey)
                          ),
                        ]
                    )
                ),
                const Icon(
                    Icons.chevron_right,
                    color: Colors.grey
                ),
              ]
          )
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final p = _position;
    final photo = _photo;
    return Scaffold(
      appBar: AppBar(
          title: const Text('Lab 13 · Narxoz Photo Journal')
      ),
      body: _loading ? const Center(child: CircularProgressIndicator()) : _loadError != null
          ? Center(
          child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(_loadError!),
                const SizedBox(height: 12),
                FilledButton(
                    onPressed: _load,
                    child: const Text('Retry')
                )
              ]
          )
      )
          : SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            children: [
              banner(
                  Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                            'Photo Diary',
                            style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.bold,
                                color: Colors.white
                            )
                        ),
                        const SizedBox(height: 5),
                        Text(
                            '${_entries.length} записей · Offline storage'
                        ),
                      ]
                  )
              ),
              const SizedBox(height: 16),
              ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    height: 260,
                    width: double.infinity,
                    color: softColor(context),
                    child: photo == null ? const Center(
                        child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                  Icons.add_a_photo_outlined,
                                  color: purple,
                                  size: 58
                              ),
                              SizedBox(height: 10),
                              Text('Выберите фотографию')
                            ]
                        )
                    ) : _image(photo.path, fit: BoxFit.contain),
                  )
              ),
              const SizedBox(height: 12),
              Row(
                  children: [
                    Expanded(
                        child: FilledButton.icon(
                            onPressed: _busy ? null : () => _pick(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined),
                            label: const Text('Take Photo')
                        )
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                        child: OutlinedButton.icon(
                            onPressed: _busy ? null : () => _pick(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined),
                            label: const Text('Gallery')
                        )
                    ),
                  ]
              ),
              if (_picking) const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: LinearProgressIndicator()
              ),
              const SizedBox(height: 12),
              Card(
                  color: cardColor(context),
                  child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                          children: [
                            _metric(
                                Icons.location_on_outlined,
                                'Latitude',
                                p == null ? '—' : p.latitude.toStringAsFixed(6)
                            ),
                            _metric(
                                Icons.location_on_outlined,
                                'Longitude',
                                p == null ? '—' : p.longitude.toStringAsFixed(6)
                            ),
                            _metric(
                                Icons.terrain,
                                'Altitude',
                                p == null ? '—' : '${p.altitude.toStringAsFixed(1)} m'
                            ),
                            _metric(
                                Icons.gps_fixed,
                                'Accuracy',
                                p == null ? '—' : '± ${p.accuracy.toStringAsFixed(1)} m'
                            ),
                            _metric(
                                Icons.schedule,
                                'Photo time',
                                _photoTime == null ? '—' : photoDiaryTime(_photoTime!)
                            ),
                            _metric(
                                Icons.access_time,
                                'GPS time',
                                p == null ? '—' : photoDiaryTime(p.timestamp)
                            ),
                            const SizedBox(height: 10),
                            SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  onPressed: _busy ? null : _fetchGps,
                                  icon: _locating ? const SizedBox(
                                      width: 19,
                                      height: 19,
                                      child: CircularProgressIndicator(strokeWidth: 2)
                                  ) : const Icon(Icons.my_location),
                                  label: Text(
                                      _locating ? 'Locating...' : 'Fetch Current GPS Location'
                                  ),
                                )
                            ),
                            const Text(
                                'GPS показывает текущее место, а не место съёмки фото из галереи.',
                                style: TextStyle(fontSize: 11, color: Colors.grey),
                                textAlign: TextAlign.center
                            ),
                          ]
                      )
                  )
              ),
              const SizedBox(height: 12),
              TextField(
                  controller: _caption,
                  enabled: !_saving,
                  maxLength: 200,
                  maxLines: 2,
                  decoration: const InputDecoration(
                      labelText: 'Caption',
                      hintText: 'Campus Quad at Narxoz',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.edit_outlined)
                  )
              ),
              SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: FilledButton.icon(
                    onPressed: _busy ? null : _saveEntry,
                    icon: _saving ? const SizedBox(
                        width: 19,
                        height: 19,
                        child: CircularProgressIndicator(strokeWidth: 2)
                    ) : const Icon(Icons.save_outlined),
                    label: Text(
                        _saving ? 'Saving...' : 'SAVE ENTRY TO DIARY'
                    ),
                  )
              ),
              const SizedBox(height: 16),
              heading('Diary Entries (${_entries.length})'),
              if (_entries.isEmpty) const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: Text('Записей пока нет'))
              ),
              ..._entries.map(_entryTile),
            ],
          )
      ),
    );
  }
}
