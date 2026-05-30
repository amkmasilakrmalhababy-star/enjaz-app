import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'models/task.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Hive.initFlutter();
  Hive.registerAdapter(TaskAdapter());
  await Hive.openBox<Task>('tasks');
  await Hive.openBox('settings');
  runApp(const ProviderScope(child: EnjazApp()));
}

class EnjazApp extends ConsumerWidget {
  const EnjazApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsBox = Hive.box('settings');
    final isDark = settingsBox.get('darkMode', defaultValue: false);

    return MaterialApp(
      title: 'إنجاز',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Cairo',
        colorSchemeSeed: const Color(0xFF4F6EF7),
        brightness: Brightness.light,
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        fontFamily: 'Cairo',
        colorSchemeSeed: const Color(0xFF6B8AFF),
        brightness: Brightness.dark,
      ),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
      home: const HomePage(),
    );
  }
}

final tasksProvider = StateNotifierProvider<TaskNotifier, List<Task>>((ref) {
  return TaskNotifier();
});

class TaskNotifier extends StateNotifier<List<Task>> {
  TaskNotifier() : super([]) {
    load();
  }
  final box = Hive.box<Task>('tasks');

  void load() {
    state = box.values.toList()..sort((a,b)=> b.createdAt.compareTo(a.createdAt));
  }

  void add(Task task) {
    box.put(task.id, task);
    load();
  }

  void toggle(String id) {
    final t = box.get(id);
    if (t != null) {
      t.completed = !t.completed;
      t.completedAt = t.completed ? DateTime.now() : null;
      t.save();
      load();
    }
  }

  void remove(String id) {
    box.delete(id);
    load();
  }
}

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});
  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  String filter = 'all';
  final searchCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final tasks = ref.watch(tasksProvider);
    final filtered = tasks.where((t) {
      final matchFilter = filter == 'all' || (filter == 'completed' ? t.completed : !t.completed);
      final matchSearch = searchCtrl.text.isEmpty || t.title.contains(searchCtrl.text);
      return matchFilter && matchSearch;
    }).toList();

    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          title: const Row(
            children: [
              Icon(Icons.check_circle_rounded),
              SizedBox(width: 8),
              Text('إنجاز', style: TextStyle(fontWeight: FontWeight.w800)),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.dark_mode),
              onPressed: () {
                final box = Hive.box('settings');
                final current = box.get('darkMode', defaultValue: false);
                box.put('darkMode', !current);
                setState(() {});
              },
            ),
          ],
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(12),
              child: TextField(
                controller: searchCtrl,
                decoration: InputDecoration(
                  hintText: 'ابحث عن مهمة...',
                  prefixIcon: const Icon(Icons.search),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'all', label: Text('الكل'), icon: Icon(Icons.list)),
                  ButtonSegment(value: 'pending', label: Text('معلقة'), icon: Icon(Icons.pending)),
                  ButtonSegment(value: 'completed', label: Text('مكتملة'), icon: Icon(Icons.done_all)),
                ],
                selected: {filter},
                onSelectionChanged: (s) => setState(() => filter = s.first),
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(child: Text('لا توجد مهام بعد'))
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, i) {
                        final t = filtered[i];
                        return Dismissible(
                          key: ValueKey(t.id),
                          background: Container(color: Colors.red),
                          onDismissed: (_) => ref.read(tasksProvider.notifier).remove(t.id),
                          child: CheckboxListTile(
                            value: t.completed,
                            title: Text(t.title, style: TextStyle(
                              decoration: t.completed ? TextDecoration.lineThrough : null,
                            )),
                            subtitle: t.dueDate != null ? Text(DateFormat('yyyy/MM/dd').format(t.dueDate!)) : null,
                            onChanged: (_) => ref.read(tasksProvider.notifier).toggle(t.id),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () => _showAddDialog(context),
          icon: const Icon(Icons.add),
          label: const Text('مهمة جديدة'),
        ),
      ),
    );
  }

  void _showAddDialog(BuildContext context) {
    final titleCtrl = TextEditingController();
    DateTime? due;
    showDialog(context: context, builder: (_) => AlertDialog(
      title: const Text('إضافة مهمة'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'العنوان')),
          const SizedBox(height: 12),
          FilledButton.tonal(
            onPressed: () async {
              due = await showDatePicker(context: context, firstDate: DateTime.now(), lastDate: DateTime(2100));
            },
            child: const Text('اختر تاريخ الاستحقاق'),
          )
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
        FilledButton(
          onPressed: () {
            if (titleCtrl.text.trim().isEmpty) return;
            final task = Task(
              id: const Uuid().v4(),
              title: titleCtrl.text.trim(),
              createdAt: DateTime.now(),
              dueDate: due,
            );
            ref.read(tasksProvider.notifier).add(task);
            Navigator.pop(context);
          },
          child: const Text('حفظ'),
        ),
      ],
    ));
  }
}
