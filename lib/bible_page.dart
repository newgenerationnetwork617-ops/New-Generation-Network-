import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bible_repository.dart';
import 'bible_audio_page.dart';
import 'bible_saved_page.dart';
import 'bible_reading_plans_page.dart';
import 'prayer_journal_page.dart';
import 'home_screen_widget_service.dart';

class BiblePage extends StatefulWidget {
  const BiblePage({super.key});

  @override
  State<BiblePage> createState() => _BiblePageState();
}

class _BiblePageState extends State<BiblePage> {
  int section = 0;

  @override
  Widget build(BuildContext context) {
    final repository = BibleRepository();
    final books = repository.bookNames;
    final visibleBooks = section == 0 ? books.take(39).toList() : books.skip(39).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Holy Bible'),
        actions: [],
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.startFloat,
      floatingActionButton: FloatingActionButton.small(
        heroTag: 'ngn_bible_tools_fab',
        tooltip: 'Bible Tools',
        onPressed: () => Navigator.of(context).push(
          MaterialPageRoute(builder: (_) => const BibleToolsPage()),
        ),
        backgroundColor: const Color(0xFFE0AD25),
        foregroundColor: const Color(0xFF081629),
        child: const Icon(Icons.grid_view_rounded),
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
          child: TextField(
            readOnly: true,
            onTap: () => showSearch(
              context: context,
              delegate: BibleSearchDelegate(repository),
            ),
            decoration: InputDecoration(
              hintText: 'Search the Bible',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: const Icon(Icons.tune_rounded),
              filled: true,
              fillColor: Theme.of(context).colorScheme.surface,
              contentPadding: const EdgeInsets.symmetric(vertical: 13),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
          child: SizedBox(
            width: double.infinity,
            child: SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 0, icon: Icon(Icons.history_edu_rounded), label: Text('Old')),
                ButtonSegment(value: 1, icon: Icon(Icons.auto_stories_rounded), label: Text('New')),
                ButtonSegment(value: 2, icon: Icon(Icons.edit_note_rounded), label: Text('Notes')),
              ],
              selected: {section},
              onSelectionChanged: (value) => setState(() => section = value.first),
              showSelectedIcon: false,
            ),
          ),
        ),
        if (section == 2)
          Expanded(child: _BibleNotesPanel(onChanged: () => setState(() {})))
        else
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                Card(
                  child: ListTile(
                    leading: const CircleAvatar(backgroundColor: Color(0xFF173D70), child: Icon(Icons.offline_bolt_rounded, color: Color(0xFFE0AD25))),
                    title: Text(section == 0 ? 'Old Testament' : 'New Testament'),
                    subtitle: Text(section == 0 ? '39 books • available offline' : '27 books • available offline'),
                  ),
                ),
                const SizedBox(height: 8),
                ...visibleBooks.map((book) => _BookTile(repository: repository, book: book)),
              ],
            ),
          ),
      ]),
    );
  }
}

class BibleToolsPage extends StatelessWidget {
  const BibleToolsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bible Tools')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        children: [
          _tool(context, Icons.bookmarks_rounded, 'Saved Bible', 'Your bookmarked verses', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BibleSavedPage()))),
          _tool(context, Icons.volunteer_activism_rounded, 'Prayer Journal', 'Keep track of your prayers', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrayerJournalPage()))),
          _tool(context, Icons.calendar_month_rounded, 'Bible Reading Plans', 'Guided plans, personal plans and reading history', () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BibleReadingPlansPage()))),
        ],
      ),
    );
  }

  Widget _tool(BuildContext context, IconData icon, String title, String subtitle, VoidCallback onTap) {
    return Card(
      margin: const EdgeInsets.only(bottom: 9),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF173D70),
          child: Icon(icon, color: const Color(0xFFE0AD25)),
        ),
        title: Text(title),
        subtitle: Text(subtitle),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

class _BibleNotesPanel extends StatefulWidget {
  const _BibleNotesPanel({required this.onChanged});
  final VoidCallback onChanged;
  @override
  State<_BibleNotesPanel> createState() => _BibleNotesPanelState();
}

class _BibleNotesPanelState extends State<_BibleNotesPanel> {
  Map<String, String> notes = const {};

  @override
  void initState() { super.initState(); load(); }

  String reference(String key) {
    final p = key.split('|');
    return p.length == 3 ? '${p[0]} ${p[1]}:${p[2]}' : key;
  }

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final found = <String, String>{};
    for (final key in prefs.getKeys()) {
      if (key.startsWith('bible_note_')) {
        final value = prefs.getString(key);
        if (value != null && value.trim().isNotEmpty) found[key.substring('bible_note_'.length)] = value;
      }
    }
    if (mounted) setState(() => notes = found);
  }

  Future<void> edit(String key, String current) async {
    final controller = TextEditingController(text: current);
    final value = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Note • ${reference(key)}'),
        content: TextField(controller: controller, autofocus: true, minLines: 4, maxLines: 8, decoration: const InputDecoration(hintText: 'Write your personal note...')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (value == null) return;
    final prefs = await SharedPreferences.getInstance();
    if (value.isEmpty) {
      await prefs.remove('bible_note_$key');
    } else {
      await prefs.setString('bible_note_$key', value);
    }
    await load();
    widget.onChanged();
  }

  Future<void> remove(String key) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('bible_note_$key');
    await load();
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final keys = notes.keys.toList()..sort((a, b) => reference(a).compareTo(reference(b)));
    if (keys.isEmpty) {
      return const Center(child: Padding(padding: EdgeInsets.all(28), child: Text('No Bible notes yet.\n\nOpen a Bible chapter, use the menu beside a verse, and choose “Write a note”. Your notes are stored on this phone.', textAlign: TextAlign.center)));
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
      itemCount: keys.length,
      itemBuilder: (context, index) {
        final key = keys[index];
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            leading: const CircleAvatar(backgroundColor: Color(0xFF173D70), child: Icon(Icons.edit_note_rounded, color: Color(0xFFE0AD25))),
            title: Text(reference(key), style: const TextStyle(fontWeight: FontWeight.w800)),
            subtitle: Text(notes[key] ?? ''),
            onTap: () => edit(key, notes[key] ?? ''),
            trailing: IconButton(tooltip: 'Delete note', onPressed: () => remove(key), icon: const Icon(Icons.delete_outline_rounded)),
          ),
        );
      },
    );
  }
}

class _BookTile extends StatelessWidget {
  const _BookTile({required this.repository, required this.book});

  final BibleRepository repository;
  final String book;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: ListTile(
        leading: const CircleAvatar(backgroundColor: Color(0xFF173D70), child: Icon(Icons.menu_book_rounded, color: Color(0xFFE0AD25))),
        title: Text(book),
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BibleBookPage(
              repository: repository,
              book: book,
            ),
          ),
        ),
      ),
    );
  }
}

class BibleBookPage extends StatelessWidget {
  const BibleBookPage({
    super.key,
    required this.repository,
    required this.book,
  });

  final BibleRepository repository;
  final String book;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(book)),
      body: FutureBuilder<List<BibleChapter>>(
        future: repository.chapters(book),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Bible data is not ready: ${snapshot.error}'),
            );
          }

          final chapters = snapshot.data ?? const [];
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemCount: chapters.length,
            itemBuilder: (context, index) {
              final chapter = chapters[index];
              return Card(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => BibleChapterPage(
                        repository: repository,
                        book: book,
                        chapter: chapter.number,
                      ),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      '${chapter.number}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

class BibleChapterPage extends StatefulWidget {
  const BibleChapterPage({
    super.key,
    required this.repository,
    required this.book,
    required this.chapter,
    this.initialVerse,
  });

  final BibleRepository repository;
  final String book;
  final int chapter;
  final int? initialVerse;

  @override
  State<BibleChapterPage> createState() => _BibleChapterPageState();
}

class _BibleChapterPageState extends State<BibleChapterPage> {
  Set<String> _bookmarks = <String>{};
  final Map<String, int> _highlights = <String, int>{};
  final ScrollController _readerScrollController = ScrollController();
  late Future<List<BibleVerse>> _versesFuture;
  final Set<int> _selectedVerseNumbers = <int>{};
  List<BibleVerse> _visibleVerses = const <BibleVerse>[];
  bool _chapterCompleted = false;
  bool _selectionMode = false;
  bool _initialVerseJumpDone = false;

  String get _chapterKey => '${widget.book}|${widget.chapter}';
  String _key(int verse) => '${widget.book}|${widget.chapter}|$verse';

  @override
  void initState() {
    super.initState();
    _versesFuture = widget.repository.verses(widget.book, widget.chapter);
    _loadBookmarks();
    _loadChapterProgress();
  }

  Future<void> _loadChapterProgress() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() => _chapterCompleted = prefs.getString('bible_chapter_done_$_chapterKey') != null);
  }

  Future<void> _toggleChapterProgress() async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'bible_chapter_done_$_chapterKey';
    if (_chapterCompleted) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, DateTime.now().toIso8601String());
    }
    if (mounted) setState(() => _chapterCompleted = !_chapterCompleted);
    await HomeScreenWidgetService.refreshProgressAndPrayerWidgets();
  }

  Future<void> _loadBookmarks() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _bookmarks = (prefs.getStringList('bible_bookmarks') ?? const <String>[]).toSet();
      _highlights.clear();
      for (final entry in prefs.getStringList('bible_verse_highlights') ?? const <String>[]) {
        final splitAt = entry.lastIndexOf('|');
        if (splitAt > 0) {
          final color = int.tryParse(entry.substring(splitAt + 1));
          if (color != null) _highlights[entry.substring(0, splitAt)] = color;
        }
      }
    });
  }

  Future<void> _toggleBookmark(BibleVerse verse) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _key(verse.number);
    setState(() {
      _bookmarks.contains(key) ? _bookmarks.remove(key) : _bookmarks.add(key);
    });
    await prefs.setStringList('bible_bookmarks', _bookmarks.toList());
  }

  Future<void> _copyVerse(BibleVerse verse) async {
    final reference = '${widget.book} ${widget.chapter}:${verse.number}';
    await Clipboard.setData(ClipboardData(text: '$reference — ${verse.text}'));
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$reference copied.')),
      );
    }
  }

  Future<void> _editNote(BibleVerse verse) async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'bible_note_${_key(verse.number)}';
    final controller = TextEditingController(text: prefs.getString(key) ?? '');
    if (!mounted) return;
    final note = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Note • ${widget.book} ${widget.chapter}:${verse.number}'),
        content: TextField(
          controller: controller,
          autofocus: true,
          minLines: 4,
          maxLines: 8,
          decoration: const InputDecoration(
            hintText: 'Write your personal note...',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text.trim()), child: const Text('Save')),
        ],
      ),
    );
    controller.dispose();
    if (note == null) return;
    if (note.isEmpty) {
      await prefs.remove(key);
    } else {
      await prefs.setString(key, note);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(note.isEmpty ? 'Note removed.' : 'Note saved on this phone.')),
      );
    }
  }

  void _toggleVerseSelection(BibleVerse verse, {bool begin = false}) {
    setState(() {
      if (begin) {
        _selectionMode = true;
        _selectedVerseNumbers
          ..clear()
          ..add(verse.number);
      } else if (!_selectedVerseNumbers.add(verse.number)) {
        _selectedVerseNumbers.remove(verse.number);
      }
    });
  }

  List<BibleVerse> get _selectedVerses => _visibleVerses
      .where((verse) => _selectedVerseNumbers.contains(verse.number))
      .toList();

  void _clearVerseSelection() {
    setState(_selectedVerseNumbers.clear);
  }

  Future<void> _copySelectedVerses() async {
    final selected = _selectedVerses;
    final text = selected.map((verse) =>
      '${widget.book} ${widget.chapter}:${verse.number} — ${verse.text}'
    ).join('\n');
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${selected.length} verses copied.')),
    );
    _clearVerseSelection();
  }

  Future<void> _bookmarkSelectedVerses() async {
    final prefs = await SharedPreferences.getInstance();
    final selected = _selectedVerses;
    final updated = Set<String>.from(_bookmarks);
    for (final verse in selected) {
      updated.add(_key(verse.number));
    }
    await prefs.setStringList('bible_bookmarks', updated.toList());
    if (!mounted) return;
    setState(() {
      _bookmarks = updated;
      _selectedVerseNumbers.clear();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('${selected.length} verses bookmarked.')),
    );
  }

  Future<void> _highlightSelectedVerses(int color) async {
    final prefs = await SharedPreferences.getInstance();
    final selected = _selectedVerses;
    setState(() {
      for (final verse in selected) {
        _highlights[_key(verse.number)] = color;
      }
      _selectedVerseNumbers.clear();
    });
    await prefs.setStringList(
      'bible_verse_highlights',
      _highlights.entries.map((entry) => '${entry.key}|${entry.value}').toList(),
    );
  }

  Future<void> _showBulkHighlightPicker() async {
    final color = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Highlight selected verses', style: TextStyle(fontWeight: FontWeight.bold)),
              const SizedBox(height: 14),
              Wrap(
                spacing: 18,
                children: [
                  for (final color in const [0xFFFFE082, 0xFFA5D6A7, 0xFF90CAF9, 0xFFE1BEE7])
                    IconButton(
                      tooltip: 'Apply highlight',
                      onPressed: () => Navigator.pop(sheetContext, color),
                      icon: CircleAvatar(radius: 17, backgroundColor: Color(color)),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (color != null && mounted) await _highlightSelectedVerses(color);
  }

  Future<void> _setHighlight(BibleVerse verse, int? color) async {
    final prefs = await SharedPreferences.getInstance();
    final key = _key(verse.number);
    setState(() {
      if (color == null) {
        _highlights.remove(key);
      } else {
        _highlights[key] = color;
      }
    });
    await prefs.setStringList(
      'bible_verse_highlights',
      _highlights.entries.map((entry) => '${entry.key}|${entry.value}').toList(),
    );
  }

  Future<void> _showVerseActions(BibleVerse verse) async {
    final key = _key(verse.number);
    final bookmarked = _bookmarks.contains(key);
    final existingHighlight = _highlights[key];
    final selectedColor = await showModalBottomSheet<int?>(
      context: context,
      showDragHandle: true,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${widget.book} ${widget.chapter}:${verse.number}',
                    style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.copy_rounded),
                title: const Text('Copy verse'),
                onTap: () => Navigator.pop(sheetContext, -1),
              ),
              ListTile(
                leading: Icon(bookmarked ? Icons.bookmark_remove_rounded : Icons.bookmark_add_rounded),
                title: Text(bookmarked ? 'Remove bookmark' : 'Bookmark verse'),
                onTap: () => Navigator.pop(sheetContext, -2),
              ),
              ListTile(
                leading: const Icon(Icons.edit_note_rounded),
                title: const Text('Write a note'),
                onTap: () => Navigator.pop(sheetContext, -3),
              ),
              const Divider(height: 8),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
                child: Align(alignment: Alignment.centerLeft, child: Text('Highlight verse', style: Theme.of(sheetContext).textTheme.labelLarge)),
              ),
              Wrap(
                alignment: WrapAlignment.spaceEvenly,
                spacing: 18,
                children: [
                  for (final color in const [0xFFFFE082, 0xFFA5D6A7, 0xFF90CAF9, 0xFFE1BEE7])
                    IconButton(
                      tooltip: 'Apply highlight',
                      onPressed: () => Navigator.pop(sheetContext, color),
                      icon: CircleAvatar(
                        radius: 15,
                        backgroundColor: Color(color),
                        child: existingHighlight == color ? const Icon(Icons.check, color: Colors.black, size: 17) : null,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Remove highlight',
                    onPressed: existingHighlight == null ? null : () => Navigator.pop(sheetContext, -4),
                    icon: const Icon(Icons.format_color_reset_rounded),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
    if (!mounted || selectedColor == null) return;
    if (selectedColor == -1) {
      await _copyVerse(verse);
    } else if (selectedColor == -2) {
      await _toggleBookmark(verse);
    } else if (selectedColor == -3) {
      await _editNote(verse);
    } else if (selectedColor == -4) {
      await _setHighlight(verse, null);
    } else {
      await _setHighlight(verse, selectedColor);
    }
  }

  Future<void> _openPassagePicker() async {
    String selectedBook = widget.book;
    int selectedChapter = widget.chapter;
    final verseController = TextEditingController();
    final selection = await showModalBottomSheet<List<dynamic>>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetContext) {
        Future<List<BibleChapter>> chaptersFuture = widget.repository.chapters(selectedBook);
        return StatefulBuilder(
        builder: (context, setSheetState) => SafeArea(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 8, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
            child: FutureBuilder<List<BibleChapter>>(
              future: chaptersFuture,
              builder: (context, snapshot) {
                final chapters = snapshot.data ?? const <BibleChapter>[];
                final validChapter = chapters.any((item) => item.number == selectedChapter)
                    ? selectedChapter
                    : (chapters.isEmpty ? 1 : chapters.first.number);
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Go to a passage', style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      value: selectedBook,
                      isExpanded: true,
                      decoration: const InputDecoration(labelText: 'Bible book', border: OutlineInputBorder()),
                      items: widget.repository.bookNames.map((name) => DropdownMenuItem(value: name, child: Text(name))).toList(),
                      onChanged: (value) {
                        if (value != null) setSheetState(() { selectedBook = value; selectedChapter = 1; verseController.clear(); chaptersFuture = widget.repository.chapters(value); });
                      },
                    ),
                    const SizedBox(height: 12),
                    if (snapshot.connectionState == ConnectionState.waiting)
                      const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
                    else if (snapshot.hasError)
                      Text('Could not load chapters: ${snapshot.error}')
                    else
                      DropdownButtonFormField<int>(
                        value: validChapter,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Chapter', border: OutlineInputBorder()),
                        items: chapters.map((item) => DropdownMenuItem(value: item.number, child: Text('Chapter ${item.number}'))).toList(),
                        onChanged: (value) { if (value != null) setSheetState(() => selectedChapter = value); },
                      ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: verseController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Verse (optional)', hintText: 'e.g. 16', border: OutlineInputBorder()),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: chapters.isEmpty ? null : () => Navigator.pop(sheetContext, [selectedBook, validChapter, int.tryParse(verseController.text.trim())]),
                        child: const Text('Open passage'),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      },
    );
    verseController.dispose();
    if (selection == null || !mounted) return;
    final nextBook = selection[0] as String;
    final nextChapter = selection[1] as int;
    final nextVerse = selection[2] as int?;
    if (nextBook == widget.book && nextChapter == widget.chapter && nextVerse == null) return;
    Navigator.of(context).pushReplacement(MaterialPageRoute(
      builder: (_) => BibleChapterPage(
        repository: widget.repository,
        book: nextBook,
        chapter: nextChapter,
        initialVerse: nextVerse,
      ),
    ));
  }

  @override
  void dispose() {
    _readerScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextButton(
          onPressed: _openPassagePicker,
          style: TextButton.styleFrom(foregroundColor: Colors.white, padding: EdgeInsets.zero),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(child: Text('${widget.book} ${widget.chapter}', overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800))),
              const SizedBox(width: 5),
              const Icon(Icons.arrow_drop_down_rounded, color: Color(0xFFE0AD25), size: 26),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Search the Bible',
            onPressed: () => showSearch(
              context: context,
              delegate: BibleSearchDelegate(widget.repository),
            ),
            icon: const Icon(Icons.search_rounded),
          ),
          IconButton(
            tooltip: _selectionMode ? 'Exit verse selection' : 'Select multiple verses',
            onPressed: () {
              setState(() {
                _selectionMode = !_selectionMode;
                if (!_selectionMode) _selectedVerseNumbers.clear();
              });
            },
            icon: Icon(_selectionMode ? Icons.check_box_rounded : Icons.library_add_check_rounded),
          ),
          IconButton(
            tooltip: 'Listen to this chapter',
            onPressed: () async {
              final verses = await widget.repository.verses(widget.book, widget.chapter);
              if (!mounted) return;
              Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => BibleAudioPage(book: widget.book, chapter: widget.chapter, verses: verses, repository: widget.repository),
              ));
            },
            icon: const Icon(Icons.headphones_rounded),
          ),
          IconButton(
            tooltip: _chapterCompleted ? 'Mark chapter unread' : 'Mark chapter as read',
            onPressed: _toggleChapterProgress,
            icon: Icon(_chapterCompleted ? Icons.check_circle_rounded : Icons.check_circle_outline_rounded),
          ),
        ],
      ),
      bottomNavigationBar: !_selectionMode && _selectedVerseNumbers.isEmpty
          ? null
          : SafeArea(
              child: Material(
                elevation: 12,
                color: Theme.of(context).colorScheme.surface,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Exit verse selection',
                        onPressed: () {
                          setState(() {
                            _selectionMode = false;
                            _selectedVerseNumbers.clear();
                          });
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
                      Expanded(
                        child: Text(
                          _selectedVerseNumbers.isEmpty
                              ? 'Tap verses to select'
                              : '${_selectedVerseNumbers.length} selected',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                      IconButton(
                        tooltip: 'Copy selected verses',
                        onPressed: _copySelectedVerses,
                        icon: const Icon(Icons.copy_rounded),
                      ),
                      IconButton(
                        tooltip: 'Bookmark selected verses',
                        onPressed: _bookmarkSelectedVerses,
                        icon: const Icon(Icons.bookmark_add_rounded),
                      ),
                      IconButton(
                        tooltip: 'Highlight selected verses',
                        onPressed: _showBulkHighlightPicker,
                        icon: const Icon(Icons.format_color_fill_rounded),
                      ),
                    ],
                  ),
                ),
              ),
            ),
      body: FutureBuilder<List<BibleVerse>>(
        future: _versesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Bible data is not ready: ${snapshot.error}'));
          }
          final verses = snapshot.data ?? const <BibleVerse>[];
          _visibleVerses = verses;
          if (!_initialVerseJumpDone && widget.initialVerse != null && verses.isNotEmpty) {
            _initialVerseJumpDone = true;
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (!_readerScrollController.hasClients) return;
              final fraction = ((widget.initialVerse! - 1) / verses.length).clamp(0.0, 1.0);
              _readerScrollController.jumpTo(_readerScrollController.position.maxScrollExtent * fraction);
            });
          }
          final isDarkMode = Theme.of(context).brightness == Brightness.dark;
          final baseStyle = DefaultTextStyle.of(context).style.copyWith(
            fontFamily: 'serif',
            fontSize: 19,
            height: 1.75,
            color: isDarkMode ? Colors.white : const Color(0xFF252525),
          );
          final spans = <InlineSpan>[];
          for (final verse in verses) {
            final key = _key(verse.number);
            final highlight = _highlights[key];
            final selected = _selectedVerseNumbers.contains(verse.number);
            final selectionColor = selected
                ? Theme.of(context).colorScheme.primary.withValues(alpha: .24)
                : highlight == null ? null : Color(highlight).withValues(alpha: .42);
            spans.add(
              WidgetSpan(
                alignment: PlaceholderAlignment.baseline,
                baseline: TextBaseline.alphabetic,
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () {
                    if (_selectionMode) {
                      _toggleVerseSelection(verse);
                    } else {
                      _showVerseActions(verse);
                    }
                  },
                  onLongPress: () => _toggleVerseSelection(verse, begin: true),
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${verse.number} ',
                          style: TextStyle(
                            color: Colors.black,
                            fontWeight: FontWeight.w900,
                            backgroundColor: isDarkMode
                                ? const Color(0xFFE8E8E8)
                                : selectionColor,
                          ),
                        ),
                        TextSpan(
                          text: '${verse.text} ',
                          style: TextStyle(
                            color: baseStyle.color,
                            backgroundColor: selectionColor,
                          ),
                        ),
                      ],
                    ),
                    style: baseStyle,
                  ),
                ),
              ),
            );
          }
          return ListView(
            controller: _readerScrollController,
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 36),
            children: [
              RichText(
                text: TextSpan(style: baseStyle, children: spans),
              ),
              const SizedBox(height: 18),
              Text(
                'Tap a verse for its options. Press and hold a verse to begin selecting several verses.',
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
              ),
            ],
          );
        },
      ),
    );
  }
}class BibleSearchDelegate extends SearchDelegate<String?> {
  BibleSearchDelegate(this.repository);

  final BibleRepository repository;

  @override
  List<Widget>? buildActions(BuildContext context) => [
        if (query.isNotEmpty)
          IconButton(
            onPressed: () => query = '',
            icon: const Icon(Icons.clear_rounded),
          ),
      ];

  @override
  Widget? buildLeading(BuildContext context) => IconButton(
        onPressed: () => close(context, null),
        icon: const Icon(Icons.arrow_back_rounded),
      );

  @override
  Widget buildResults(BuildContext context) {
    return FutureBuilder<List<Map<String, Object?>>>(
      future: repository.search(query.trim()),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final results = snapshot.data ?? const [];
        if (results.isEmpty) {
          return const Center(child: Text('No matching verses found.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(12),
          itemCount: results.length,
          itemBuilder: (context, index) {
            final row = results[index];
            return Card(
              child: ListTile(
                onTap: () {
                  final book = row['book']?.toString() ?? '';
                  final chapter = int.tryParse(row['chapter']?.toString() ?? '') ?? 1;
                  if (book.isEmpty) return;
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => BibleChapterPage(
                      repository: repository,
                      book: book,
                      chapter: chapter,
                    ),
                  ));
                },
                title: Text(
                  '${row['book']} ${row['chapter']}:${row['verse']}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(row['text']?.toString() ?? ''),
                trailing: IconButton(
                  tooltip: 'Copy verse',
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () async {
                    final reference = "${row['book']} ${row['chapter']}:${row['verse']}";
                    await Clipboard.setData(ClipboardData(text: "$reference — ${row['text'] ?? ''}"));
                    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$reference copied.')));
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget buildSuggestions(BuildContext context) {
    return const Center(
      child: Text('Search words or phrases in the Bible.'),
    );
  }
}
