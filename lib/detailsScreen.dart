import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'DBHelper.dart';
import 'customMassage.dart';

class DetailScreen extends StatefulWidget {
  final Map<String, dynamic> note;
  final bool isDark;

  const DetailScreen({
    super.key,
    required this.note,
    required this.isDark,
  });

  @override
  State<DetailScreen> createState() => _DetailScreenState();
}

class _DetailScreenState extends State<DetailScreen> {

  final TextEditingController titleController = TextEditingController();
  final TextEditingController descController  = TextEditingController();
  List<String> imagePaths = [];

  DBHelper db = DBHelper.getInstance;
  final ImagePicker _pick = ImagePicker();

  bool _isSaving = false;

  // ─── Category Colors ──────────────────────────────────────────────────────────
  Color _catBg(String cat) {
    final map = {
      'Work':     widget.isDark ? const Color(0xFF3D1F8A) : const Color(0xFFEDE7F6),
      'Study':    widget.isDark ? const Color(0xFF0D4A3A) : const Color(0xFFE0F2F1),
      'Personal': widget.isDark ? const Color(0xFF6B1A3A) : const Color(0xFFFCE4EC),
      'None':     widget.isDark ? const Color(0xFF2A2A3A) : const Color(0xFFEEEEEE),
    };
    return map[cat] ?? (widget.isDark ? const Color(0xFF2A2A3A) : const Color(0xFFEEEEEE));
  }

  Color _catText(String cat) {
    final map = {
      'Work':     widget.isDark ? const Color(0xFFB39DDB) : const Color(0xFF5E35B1),
      'Study':    widget.isDark ? const Color(0xFF80CBC4) : const Color(0xFF00796B),
      'Personal': widget.isDark ? const Color(0xFFF48FB1) : const Color(0xFFC2185B),
      'None':     widget.isDark ? Colors.white54 : Colors.grey,
    };
    return map[cat] ?? (widget.isDark ? Colors.white54 : Colors.grey);
  }

  // ─── Lifecycle ────────────────────────────────────────────────────────────────
  @override
  void initState() {
    super.initState();
    titleController.text = widget.note[DBHelper.columnNoteTITLE] ?? '';
    descController.text  = widget.note[DBHelper.columnNoteDESC]  ?? '';

    final imgRaw = widget.note[DBHelper.columnImagePath];
    if (imgRaw != null && imgRaw.toString().isNotEmpty) {
      try {
        imagePaths = List<String>.from(jsonDecode(imgRaw.toString()));
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    titleController.dispose();
    descController.dispose();
    super.dispose();
  }

  // ─── Helpers ──────────────────────────────────────────────────────────────────
  Color get _bg    => widget.isDark ? const Color(0xFF0C0E2B) : const Color(0xFFF5F7FB);
  Color get _bar   => widget.isDark ? const Color(0xFF06082B) : Colors.transparent;
  Color get _card  => widget.isDark ? const Color(0xFF161830) : Colors.white;
  Color get _divider => widget.isDark ? Colors.white12 : Colors.grey.shade200;

  String get _cat => widget.note[DBHelper.columnNoteCategory] as String? ?? 'None';

  bool get _hasAlarm => widget.note[DBHelper.columnReminderOn] == 1;
  String get _alarmTime => widget.note[DBHelper.columnReminderTime] ?? '';

  // ─── Save ─────────────────────────────────────────────────────────────────────
  Future<void> _save() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    await db.updateDB(
      upTitle: titleController.text.trim(),
      upDesc:  descController.text.trim(),
      SNO:     widget.note[DBHelper.columnNoteSNO],
      selectedCategory: _cat,
      reminder_time: widget.note[DBHelper.columnReminderTime] ?? '',
      reminder_on:   widget.note[DBHelper.columnReminderOn]  ?? 0,
      imagePaths: imagePaths,
    );
    if (mounted) Navigator.pop(context, true);
  }

  // ─── Delete ───────────────────────────────────────────────────────────────────
  Future<void> _delete() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: widget.isDark ? const Color(0xFF1E2040) : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text('Delete note?', style: TextStyle(fontWeight: FontWeight.w700, color: widget.isDark ? Colors.white : Colors.black87)),
        content: Text('This action cannot be undone.', style: TextStyle(color: widget.isDark ? Colors.white54 : Colors.grey.shade600)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: TextStyle(color: widget.isDark ? Colors.white54 : Colors.grey)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await db.deleteNote(SNO: widget.note[DBHelper.columnNoteSNO]);
      if (mounted) {
        ShowCustomMessage().showOverlay(context, color: Colors.redAccent, text: 'Deleted', textColor: Colors.white);
        Navigator.pop(context, true);
      }
    }
  }

  // ─── Add Images ───────────────────────────────────────────────────────────────
  void _showImagePicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: widget.isDark ? const Color(0xFF12143A) : Colors.white,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Add image', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: widget.isDark ? Colors.white : Colors.black87)),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _imgSourceTile(Icons.photo_library_rounded, 'Gallery', () async {
                  Navigator.pop(context);
                  final files = await _pick.pickMultiImage();
                  if (files.isNotEmpty) setState(() => imagePaths.addAll(files.map((e) => e.path)));
                }),
                _imgSourceTile(Icons.camera_alt_rounded, 'Camera', () async {
                  Navigator.pop(context);
                  final file = await _pick.pickImage(source: ImageSource.camera);
                  if (file != null) setState(() => imagePaths.add(file.path));
                }),
              ],
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _imgSourceTile(IconData icon, String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: const Color(0xFF6200EA).withOpacity(0.1),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, size: 30, color: const Color(0xFF6200EA)),
          ),
          const SizedBox(height: 10),
          Text(label, style: TextStyle(fontSize: 13, color: widget.isDark ? Colors.white70 : Colors.black87)),
        ],
      ),
    );
  }

  // ─── Build ────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bg,
      appBar: _buildAppBar(),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (imagePaths.isNotEmpty) _buildImageGrid(),
                _buildMetaRow(),
                _buildEditor(),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ─── AppBar ───────────────────────────────────────────────────────────────────
  PreferredSizeWidget _buildAppBar() {
    return AppBar(
      backgroundColor: _bar,
      elevation: 0,
      toolbarHeight: 62,
      flexibleSpace: Container(
        decoration: BoxDecoration(
          gradient: widget.isDark
              ? const LinearGradient(colors: [Color(0xFF06082B), Color(0xFF06082B)])
              : const LinearGradient(
            colors: [Color(0xFF6200EA), Color(0xFF3D5AFE)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
      ),
      leading: IconButton(
        onPressed: () => Navigator.pop(context, true),
        icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white, size: 20),
      ),
      title: const Text(
        'Edit Note',
        style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
      ),
      actions: [
        // ── Add image ─────────────────────────────────────────────
        _abBtn(Icons.add_photo_alternate_rounded, _showImagePicker),

        // ── Save ──────────────────────────────────────────────────
        _abBtn(Icons.check_rounded, _save, color: Colors.greenAccent.shade200),

        // ── Delete ────────────────────────────────────────────────
        _abBtn(Icons.delete_outline_rounded, _delete, color: const Color(0xFFFF6B6B)),

        const SizedBox(width: 6),
      ],
    );
  }

  Widget _abBtn(IconData icon, VoidCallback onTap, {Color color = Colors.white}) {
    return Padding(
      padding: const EdgeInsets.only(right: 4),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: 36, height: 36,
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
      ),
    );
  }

  // ─── Image Grid ───────────────────────────────────────────────────────────────
  Widget _buildImageGrid() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          height: imagePaths.length == 1 ? 200 : 180,
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: imagePaths.length + 1,         // +1 for "add more" tile
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
            ),
            itemBuilder: (_, i) {
              if (i == imagePaths.length) {
                return GestureDetector(
                  onTap: _showImagePicker,
                  child: Container(
                    decoration: BoxDecoration(
                      color: widget.isDark ? Colors.white.withOpacity(0.04) : Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: widget.isDark ? Colors.white12 : Colors.grey.shade200, width: 1.5),
                    ),
                    child: Icon(Icons.add_rounded, color: widget.isDark ? Colors.white24 : Colors.grey.shade400, size: 28),
                  ),
                );
              }
              return Stack(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(File(imagePaths[i]), fit: BoxFit.cover, width: double.infinity, height: double.infinity),
                  ),
                  Positioned(
                    top: 4, right: 4,
                    child: GestureDetector(
                      onTap: () => setState(() => imagePaths.removeAt(i)),
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                        child: const Icon(Icons.close_rounded, size: 13, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  // ─── Meta Row (category + alarm) ─────────────────────────────────────────────
  Widget _buildMetaRow() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(color: _catBg(_cat), borderRadius: BorderRadius.circular(8)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.label_rounded, size: 13, color: _catText(_cat)),
                const SizedBox(width: 5),
                Text(_cat, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: _catText(_cat))),
              ],
            ),
          ),
          if (_hasAlarm) ...[
            const SizedBox(width: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: widget.isDark ? Colors.orange.withOpacity(0.18) : const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.alarm_rounded, size: 13, color: widget.isDark ? Colors.orange.shade300 : Colors.orange.shade800),
                  const SizedBox(width: 5),
                  Text(
                    _alarmTime,
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: widget.isDark ? Colors.orange.shade300 : Colors.orange.shade800),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ─── Editor ───────────────────────────────────────────────────────────────────
  Widget _buildEditor() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 40),
      child: Container(
        decoration: BoxDecoration(
          color: _card,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _divider),
          boxShadow: widget.isDark
              ? []
              : [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 12, offset: const Offset(0, 3))],
        ),
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Title ─────────────────────────────────────────────────
            TextField(
              controller: titleController,
              cursorColor: const Color(0xFF6200EA),
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: widget.isDark ? Colors.white : const Color(0xFF1A1A2E),
                height: 1.3,
              ),
              decoration: InputDecoration(
                hintText: 'Title',
                hintStyle: TextStyle(color: widget.isDark ? Colors.white24 : Colors.grey.shade300, fontSize: 20, fontWeight: FontWeight.w700),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),

            Divider(color: _divider, height: 24),

            // ── Description ───────────────────────────────────────────
            TextField(
              controller: descController,
              cursorColor: const Color(0xFF6200EA),
              maxLines: null,
              keyboardType: TextInputType.multiline,
              style: TextStyle(
                fontSize: 15,
                height: 1.75,
                color: widget.isDark ? Colors.white60 : Colors.grey.shade700,
              ),
              decoration: InputDecoration(
                hintText: 'Start writing your note...',
                hintStyle: TextStyle(color: widget.isDark ? Colors.white24 : Colors.grey.shade400, fontSize: 15),
                border: InputBorder.none,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ],
        ),
      ),
    );
  }
}