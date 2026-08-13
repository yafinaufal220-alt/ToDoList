import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

// ── Entry Point ───────────────────────────────────────────────────────────────
void main() {
  runApp(const TodoApp());
}

// ── Constants ─────────────────────────────────────────────────────────────────
const String _baseUrl = 'http://10.0.2.2:8000';

// ── Color Palette ─────────────────────────────────────────────────────────────
const Color _bgColor      = Color(0xFFF5F3EF);
const Color _primaryColor = Color(0xFF2D4A3E);
const Color _accentColor  = Color(0xFF7CB69B);
const Color _doneColor    = Color(0xFFB5C9BF);
const Color _cardColor    = Color(0xFFFFFFFF);
const Color _textDark     = Color(0xFF1A2E26);
const Color _textMuted    = Color(0xFF8A9E96);
const Color _deleteColor  = Color(0xFFD4645A);

// ── Model ─────────────────────────────────────────────────────────────────────
class Todo {
  final int id;
  String title;
  String? description;
  bool completed;
  final String createdAt;

  Todo({
    required this.id,
    required this.title,
    this.description,
    required this.completed,
    required this.createdAt,
  });

  factory Todo.fromJson(Map<String, dynamic> json) => Todo(
    id: json['id'],
    title: json['title'],
    description: json['description'],
    completed: json['completed'],
    createdAt: json['created_at'],
  );
}

// ── Date Helpers ──────────────────────────────────────────────────────────────

/// Label header grup: "Hari ini", "Kemarin", "28 Mei 2025"
String labelGrup(DateTime dt) {
  final now = DateTime.now();
  final today     = DateTime(now.year, now.month, now.day);
  final yesterday = today.subtract(const Duration(days: 1));
  final date      = DateTime(dt.year, dt.month, dt.day);
  if (date == today)     return 'Hari ini';
  if (date == yesterday) return 'Kemarin';
  const bln = ['','Jan','Feb','Mar','Apr','Mei','Jun','Jul','Ags','Sep','Okt','Nov','Des'];
  return '${dt.day} ${bln[dt.month]} ${dt.year}';
}

/// Hanya jam: "09:04"
String formatJam(String isoString) {
  try {
    final dt = DateTime.parse(isoString);
    return '${dt.hour.toString().padLeft(2,'0')}:${dt.minute.toString().padLeft(2,'0')}';
  } catch (_) { return ''; }
}

/// Key grup (yyyy-MM-dd) dari ISO string
String grupKey(String isoString) {
  try {
    final dt = DateTime.parse(isoString);
    return '${dt.year}-${dt.month.toString().padLeft(2,'0')}-${dt.day.toString().padLeft(2,'0')}';
  } catch (_) { return isoString.substring(0, 10); }
}

// ── Root App ──────────────────────────────────────────────────────────────────
class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Todo List',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        scaffoldBackgroundColor: _bgColor,
        colorScheme: ColorScheme.light(
          primary: _primaryColor,
          secondary: _accentColor,
          surface: _cardColor,
        ),
        fontFamily: 'Georgia',
        appBarTheme: const AppBarTheme(
          backgroundColor: _bgColor,
          elevation: 0,
          titleTextStyle: TextStyle(
            color: _textDark,
            fontSize: 22,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.5,
            fontFamily: 'Georgia',
          ),
          iconTheme: IconThemeData(color: _primaryColor),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: _cardColor,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: _primaryColor, width: 1.5),
          ),
          labelStyle: const TextStyle(color: _textMuted, fontSize: 14),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: _primaryColor,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            padding: const EdgeInsets.symmetric(vertical: 14),
            textStyle: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
          ),
        ),
      ),
      home: const TodoListPage(),
    );
  }
}

// ── API Service ───────────────────────────────────────────────────────────────
class ApiService {
  static Future<List<Todo>> fetchTodos() async {
    final res = await http.get(Uri.parse('$_baseUrl/todos'));
    if (res.statusCode == 200) {
      final List data = jsonDecode(res.body);
      return data.map((e) => Todo.fromJson(e)).toList();
    }
    throw Exception('Gagal memuat data todo');
  }

  static Future<Todo> createTodo(String title, String? description) async {
    final res = await http.post(
      Uri.parse('$_baseUrl/todos'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({'title': title, 'description': description}),
    );
    if (res.statusCode == 201) return Todo.fromJson(jsonDecode(res.body));
    throw Exception('Gagal membuat todo');
  }

  static Future<Todo> updateTodo(
      int id, String? title, String? description, bool? completed) async {
    final body = <String, dynamic>{};
    if (title != null) body['title'] = title;
    if (description != null) body['description'] = description;
    if (completed != null) body['completed'] = completed;

    final res = await http.put(
      Uri.parse('$_baseUrl/todos/$id'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode(body),
    );
    if (res.statusCode == 200) return Todo.fromJson(jsonDecode(res.body));
    throw Exception('Gagal mengupdate todo');
  }

  static Future<void> deleteTodo(int id) async {
    final res = await http.delete(Uri.parse('$_baseUrl/todos/$id'));
    if (res.statusCode != 200) throw Exception('Gagal menghapus todo');
  }
}

// ── Main Page ─────────────────────────────────────────────────────────────────
class TodoListPage extends StatefulWidget {
  const TodoListPage({super.key});

  @override
  State<TodoListPage> createState() => _TodoListPageState();
}

class _TodoListPageState extends State<TodoListPage> {
  List<Todo> _todos = [];
  bool _loading = true;
  String? _error;

  // Filter: 'all' | 'active' | 'done'
  String _filter = 'all';

  @override
  void initState() {
    super.initState();
    _loadTodos();
  }

  // ── Data ────────────────────────────────────────────────────────────────────
  Future<void> _loadTodos() async {
    setState(() { _loading = true; _error = null; });
    try {
      final todos = await ApiService.fetchTodos();
      setState(() { _todos = todos; _loading = false; });
    } catch (e) {
      setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _toggleComplete(Todo todo) async {
    try {
      final updated = await ApiService.updateTodo(
          todo.id, null, null, !todo.completed);
      setState(() {
        final idx = _todos.indexWhere((t) => t.id == todo.id);
        if (idx != -1) _todos[idx].completed = updated.completed;
      });
    } catch (_) {
      _showSnack('Gagal mengubah status todo', isError: true);
    }
  }

  Future<void> _deleteTodo(Todo todo) async {
    // Hapus dari list SEGERA (optimistic) agar Dismissible tidak error
    final idx = _todos.indexWhere((t) => t.id == todo.id);
    setState(() => _todos.removeWhere((t) => t.id == todo.id));
    try {
      await ApiService.deleteTodo(todo.id);
      _showSnack('Todo dihapus');
    } catch (_) {
      // Gagal → kembalikan item ke posisi semula
      setState(() => _todos.insert(idx < 0 ? 0 : idx, todo));
      _showSnack('Gagal menghapus todo', isError: true);
    }
  }

  // ── Helpers ─────────────────────────────────────────────────────────────────
  void _showSnack(String msg, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg, style: const TextStyle(fontFamily: 'Georgia')),
      backgroundColor: isError ? _deleteColor : _primaryColor,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      margin: const EdgeInsets.all(16),
    ));
  }

  List<Todo> get _filteredTodos {
    if (_filter == 'active') return _todos.where((t) => !t.completed).toList();
    if (_filter == 'done') return _todos.where((t) => t.completed).toList();
    return _todos;
  }

  int get _doneCount => _todos.where((t) => t.completed).length;

  // ── Add / Edit Dialog ────────────────────────────────────────────────────────
  void _openFormDialog({Todo? todo}) {
    final titleCtrl = TextEditingController(text: todo?.title ?? '');
    final descCtrl  = TextEditingController(text: todo?.description ?? '');
    final isEdit    = todo != null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Padding(
        padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom),
        child: Container(
          decoration: const BoxDecoration(
            color: _bgColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Handle bar
              Center(
                child: Container(
                  width: 40, height: 4,
                  decoration: BoxDecoration(
                    color: _doneColor,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              Text(
                isEdit ? 'Edit Todo' : 'Tambah Todo Baru',
                style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w700,
                  color: _textDark,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: titleCtrl,
                autofocus: true,
                style: const TextStyle(color: _textDark, fontSize: 15),
                decoration: const InputDecoration(labelText: 'Judul *'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descCtrl,
                maxLines: 3,
                style: const TextStyle(color: _textDark, fontSize: 15),
                decoration: const InputDecoration(
                    labelText: 'Deskripsi (opsional)'),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final title = titleCtrl.text.trim();
                    if (title.isEmpty) {
                      _showSnack('Judul tidak boleh kosong', isError: true);
                      return;
                    }
                    final desc = descCtrl.text.trim().isEmpty
                        ? null
                        : descCtrl.text.trim();
                    Navigator.pop(context);
                    try {
                      if (isEdit) {
                        final updated = await ApiService.updateTodo(
                            todo!.id, title, desc, null);
                        setState(() {
                          final idx = _todos.indexWhere((t) => t.id == todo.id);
                          if (idx != -1) {
                            _todos[idx].title = updated.title;
                            _todos[idx].description = updated.description;
                          }
                        });
                        _showSnack('Todo berhasil diperbarui');
                      } else {
                        final newTodo = await ApiService.createTodo(title, desc);
                        setState(() => _todos.insert(0, newTodo));
                        _showSnack('Todo berhasil ditambahkan');
                      }
                    } catch (_) {
                      _showSnack('Terjadi kesalahan', isError: true);
                    }
                  },
                  child: Text(isEdit ? 'Simpan Perubahan' : 'Tambahkan'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Build ────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(),
            _buildFilterChips(),
            const SizedBox(height: 8),
            Expanded(child: _buildBody()),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openFormDialog(),
        backgroundColor: _primaryColor,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text('Tambah', style: TextStyle(fontFamily: 'Georgia', fontWeight: FontWeight.w600)),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
    );
  }

  // ── Header ───────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My Tasks',
                  style: TextStyle(
                    fontSize: 28, fontWeight: FontWeight.w800,
                    color: _textDark, letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _todos.isEmpty
                      ? 'Belum ada tugas'
                      : '$_doneCount dari ${_todos.length} selesai',
                  style: const TextStyle(fontSize: 13, color: _textMuted),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _loadTodos,
            icon: const Icon(Icons.refresh_rounded),
            color: _primaryColor,
            tooltip: 'Refresh',
          ),
        ],
      ),
    );
  }

  // ── Filter Chips ──────────────────────────────────────────────────────────────
  Widget _buildFilterChips() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          _chip('Semua', 'all'),
          const SizedBox(width: 8),
          _chip('Aktif', 'active'),
          const SizedBox(width: 8),
          _chip('Selesai', 'done'),
        ],
      ),
    );
  }

  Widget _chip(String label, String value) {
    final active = _filter == value;
    return GestureDetector(
      onTap: () => setState(() => _filter = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: active ? _primaryColor : _cardColor,
          borderRadius: BorderRadius.circular(20),
          boxShadow: active
              ? [BoxShadow(color: _primaryColor.withOpacity(0.25), blurRadius: 8, offset: const Offset(0, 3))]
              : [],
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active ? Colors.white : _textMuted,
            fontFamily: 'Georgia',
          ),
        ),
      ),
    );
  }

  // ── Body ──────────────────────────────────────────────────────────────────────
  Widget _buildBody() {
    if (_loading) {
      return const Center(
        child: CircularProgressIndicator(color: _primaryColor, strokeWidth: 2.5),
      );
    }
    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.wifi_off_rounded, size: 56, color: _textMuted),
              const SizedBox(height: 16),
              const Text('Tidak dapat terhubung ke server',
                  style: TextStyle(fontSize: 16, color: _textDark, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              const Text('Pastikan backend Python sudah berjalan.',
                  style: TextStyle(fontSize: 13, color: _textMuted), textAlign: TextAlign.center),
              const SizedBox(height: 20),
              ElevatedButton.icon(
                onPressed: _loadTodos,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }
    if (_filteredTodos.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _filter == 'done'
                  ? Icons.check_circle_outline_rounded
                  : Icons.inbox_outlined,
              size: 56, color: _doneColor,
            ),
            const SizedBox(height: 12),
            Text(
              _filter == 'done' ? 'Belum ada yang selesai' : 'Tidak ada tugas',
              style: const TextStyle(fontSize: 16, color: _textMuted),
            ),
          ],
        ),
      );
    }
    return RefreshIndicator(
      color: _primaryColor,
      onRefresh: _loadTodos,
      child: _buildGroupedList(),
    );
  }

  // ── Grouped List (gaya WhatsApp) ──────────────────────────────────────────────
  Widget _buildGroupedList() {
    // Kelompokkan todos berdasarkan tanggal (key: "yyyy-MM-dd")
    final Map<String, List<Todo>> grouped = {};
    for (final t in _filteredTodos) {
      final key = grupKey(t.createdAt);
      grouped.putIfAbsent(key, () => []).add(t);
    }

    // Urutkan grup: terbaru di atas
    final keys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

    // Bangun flat list: [header, card, card, ..., header, card, ...]
    final List<Widget> items = [];
    for (final key in keys) {
      final todos = grouped[key]!;
      final dt = DateTime.parse(key);

      // Header tanggal (bubble tengah, persis WA)
      items.add(_buildDateHeader(labelGrup(dt)));

      for (final todo in todos) {
        items.add(_buildTodoCard(todo));
      }
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 100),
      children: items,
    );
  }

  // ── Date Header Bubble ────────────────────────────────────────────────────────
  Widget _buildDateHeader(String label) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 5),
          decoration: BoxDecoration(
            color: _doneColor.withOpacity(0.55),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: _primaryColor,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }

  // ── Todo Card ─────────────────────────────────────────────────────────────────
  Widget _buildTodoCard(Todo todo) {
    return Dismissible(
      key: ValueKey(todo.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          color: _deleteColor,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline_rounded, color: Colors.white, size: 26),
      ),
      // confirmDismiss mengelola hapus secara manual, selalu return false
      // agar widget tidak dihapus otomatis oleh Dismissible (kita kontrol via setState)
      confirmDismiss: (_) async {
        _deleteTodo(todo);
        return false;
      },
      onDismissed: null,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        decoration: BoxDecoration(
          color: todo.completed ? _doneColor.withOpacity(0.35) : _cardColor,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8, offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(6, 10, 12, 10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Checkbox
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Checkbox(
                  value: todo.completed,
                  onChanged: (_) => _toggleComplete(todo),
                  activeColor: _accentColor,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                  side: const BorderSide(color: _doneColor, width: 1.5),
                  visualDensity: VisualDensity.compact,
                ),
              ),
              const SizedBox(width: 4),
              // Konten utama
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      todo.title,
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: todo.completed ? _textMuted : _textDark,
                        decoration: todo.completed ? TextDecoration.lineThrough : null,
                        decorationColor: _textMuted,
                      ),
                    ),
                    if (todo.description != null && todo.description!.isNotEmpty) ...[
                      const SizedBox(height: 3),
                      Text(
                        todo.description!,
                        style: const TextStyle(fontSize: 13, color: _textMuted),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                    const SizedBox(height: 6),
                    // Tanggal + ikon centang (gaya WA)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          formatJam(todo.createdAt),
                          style: const TextStyle(
                            fontSize: 11,
                            color: _textMuted,
                            fontStyle: FontStyle.italic,
                          ),
                        ),

                      ],
                    ),
                  ],
                ),
              ),
              // Tombol edit (hanya kalau belum selesai)
              if (!todo.completed)
                IconButton(
                  icon: const Icon(Icons.edit_outlined, color: _textMuted, size: 20),
                  onPressed: () => _openFormDialog(todo: todo),
                  tooltip: 'Edit',
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  visualDensity: VisualDensity.compact,
                ),
            ],
          ),
        ),
      ),
    );
  }
}