import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'bible_repository.dart';
import 'bible_audio_page.dart';
import 'bible_saved_page.dart';
import 'bible_reading_plans_page.dart';
import 'prayer_journal_page.dart';
import 'bible_cross_references_page.dart';
import 'bible_study_library_page.dart';
import 'home_screen_widget_service.dart';
import 'hymn_library_page.dart';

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
        actions: [
          IconButton(
            tooltip: 'Saved Bible',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const BibleSavedPage())),
            icon: const Icon(Icons.bookmarks_rounded),
          ),
          IconButton(
            tooltip: 'My Prayer Journal',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const PrayerJournalPage())),
            icon: const Icon(Icons.volunteer_activism_rounded),
          ),
          IconButton(
            tooltip: 'Search Bible',
            onPressed: () => showSearch(context: context, delegate: BibleSearchDelegate(repository)),
            icon: const Icon(Icons.search_rounded),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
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
                Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFF173D70),
                      child: Icon(Icons.calendar_month_rounded, color: Color(0xFFE0AD25)),
                    ),
                    title: const Text('Bible Reading Plans'),
                    subtitle: const Text('Guided plans, personal plans and reading history'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const BibleReadingPlansPage()),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const CircleAvatar(backgroundColor: Color(0xFF173D70), child: Icon(Icons.music_note_rounded, color: Color(0xFFE0AD25))),
                    title: const Text('Hymn Library'),
                    subtitle: const Text('Offline classic hymns, collections and saved favourites'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HymnLibraryPage())),
                  ),
                ),
                const SizedBox(height: 8),
                Card(
                  child: ListTile(
                    leading: const CircleAvatar(backgroundColor: Color(0xFF173D70), child: Icon(Icons.library_books_rounded, color: Color(0xFFE0AD25))),
                    title: const Text('Bible Study Library'),
                    subtitle: const Text('Ministry studies, explanations and practical application'),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const BibleStudyLibraryPage())),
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
  });

  final BibleRepository repository;
  final String book;
  final int chapter;

  @override
  State<BibleChapterPage> createState() => _BibleChapterPageState();
}

class _BibleChapterPageState extends State<BibleChapterPage> {
  Set<String> _bookmarks = <String>{};
  bool _chapterCompleted = false;
  Map<String, int> _highlights = {};

  String get _chapterKey => '${widget.book}|${widget.chapter}';
  String _key(int verse) => '${widget.book}|${widget.chapter}|$verse';

  @override
  void initState() {
    super.initState();
    _loadBookmarks();
    _loadChapterProgress();
    _loadHighlights();
  }

  Future<void> _loadHighlights() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('bible_verse_highlights_v1');
    if (!mounted || raw == null) return;
    try {
      final decoded = (jsonDecode(raw) as Map).map((key, value) => MapEntry(key.toString(), (value as num).toInt()));
      setState(() => _highlights = decoded);
    } catch (_) {}
  }

  Future<void> _setHighlight(BibleVerse verse, int colorValue) async {
    final key = _key(verse.number);
    if (colorValue == 0) { _highlights.remove(key); } else { _highlights[key] = colorValue; }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('bible_verse_highlights_v1', jsonEncode(_highlights));
    if (mounted) setState(() {});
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.book} ${widget.chapter}'),
        actions: [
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
      body: FutureBuilder<List<BibleVerse>>(
        future: widget.repository.verses(widget.book, widget.chapter),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Bible data is not ready: ${snapshot.error}'),
            );
          }

          final verses = snapshot.data ?? const [];
          return ListView.builder(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 30),
            itemCount: verses.length,
            itemBuilder: (context, index) {
              final verse = verses[index];
              final bookmarked = _bookmarks.contains(_key(verse.number));
              final highlight = _highlights[_key(verse.number)];
              return Card(
                color: highlight == null ? null : Color(highlight).withValues(alpha: 0.20),
                margin: const EdgeInsets.only(bottom: 10),
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: RichText(
                          text: TextSpan(
                            style: DefaultTextStyle.of(context).style.copyWith(
                                  fontSize: 17,
                                  height: 1.6,
                                ),
                            children: [
                              TextSpan(
                                text: '${verse.number} ',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFFE0AD25),
                                ),
                              ),
                              TextSpan(text: verse.text),
                            ],
                          ),
                        ),
                      ),
                      PopupMenuButton<String>(
                        tooltip: 'Verse options',
                        onSelected: (value) {
                          if (value == 'bookmark') _toggleBookmark(verse);
                          if (value == 'note') _editNote(verse);
                          if (value == 'copy') _copyVerse(verse);
                          if (value == 'crossReferences') {
                            Navigator.of(context).push(MaterialPageRoute(
                              builder: (_) => BibleCrossReferencesPage(
                                repository: widget.repository,
                                book: widget.book,
                                chapter: widget.chapter,
                                verse: verse.number,
                              ),
                            ));
                          }
                          if (value == 'yellow') _setHighlight(verse, 0xFFFFD54F);
                          if (value == 'green') _setHighlight(verse, 0xFFA5D6A7);
                          if (value == 'blue') _setHighlight(verse, 0xFF90CAF9);
                          if (value == 'clearHighlight') _setHighlight(verse, 0);
                        },
                        itemBuilder: (_) => [
                          const PopupMenuItem(
                            value: 'copy',
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.copy_rounded),
                              title: Text('Copy verse'),
                            ),
                          ),
                          PopupMenuItem(
                            value: 'bookmark',
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(bookmarked ? Icons.bookmark_remove_rounded : Icons.bookmark_add_rounded),
                              title: Text(bookmarked ? 'Remove bookmark' : 'Bookmark verse'),
                            ),
                          ),
                          const PopupMenuItem(value: 'yellow', child: Text('Highlight yellow')),
                          const PopupMenuItem(value: 'green', child: Text('Highlight green')),
                          const PopupMenuItem(value: 'blue', child: Text('Highlight blue')),
                          if (highlight != null) const PopupMenuItem(value: 'clearHighlight', child: Text('Remove highlight')),
                          const PopupMenuItem(
                            value: 'crossReferences',
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.account_tree_rounded),
                              title: Text('Explore cross-references'),
                            ),
                          ),
                          const PopupMenuItem(
                            value: 'note',
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: Icon(Icons.edit_note_rounded),
                              title: Text('Write a note'),
                            ),
                          ),
                        ],
                      ),
                    ],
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

class BibleSearchDelegate extends SearchDelegate<String?> {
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
