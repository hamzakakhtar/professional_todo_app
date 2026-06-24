import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'DBHelper.dart';
import 'customMassage.dart';
import 'detailsScreen.dart';
import 'nitificationHepler.dart';


class TodoScreen extends StatefulWidget {
  const TodoScreen({super.key});

  @override
  State<TodoScreen> createState() => _TodoScreenState();
}

class _TodoScreenState extends State<TodoScreen> with SingleTickerProviderStateMixin {

  // ─── Color Palettes ───────────────────────────────────────────────────────────
  final List<Color> lightCardColors = [
    const Color(0xFFEDE7F6),
    const Color(0xFFE8F5E9),
    const Color(0xFFFCE4EC),
    const Color(0xFFE3F2FD),
    const Color(0xFFFFF3E0),
    const Color(0xFFE0F2F1),
    const Color(0xFFF3E5F5),
    const Color(0xFFE8EAF6),
    const Color(0xFFFFF8E1),
    const Color(0xFFE1F5FE),
  ];

  final List<Color> darkCardColors = [
    const Color(0xFF1E1A3A),
    const Color(0xFF1A2E1E),
    const Color(0xFF2E1A24),
    const Color(0xFF1A2536),
    const Color(0xFF2E2414),
    const Color(0xFF143028),
    const Color(0xFF2A1A34),
    const Color(0xFF1E2040),
    const Color(0xFF2E2A14),
    const Color(0xFF142030),
  ];

  // ─── Category Colors ──────────────────────────────────────────────────────────
  Color _getCategoryBg(String cat, bool dark) {
    final map = {
      'Work':     dark ? const Color(0xFF3D1F8A) : const Color(0xFFEDE7F6),
      'Study':    dark ? const Color(0xFF0D4A3A) : const Color(0xFFE0F2F1),
      'Personal': dark ? const Color(0xFF6B1A3A) : const Color(0xFFFCE4EC),
      'None':     dark ? const Color(0xFF2A2A3A) : const Color(0xFFEEEEEE),
    };
    return map[cat] ?? (dark ? const Color(0xFF2A2A3A) : const Color(0xFFEEEEEE));
  }

  Color _getCategoryText(String cat, bool dark) {
    final map = {
      'Work':     dark ? const Color(0xFFB39DDB) : const Color(0xFF5E35B1),
      'Study':    dark ? const Color(0xFF80CBC4) : const Color(0xFF00796B),
      'Personal': dark ? const Color(0xFFF48FB1) : const Color(0xFFC2185B),
      'None':     dark ? Colors.white54 : Colors.grey,
    };
    return map[cat] ?? (dark ? Colors.white54 : Colors.grey);
  }

  // ─── State ────────────────────────────────────────────────────────────────────
  final TextEditingController titleController   = TextEditingController();
  final TextEditingController descController    = TextEditingController();
  final TextEditingController searchController  = TextEditingController();

  String selectedCategory  = 'Work';
  String selectedFilter    = 'All';
  String reminderTime      = '';
  int    reminderOn        = 0;
  int    pointPosition     = 0;

  final List<String> categories = ['None', 'Work', 'Study', 'Personal'];
  final List<String> filterTabs = ['All', 'Work', 'Study', 'Personal'];

  List<Map<String, dynamic>> filteredNotes = [];
  List<Map<String, dynamic>> allNotes      = [];
  DBHelper? DBref;

  bool  isDark       = false;
  File? selectedImage;
  final ImagePicker _picker = ImagePicker();

  late AnimationController _fabAnim;

  // ─── Image Picker ─────────────────────────────────────────────────────────────
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source, imageQuality: 85, maxWidth: 800, maxHeight: 800,
      );
      if (file != null) {
        setState(() {
          selectedImage = File(file.path);
          ShowCustomMessage().showOverlay(context, color: const Color(0xFF6200EA), text: 'Image added', textColor: Colors.white);
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  // ─── Lifecycle ────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    DBref = DBHelper.getInstance;
    getNotes();
    loadTheme();
    _fabAnim = AnimationController(vsync: this, duration: const Duration(milliseconds: 300));
    _fabAnim.forward();
  }

  @override
  void dispose() {
    titleController.dispose();
    descController.dispose();
    searchController.dispose();
    _fabAnim.dispose();
    super.dispose();
  }

  // ─── Theme ────────────────────────────────────────────────────────────────────
  Future<void> saveTheme() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('theme', isDark);
  }

  Future<void> loadTheme() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() => isDark = prefs.getBool('theme') ?? false);
  }

  // ─── Data ─────────────────────────────────────────────────────────────────────
  Future<void> getNotes() async {
    allNotes     = await DBref!.getAllNotes();
    filteredNotes = _applyFilter(allNotes, selectedFilter);
    if (mounted) setState(() {});
  }

  List<Map<String, dynamic>> _applyFilter(List<Map<String, dynamic>> notes, String filter) {
    if (filter == 'All') return notes;
    return notes.where((n) => n[DBHelper.columnNoteCategory] == filter).toList();
  }

  void _setFilter(String filter) {
    setState(() {
      selectedFilter = filter;
      final base = searchController.text.isNotEmpty
          ? allNotes.where((n) =>
      n[DBHelper.columnNoteTITLE].toString().toLowerCase().contains(searchController.text.toLowerCase()) ||
          n[DBHelper.columnNoteDESC].toString().toLowerCase().contains(searchController.text.toLowerCase())).toList()
          : allNotes;
      filteredNotes = _applyFilter(base, filter);
    });
  }

  void searchData(String value) {
    final base = value.isEmpty
        ? allNotes
        : allNotes.where((n) =>
    n[DBHelper.columnNoteTITLE].toString().toLowerCase().contains(value.toLowerCase()) ||
        n[DBHelper.columnNoteDESC].toString().toLowerCase().contains(value.toLowerCase())).toList();
    setState(() => filteredNotes = _applyFilter(base, selectedFilter));
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────────
  String _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return 'Good morning ☀️';
    if (h < 17) return 'Good afternoon 👋';
    return 'Good evening 🌙';
  }

  Color get _bgColor   => isDark ? const Color(0xFF0C0E2B) : const Color(0xFFF5F7FB);
  Color get _barColor  => isDark ? const Color(0xFF06082B) : Colors.transparent;

  // ─── Build ────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      extendBodyBehindAppBar: false,
      appBar: _buildAppBar(),
      floatingActionButton: _buildFAB(),
      body: Column(
        children: [
          _buildSearchBar(),
          _buildFilterPills(),
          Expanded(child: _buildNotesList()),
        ],
      ),
    );
  }

  // ─── AppBar ───────────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      toolbarHeight: 72,
      elevation: 0,
      backgroundColor: _barColor,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: isDark
              ? const LinearGradient(colors: [Color(0xFF06082B), Color(0xFF06082B)])
              : const LinearGradient(
            colors: [Color(0xFF6200EA), Color(0xFF3D5AFE)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _greeting(),
            style: const TextStyle(fontSize: 12, color: Colors.white70, fontWeight: FontWeight.w400),
          ),
          const SizedBox(height: 2),
          const Text(
            'All Notes',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Colors.white, letterSpacing: 0.3),
          ),
        ],
      ),
      actions: [
        _AppBarIconBtn(
          icon: isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
          onTap: () {
            isDark = !isDark;
            saveTheme();
            setState(() {});
          },
        ),
        const SizedBox(width: 8),
      ],
    );
  }

  // ─── Search Bar ───────────────────────────────────────────────────────────────
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 4),
      child: Container(
        height: 46,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF161830) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isDark ? Colors.white12 : Colors.grey.shade200,
          ),
          boxShadow: isDark
              ? []
              : [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 8, offset: const Offset(0, 2))],
        ),
        child: TextField(
          controller: searchController,
          onChanged: searchData,
          style: TextStyle(fontSize: 13, color: isDark ? Colors.white : Colors.black87),
          decoration: InputDecoration(
            hintText: 'Search notes...',
            hintStyle: TextStyle(color: isDark ? Colors.white30 : Colors.grey.shade400, fontSize: 13),
            prefixIcon: Icon(Icons.search_rounded, color: isDark ? Colors.white30 : Colors.grey.shade400, size: 20),
            suffixIcon: searchController.text.isNotEmpty
                ? IconButton(
              onPressed: () {
                searchController.clear();
                searchData('');
              },
              icon: const Icon(Icons.close_rounded, color: Colors.redAccent, size: 18),
            )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(vertical: 13),
          ),
        ),
      ),
    );
  }

  // ─── Filter Pills ─────────────────────────────────────────────────────────────
  Widget _buildFilterPills() {
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        itemCount: filterTabs.length,
        itemBuilder: (_, i) {
          final tab    = filterTabs[i];
          final active = tab == selectedFilter;
          return GestureDetector(
            onTap: () => _setFilter(tab),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: const EdgeInsets.only(right: 8),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 7),
              decoration: BoxDecoration(
                color: active
                    ? const Color(0xFF6200EA)
                    : (isDark ? Colors.white.withOpacity(0.06) : Colors.grey.shade100),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: active ? const Color(0xFF6200EA) : Colors.transparent,
                ),
              ),
              child: Text(
                tab,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: active ? Colors.white : (isDark ? Colors.white54 : Colors.grey.shade600),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ─── Notes Grid ───────────────────────────────────────────────────────────────
  Widget _buildNotesList() {
    if (filteredNotes.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: isDark ? Colors.white.withOpacity(0.04) : Colors.grey.shade100,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.note_alt_outlined, size: 52, color: isDark ? Colors.white24 : Colors.grey.shade400),
            ),
            const SizedBox(height: 16),
            Text(
              'No notes yet',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: isDark ? Colors.white54 : Colors.grey.shade600),
            ),
            const SizedBox(height: 6),
            Text(
              'Tap + to create your first note',
              style: TextStyle(fontSize: 13, color: isDark ? Colors.white30 : Colors.grey.shade400),
            ),
          ],
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 16),
      child: GridView.builder(
        itemCount: filteredNotes.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          mainAxisExtent: 200,
        ),
        itemBuilder: (_, index) => _buildNoteCard(index),
      ),
    );
  }

  // ─── Note Card ────────────────────────────────────────────────────────────────
  Widget _buildNoteCard(int index) {
    final note     = filteredNotes[index];
    final cat      = note[DBHelper.columnNoteCategory] as String? ?? 'None';
    final hasAlarm = note[DBHelper.columnReminderOn] == 1;
    final cardColor = isDark
        ? darkCardColors[index % darkCardColors.length]
        : lightCardColors[index % lightCardColors.length];

    return Dismissible(
      key: Key(note[DBHelper.columnNoteSNO].toString()),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF2B1B1B) : const Color(0xFFFFEBEE),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.delete_outline_rounded, color: isDark ? Colors.redAccent : Colors.red, size: 28),
            const SizedBox(height: 4),
            Text('Delete', style: TextStyle(fontSize: 11, color: isDark ? Colors.redAccent : Colors.red)),
          ],
        ),
      ),
      onDismissed: (_) async {
        final ok = await DBref!.deleteNote(SNO: note[DBHelper.columnNoteSNO]);
        if (ok) {
          getNotes();
          if (mounted) ShowCustomMessage().showOverlay(context, color: Colors.redAccent, text: 'Deleted', textColor: Colors.white);
        }
      },
      child: GestureDetector(
        onTap: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => DetailScreen(note: note, isDark: isDark)),
          );
          if (result == true) getNotes();
        },
        child: Container(
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(18),
            boxShadow: isDark
                ? [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 6, offset: const Offset(0, 2))]
                : [BoxShadow(color: Colors.black.withOpacity(0.06), blurRadius: 10, offset: const Offset(0, 3))],
          ),
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Top row: category + menu ──────────────────────────────
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getCategoryBg(cat, isDark),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: _getCategoryText(cat, isDark)),
                    ),
                  ),
                  _buildPopupMenu(index),
                ],
              ),

              const SizedBox(height: 8),

              // ── Alarm badge ───────────────────────────────────────────
              if (hasAlarm)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: isDark ? Colors.orange.withOpacity(0.18) : const Color(0xFFFFF3E0),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.alarm_rounded, size: 11, color: isDark ? Colors.orange.shade300 : Colors.orange.shade800),
                        const SizedBox(width: 4),
                        Text(
                          note[DBHelper.columnReminderTime] ?? '',
                          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: isDark ? Colors.orange.shade300 : Colors.orange.shade800),
                        ),
                      ],
                    ),
                  ),
                ),

              // ── Title ─────────────────────────────────────────────────
              Text(
                note[DBHelper.columnNoteTITLE],
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                  color: isDark ? Colors.white.withOpacity(0.92) : const Color(0xFF1A1A2E),
                ),
              ),

              const SizedBox(height: 6),

              // ── Description ───────────────────────────────────────────
              Expanded(
                child: Text(
                  note[DBHelper.columnNoteDESC],
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 12, height: 1.55, color: isDark ? Colors.white38 : Colors.grey.shade500),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Popup Menu ───────────────────────────────────────────────────────────────
  Widget _buildPopupMenu(int index) {
    final note     = filteredNotes[index];
    final hasAlarm = note[DBHelper.columnReminderOn] == 1;

    return PopupMenuButton<String>(
      padding: EdgeInsets.zero,
      constraints: const BoxConstraints(minWidth: 140),
      color: isDark ? const Color(0xFF1E1E3A) : Colors.white,
      elevation: 8,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      icon: Icon(Icons.more_horiz_rounded, color: isDark ? Colors.white38 : Colors.grey.shade500, size: 20),
      itemBuilder: (_) => [
        if (hasAlarm)
          _popupItem('cancel', 'Cancel Alarm', Icons.alarm_off_rounded, Colors.redAccent)
        else
          _popupItem('alarm', 'Set Alarm', Icons.alarm_add_rounded, const Color(0xFF6200EA)),
      ],
      onSelected: (value) async {
        if (value == 'alarm') {
          final picked = await showTimePicker(context: context, initialTime: TimeOfDay.now());
          if (picked != null) {
            final now  = DateTime.now();
            var sched  = DateTime(now.year, now.month, now.day, picked.hour, picked.minute);
            if (sched.isBefore(now)) sched = sched.add(const Duration(days: 1));
            await DBref!.updateReminder(
              sno: note[DBHelper.columnNoteSNO],
              time: picked.format(context),
              isOn: 1,
            );
            await NotificationHelper.scheduleAlarm(
              id: note[DBHelper.columnNoteSNO],
              scheduledTime: sched,
              title: note[DBHelper.columnNoteTITLE],
              body: note[DBHelper.columnNoteDESC],
            );
          }
        } else {
          await DBref!.cancelReminder(note[DBHelper.columnNoteSNO]);
        }
        await getNotes();
        if (mounted) setState(() {});
      },
    );
  }

  PopupMenuItem<String> _popupItem(String value, String label, IconData icon, Color color) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 10),
          Text(label, style: TextStyle(fontSize: 13, color: color, fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }

  // ─── FAB ──────────────────────────────────────────────────────────────────────
  Widget _buildFAB() {
    return ScaleTransition(
      scale: CurvedAnimation(parent: _fabAnim, curve: Curves.elasticOut),
      child: Container(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF7C3AED), Color(0xFF3D5AFE)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(18),
          boxShadow: [BoxShadow(color: const Color(0xFF6200EA).withOpacity(0.45), blurRadius: 20, offset: const Offset(0, 6))],
        ),
        child: FloatingActionButton(
          backgroundColor: Colors.transparent,
          elevation: 0,
          onPressed: () => showModalBottomSheet(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => getBottomsheetWidget(),
          ),
          child: const Icon(Icons.add_rounded, size: 28, color: Colors.white),
        ),
      ),
    );
  }

  // ─── Bottom Sheet ─────────────────────────────────────────────────────────────
  Widget getBottomsheetWidget({bool isUpdate = false, int id = 0}) {
    if (!isUpdate) {
      titleController.clear();
      descController.clear();
      selectedCategory = 'Work';
      selectedImage    = null;
      reminderTime     = '';
      reminderOn       = 0;
    }

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF12143A) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Handle ───────────────────────────────────────────────
              Container(
                width: 40, height: 4,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.grey.shade300,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 18),

              // ── Heading ──────────────────────────────────────────────
              Text(
                isUpdate ? 'Update Note' : 'New Note',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: isDark ? Colors.white : const Color(0xFF6200EA)),
              ),
              const SizedBox(height: 20),

              // ── Category dropdown ────────────────────────────────────
              _bsDropdown(),
              const SizedBox(height: 12),

              // ── Title field ──────────────────────────────────────────
              _bsField(controller: titleController, hint: 'Title', icon: Icons.title_rounded),
              const SizedBox(height: 12),

              // ── Desc field ───────────────────────────────────────────
              _bsDescField(),
              const SizedBox(height: 22),

              // ── Buttons ──────────────────────────────────────────────
              Row(
                children: [
                  Expanded(child: _bsPrimaryBtn(isUpdate)),
                  const SizedBox(width: 10),
                  Expanded(child: _bsSecondaryBtn()),
                ],
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _bsDropdown() {
    return StatefulBuilder(
      builder: (ctx, setLocal) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1E2040) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isDark ? Colors.white10 : Colors.transparent),
        ),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: selectedCategory,
            isExpanded: true,
            dropdownColor: isDark ? const Color(0xFF1E2040) : Colors.white,
            icon: Icon(Icons.keyboard_arrow_down_rounded, color: isDark ? Colors.white54 : Colors.grey),
            items: categories.map((cat) => DropdownMenuItem(
              value: cat,
              child: Row(
                children: [
                  Icon(Icons.label_rounded, size: 16, color: _getCategoryText(cat, isDark)),
                  const SizedBox(width: 8),
                  Text(cat, style: TextStyle(color: isDark ? Colors.white70 : Colors.black87, fontSize: 14)),
                ],
              ),
            )).toList(),
            onChanged: (v) => setState(() => selectedCategory = v!),
          ),
        ),
      ),
    );
  }

  Widget _bsField({required TextEditingController controller, required String hint, required IconData icon}) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2040) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white10 : Colors.transparent),
      ),
      child: TextField(
        controller: controller,
        style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: isDark ? Colors.white30 : Colors.grey.shade400, fontSize: 14),
          prefixIcon: Icon(icon, size: 18, color: isDark ? Colors.white38 : Colors.grey),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _bsDescField() {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E2040) : Colors.grey.shade100,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: isDark ? Colors.white10 : Colors.transparent),
      ),
      child: TextField(
        controller: descController,
        maxLines: 4,
        style: TextStyle(color: isDark ? Colors.white : Colors.black87, fontSize: 14),
        decoration: InputDecoration(
          hintText: 'Description',
          hintStyle: TextStyle(color: isDark ? Colors.white30 : Colors.grey.shade400, fontSize: 14),
          prefixIcon: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Icon(Icons.notes_rounded, size: 18, color: isDark ? Colors.white38 : Colors.grey),
          ),
          suffixIcon: Padding(
            padding: const EdgeInsets.only(top: 12),
            child: IconButton(
              icon: Icon(
                selectedImage != null ? Icons.check_circle_rounded : Icons.add_photo_alternate_rounded,
                color: selectedImage != null ? Colors.green : (isDark ? Colors.white38 : const Color(0xFF6200EA)),
                size: 22,
              ),
              onPressed: () => showModalBottomSheet(
                context: context,
                backgroundColor: isDark ? const Color(0xFF12143A) : Colors.white,
                shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
                builder: (_) => Padding(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _imageSourceBtn(Icons.photo_library_rounded, 'Gallery', ImageSource.gallery),
                      _imageSourceBtn(Icons.camera_alt_rounded, 'Camera', ImageSource.camera),
                    ],
                  ),
                ),
              ),
            ),
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.fromLTRB(0, 14, 0, 14),
        ),
      ),
    );
  }

  Widget _imageSourceBtn(IconData icon, String label, ImageSource source) {
    return GestureDetector(
      onTap: () { Navigator.pop(context); _pickImage(source); },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF6200EA).withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(icon, size: 28, color: const Color(0xFF6200EA)),
          ),
          const SizedBox(height: 8),
          Text(label, style: TextStyle(fontSize: 13, color: isDark ? Colors.white70 : Colors.black87)),
        ],
      ),
    );
  }

  Widget _bsPrimaryBtn(bool isUpdate) {
    return GestureDetector(
      onTap: () async {
        final title = titleController.text.trim();
        final desc  = descController.text.trim();
        if (title.isEmpty && desc.isEmpty) {
          ShowCustomMessage().showOverlay(context, color: Colors.orange, text: 'Please fill title or description', textColor: Colors.white);
          return;
        }
        await DBref!.addNotes(
          mTitle: title,
          mDesc: desc,
          category: selectedCategory,
          position: pointPosition,
          reminder_time: reminderTime,
          reminder_on: reminderOn,
          imagePaths: selectedImage == null ? [] : [selectedImage!.path],
        );
        await getNotes();
        selectedImage = null;
        titleController.clear();
        descController.clear();
        if (mounted) Navigator.pop(context);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          gradient: const LinearGradient(colors: [Color(0xFF7C3AED), Color(0xFF3D5AFE)]),
          borderRadius: BorderRadius.circular(14),
          boxShadow: [BoxShadow(color: const Color(0xFF6200EA).withOpacity(0.35), blurRadius: 12, offset: const Offset(0, 4))],
        ),
        child: Center(
          child: Text(
            isUpdate ? 'Update' : 'Add Note',
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
          ),
        ),
      ),
    );
  }

  Widget _bsSecondaryBtn() {
    return GestureDetector(
      onTap: () {
        titleController.clear();
        descController.clear();
        Navigator.pop(context);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: isDark ? Colors.white24 : const Color(0xFF6200EA).withOpacity(0.4)),
        ),
        child: Center(
          child: Text(
            'Cancel',
            style: TextStyle(
              color: isDark ? Colors.white70 : const Color(0xFF6200EA),
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
        ),
      ),
    );
  }
}

// ─── AppBar Icon Button Widget ────────────────────────────────────────────────
class _AppBarIconBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _AppBarIconBtn({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.15),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    );
  }
}