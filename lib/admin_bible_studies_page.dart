import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AdminBibleStudiesPage extends StatefulWidget {
  const AdminBibleStudiesPage({super.key});

  @override
  State<AdminBibleStudiesPage> createState() => _AdminBibleStudiesPageState();
}

class _AdminBibleStudiesPageState extends State<AdminBibleStudiesPage> {
  final _client = Supabase.instance.client;
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _studies = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() { _loading = true; _error = null; });
    try {
      final rows = await _client.from('bible_studies').select().order('updated_at', ascending: false);
      if (mounted) setState(() { _studies = List<Map<String, dynamic>>.from(rows); _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _error = e.toString(); _loading = false; });
    }
  }

  Future<void> _edit([Map<String, dynamic>? study]) async {
    final title = TextEditingController(text: study?['title']?.toString() ?? '');
    final summary = TextEditingController(text: study?['summary']?.toString() ?? '');
    final scripture = TextEditingController(text: study?['scripture_reference']?.toString() ?? '');
    final contextText = TextEditingController(text: study?['historical_context']?.toString() ?? '');
    final explanation = TextEditingController(text: study?['verse_explanation']?.toString() ?? '');
    final crossRefs = TextEditingController(text: (study?['cross_references'] as List? ?? []).join('\n'));
    final application = TextEditingController(text: study?['practical_application']?.toString() ?? '');
    final questions = TextEditingController(text: (study?['reflection_questions'] as List? ?? []).join('\n'));
    final author = TextEditingController(text: study?['author_name']?.toString() ?? 'NGN Bible Study Team');
    var status = study?['status']?.toString() ?? 'draft';
    DateTime? publishAt = DateTime.tryParse(study?['publish_at']?.toString() ?? '')?.toLocal();

    final saved = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          title: Text(study == null ? 'Create Bible study' : 'Edit Bible study'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _field(title, 'Study title'),
                  _field(summary, 'Short overview', lines: 3),
                  _field(scripture, 'Main Scripture reference'),
                  _field(contextText, 'Historical and biblical context', lines: 4),
                  _field(explanation, 'Verse-by-verse explanation', lines: 5),
                  _field(crossRefs, 'Cross-references (one per line)', lines: 3),
                  _field(application, 'Practical application', lines: 4),
                  _field(questions, 'Reflection questions (one per line)', lines: 3),
                  _field(author, 'Author / editor'),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<String>(
                    value: status,
                    decoration: const InputDecoration(labelText: 'Editorial status'),
                    items: const [
                      DropdownMenuItem(value: 'draft', child: Text('Draft')),
                      DropdownMenuItem(value: 'review', child: Text('Needs review')),
                      DropdownMenuItem(value: 'published', child: Text('Publish now')),
                      DropdownMenuItem(value: 'scheduled', child: Text('Schedule')),
                    ],
                    onChanged: (value) => refresh(() => status = value ?? 'draft'),
                  ),
                  if (status == 'scheduled') ...[
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate: publishAt ?? DateTime.now().add(const Duration(days: 1)),
                          firstDate: DateTime.now(),
                          lastDate: DateTime.now().add(const Duration(days: 3650)),
                        );
                        if (date == null || !context.mounted) return;
                        final time = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(publishAt ?? DateTime.now()));
                        if (time != null) refresh(() => publishAt = DateTime(date.year, date.month, date.day, time.hour, time.minute));
                      },
                      icon: const Icon(Icons.schedule_rounded),
                      label: Text(publishAt == null ? 'Choose publication date and time' : publishAt!.toString().substring(0, 16)),
                    ),
                  ],
                ],
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Cancel')),
            FilledButton(
              onPressed: () async {
                if (title.text.trim().length < 3) return;
                if (status == 'scheduled' && publishAt == null) return;
                final refs = crossRefs.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                final qs = questions.text.split('\n').map((e) => e.trim()).where((e) => e.isNotEmpty).toList();
                final payload = {
                  'title': title.text.trim(),
                  'summary': summary.text.trim(),
                  'scripture_reference': scripture.text.trim(),
                  'historical_context': contextText.text.trim(),
                  'verse_explanation': explanation.text.trim(),
                  'cross_references': refs,
                  'practical_application': application.text.trim(),
                  'reflection_questions': qs,
                  'author_name': author.text.trim().isEmpty ? 'NGN Bible Study Team' : author.text.trim(),
                  'status': status,
                  'publish_at': status == 'published' ? DateTime.now().toUtc().toIso8601String() : (status == 'scheduled' ? publishAt!.toUtc().toIso8601String() : null),
                  'updated_at': DateTime.now().toUtc().toIso8601String(),
                };
                try {
                  if (study == null) {
                    await _client.from('bible_studies').insert(payload);
                  } else {
                    await _client.from('bible_studies').update(payload).eq('id', study['id']);
                  }
                  if (dialogContext.mounted) Navigator.pop(dialogContext, true);
                } catch (e) {
                  if (dialogContext.mounted) ScaffoldMessenger.of(dialogContext).showSnackBar(SnackBar(content: Text('Could not save study: $e')));
                }
              },
              child: const Text('Save study'),
            ),
          ],
        ),
      ),
    );
    for (final controller in [title, summary, scripture, contextText, explanation, crossRefs, application, questions, author]) {
      controller.dispose();
    }
    if (saved == true) _load();
  }

  Widget _field(TextEditingController controller, String label, {int lines = 1}) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: TextField(
      controller: controller,
      minLines: lines,
      maxLines: lines == 1 ? 2 : lines,
      decoration: InputDecoration(labelText: label, border: const OutlineInputBorder(), alignLabelWithHint: lines > 1),
    ),
  );

  Future<void> _delete(Map<String, dynamic> study) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this study?'),
        content: Text('“${study['title']}” will be permanently removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _client.from('bible_studies').delete().eq('id', study['id']);
      _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Could not delete: $e')));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Bible Study Library'),
      actions: [IconButton(onPressed: _load, icon: const Icon(Icons.refresh_rounded))],
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _edit(),
      icon: const Icon(Icons.add_rounded),
      label: const Text('New study'),
    ),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : _error != null
        ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text('Could not load studies: $_error')))
        : _studies.isEmpty
          ? const Center(child: Text('No studies yet. Create your first ministry-authored study.'))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _studies.length,
              itemBuilder: (context, index) {
                final study = _studies[index];
                final status = study['status']?.toString() ?? 'draft';
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: const Icon(Icons.menu_book_rounded),
                    title: Text(study['title']?.toString() ?? ''),
                    subtitle: Text('${study['scripture_reference'] ?? ''} • ${status.toUpperCase()}'),
                    isThreeLine: true,
                    trailing: PopupMenuButton<String>(
                      onSelected: (value) {
                        if (value == 'edit') _edit(study);
                        if (value == 'delete') _delete(study);
                      },
                      itemBuilder: (_) => const [
                        PopupMenuItem(value: 'edit', child: Text('Edit')),
                        PopupMenuItem(value: 'delete', child: Text('Delete')),
                      ],
                    ),
                    onTap: () => _edit(study),
                  ),
                );
              },
            ),
  );
}
