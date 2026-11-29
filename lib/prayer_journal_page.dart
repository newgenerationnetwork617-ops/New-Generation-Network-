import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Private, on-device prayer journal. Entries are never sent to Supabase.
class PrayerJournalPage extends StatefulWidget {
  const PrayerJournalPage({super.key});

  @override
  State<PrayerJournalPage> createState() => _PrayerJournalPageState();
}

class _PrayerJournalPageState extends State<PrayerJournalPage> {
  static const _storageKey = 'ngn_private_prayer_journal_v1';
  List<_PrayerEntry> _entries = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    final entries = <_PrayerEntry>[];
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw) as List<dynamic>;
        for (final item in decoded) {
          if (item is Map) {
            entries.add(_PrayerEntry.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      } catch (error) {
        debugPrint('Prayer journal data could not be read: $error');
      }
    }
    entries.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    if (!mounted) return;
    setState(() {
      _entries = entries;
      _loading = false;
    });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _storageKey,
      jsonEncode(_entries.map((entry) => entry.toJson()).toList()),
    );
  }

  Future<void> _edit([_PrayerEntry? existing]) async {
    final title = TextEditingController(text: existing?.title ?? '');
    final body = TextEditingController(text: existing?.body ?? '');
    var category = existing?.category ?? 'Personal';
    final result = await showDialog<_PrayerEntry>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(existing == null ? 'New prayer entry' : 'Edit prayer entry'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: title,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Title',
                    hintText: 'What would you like to pray about?',
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: category,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: const ['Personal', 'Family', 'Friends', 'Church', 'Gratitude', 'Other']
                      .map((item) => DropdownMenuItem(value: item, child: Text(item)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) setDialogState(() => category = value);
                  },
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: body,
                  minLines: 5,
                  maxLines: 9,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Prayer notes',
                    hintText: 'Write your prayer or reflection...',
                    alignLabelWithHint: true,
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (title.text.trim().isEmpty && body.text.trim().isEmpty) return;
                final now = DateTime.now();
                Navigator.pop(
                  dialogContext,
                  _PrayerEntry(
                    id: existing?.id ?? now.microsecondsSinceEpoch.toString(),
                    title: title.text.trim().isEmpty ? 'Prayer entry' : title.text.trim(),
                    body: body.text.trim(),
                    category: category,
                    createdAt: existing?.createdAt ?? now,
                    updatedAt: now,
                    answeredAt: existing?.answeredAt,
                  ),
                );
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    title.dispose();
    body.dispose();
    if (result == null) return;
    setState(() {
      final index = _entries.indexWhere((entry) => entry.id == result.id);
      if (index == -1) {
        _entries.insert(0, result);
      } else {
        _entries[index] = result;
      }
      _entries.sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    });
    await _save();
  }

  Future<void> _toggleAnswered(_PrayerEntry entry) async {
    final updated = entry.copyWith(
      answeredAt: entry.answeredAt == null ? DateTime.now() : null,
      clearAnsweredAt: entry.answeredAt != null,
      updatedAt: DateTime.now(),
    );
    setState(() {
      _entries = _entries.map((item) => item.id == entry.id ? updated : item).toList()
        ..sort((a, b) => b.updatedAt.compareTo(a.updatedAt));
    });
    await _save();
  }

  Future<void> _delete(_PrayerEntry entry) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete this entry?'),
        content: const Text('This permanently removes the entry from this phone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    setState(() => _entries.removeWhere((item) => item.id == entry.id));
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    final answered = _entries.where((entry) => entry.answeredAt != null).length;
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Prayer Journal'),
        actions: [
          IconButton(
            tooltip: 'Privacy information',
            icon: const Icon(Icons.lock_outline_rounded),
            onPressed: () => showDialog<void>(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Your journal is private'),
                content: const Text(
                  'Prayer entries are saved locally on this device. They are not uploaded to the ministry, administrators, or community chat.',
                ),
                actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close'))],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _edit(),
        icon: const Icon(Icons.add_rounded),
        label: const Text('New prayer'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _entries.isEmpty
              ? const Center(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.menu_book_rounded, size: 48, color: Color(0xFFE0AD25)),
                        SizedBox(height: 14),
                        Text('A quiet place for your prayers', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                        SizedBox(height: 8),
                        Text('Write a prayer, keep a personal reflection, and mark it answered when you wish. Your entries stay on this phone.', textAlign: TextAlign.center),
                      ],
                    ),
                  ),
                )
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                  children: [
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          children: [
                            const Icon(Icons.favorite_outline_rounded, color: Color(0xFFE0AD25), size: 28),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const Text('Your prayer journey', style: TextStyle(fontWeight: FontWeight.w800)),
                                  Text('${_entries.length} entries • $answered marked answered'),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    ..._entries.map((entry) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          backgroundColor: entry.answeredAt == null ? const Color(0x1FE0AD25) : const Color(0x1F2E7D32),
                          child: Icon(entry.answeredAt == null ? Icons.volunteer_activism_rounded : Icons.check_circle_rounded,
                            color: entry.answeredAt == null ? const Color(0xFFE0AD25) : Colors.green),
                        ),
                        title: Text(entry.title, style: const TextStyle(fontWeight: FontWeight.w800)),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 5),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${entry.category} • ${_date(entry.updatedAt)}'),
                              if (entry.body.isNotEmpty) ...[
                                const SizedBox(height: 5),
                                Text(entry.body, maxLines: 3, overflow: TextOverflow.ellipsis),
                              ],
                              if (entry.answeredAt != null)
                                const Padding(
                                  padding: EdgeInsets.only(top: 5),
                                  child: Text('Marked answered', style: TextStyle(color: Colors.green, fontWeight: FontWeight.w700)),
                                ),
                            ],
                          ),
                        ),
                        isThreeLine: entry.body.isNotEmpty,
                        onTap: () => _edit(entry),
                        trailing: PopupMenuButton<String>(
                          onSelected: (value) {
                            if (value == 'answered') _toggleAnswered(entry);
                            if (value == 'edit') _edit(entry);
                            if (value == 'delete') _delete(entry);
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(value: 'answered', child: Text(entry.answeredAt == null ? 'Mark answered' : 'Mark unanswered')),
                            const PopupMenuItem(value: 'edit', child: Text('Edit')),
                            const PopupMenuItem(value: 'delete', child: Text('Delete')),
                          ],
                        ),
                      ),
                    )),
                  ],
                ),
    );
  }

  String _date(DateTime value) => '${value.day.toString().padLeft(2, '0')}/${value.month.toString().padLeft(2, '0')}/${value.year}';
}

class _PrayerEntry {
  const _PrayerEntry({
    required this.id,
    required this.title,
    required this.body,
    required this.category,
    required this.createdAt,
    required this.updatedAt,
    this.answeredAt,
  });

  final String id;
  final String title;
  final String body;
  final String category;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? answeredAt;

  factory _PrayerEntry.fromJson(Map<String, dynamic> json) => _PrayerEntry(
    id: json['id']?.toString() ?? '',
    title: json['title']?.toString() ?? 'Prayer entry',
    body: json['body']?.toString() ?? '',
    category: json['category']?.toString() ?? 'Personal',
    createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    updatedAt: DateTime.tryParse(json['updatedAt']?.toString() ?? '') ?? DateTime.now(),
    answeredAt: DateTime.tryParse(json['answeredAt']?.toString() ?? ''),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'body': body,
    'category': category,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
    'answeredAt': answeredAt?.toIso8601String(),
  };

  _PrayerEntry copyWith({
    DateTime? answeredAt,
    bool clearAnsweredAt = false,
    DateTime? updatedAt,
  }) => _PrayerEntry(
    id: id,
    title: title,
    body: body,
    category: category,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
    answeredAt: clearAnsweredAt ? null : (answeredAt ?? this.answeredAt),
  );
}
