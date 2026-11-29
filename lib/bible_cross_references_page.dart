import 'package:flutter/material.dart';
import 'bible_repository.dart';

class BibleCrossReferencesPage extends StatelessWidget {
  const BibleCrossReferencesPage({
    super.key,
    required this.repository,
    required this.book,
    required this.chapter,
    required this.verse,
  });

  final BibleRepository repository;
  final String book;
  final int chapter;
  final int verse;

  static const Map<String, List<String>> _references = {
    'John 3:16': ['Romans 5:8', '1 John 4:9-10', 'Ephesians 2:4-5', 'Romans 8:32'],
    'Romans 8:28': ['Genesis 50:20', 'Ephesians 1:11', 'James 1:2-4', '1 Peter 1:6-7'],
    'Psalm 23:1': ['John 10:11', 'John 10:14', 'Philippians 4:19', 'Hebrews 13:20'],
    'Proverbs 3:5': ['Psalm 37:5', 'Jeremiah 17:7-8', 'Isaiah 26:3-4', 'James 1:5'],
    'Matthew 6:33': ['Luke 12:31', 'Colossians 3:1-2', 'Psalm 37:4', 'Romans 14:17'],
    'Philippians 4:6': ['Matthew 6:25-34', '1 Peter 5:7', 'Psalm 55:22', 'John 14:27'],
    'Isaiah 40:31': ['Psalm 27:14', 'Psalm 31:24', '2 Corinthians 4:16', 'Hebrews 12:1-2'],
    '2 Timothy 3:16': ['2 Peter 1:20-21', 'Psalm 119:105', 'Hebrews 4:12', 'Romans 15:4'],
    'Ephesians 2:8': ['Romans 3:23-24', 'Romans 5:1', 'Titus 3:5-7', 'Galatians 2:16'],
    'Matthew 5:16': ['1 Peter 2:12', 'Philippians 2:15', 'Ephesians 5:8-9', 'John 15:8'],
  };

  String get _currentReference => '$book $chapter:$verse';

  @override
  Widget build(BuildContext context) {
    final related = _references[_currentReference] ?? const <String>[];
    return Scaffold(
      appBar: AppBar(title: const Text('Cross-references')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(_currentReference, style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 6),
                  const Text('Explore related passages from the Bible. These references are available from the locally stored WEB text.'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (related.isEmpty)
            const Padding(
              padding: EdgeInsets.all(20),
              child: Text('A curated cross-reference set is not yet available for this verse. You can still use Bible Search to find related words and passages.'),
            ),
          for (final reference in related)
            _CrossReferenceTile(repository: repository, reference: reference),
        ],
      ),
    );
  }
}

class _CrossReferenceTile extends StatelessWidget {
  const _CrossReferenceTile({required this.repository, required this.reference});
  final BibleRepository repository;
  final String reference;

  static final RegExp _pattern = RegExp(r'^(.+?)\s+(\d+):(\d+)(?:-(\d+))?$');

  @override
  Widget build(BuildContext context) {
    final match = _pattern.firstMatch(reference);
    if (match == null) return ListTile(title: Text(reference), subtitle: const Text('Reference format not recognized'));
    final book = match.group(1)!;
    final chapter = int.parse(match.group(2)!);
    final start = int.parse(match.group(3)!);
    final end = int.parse(match.group(4) ?? match.group(3)!);
    return FutureBuilder<List<BibleVerse>>(
      future: repository.verses(book, chapter),
      builder: (context, snapshot) {
        if (snapshot.hasError) return ListTile(title: Text(reference), subtitle: const Text('Passage could not be loaded from the offline Bible'));
        if (!snapshot.hasData) return ListTile(title: Text(reference), subtitle: const LinearProgressIndicator());
        final selected = snapshot.data!.where((v) => v.number >= start && v.number <= end).toList();
        return Card(
          margin: const EdgeInsets.only(bottom: 8),
          child: ExpansionTile(
            title: Text(reference, style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(selected.isEmpty ? 'No matching verse in local text' : selected.map((v) => v.text).join(' '), maxLines: 3, overflow: TextOverflow.ellipsis),
            children: [
              if (selected.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  child: Text(selected.map((v) => '${v.number}. ${v.text}').join('\n\n')),
                ),
            ],
          ),
        );
      },
    );
  }
}
