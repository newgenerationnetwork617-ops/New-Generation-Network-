import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Offline reading plans. Completion is recorded only after the reader checks
/// a reading item; opening a chapter never marks it complete.
class BibleReadingPlansPage extends StatefulWidget {
  const BibleReadingPlansPage({super.key});

  @override
  State<BibleReadingPlansPage> createState() => _BibleReadingPlansPageState();
}

class _BibleReadingPlansPageState extends State<BibleReadingPlansPage> {
  static const _storageKey = 'ngn_bible_reading_plans_v1';
  bool _loading = true;
  List<Map<String, dynamic>> _plans = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  List<Map<String, dynamic>> _guidedPlans() {
    final now = DateTime.now().toIso8601String();
    Map<String, dynamic> plan(String id, String title, List<String> readings) => {
      'id': id,
      'title': title,
      'guided': true,
      'createdAt': now,
      'items': readings.map((reference) => {
        'reference': reference,
        'completedAt': null,
      }).toList(),
    };
    return [
      plan('guided-john-7-days', 'Seven Days in the Gospel of John',
        List.generate(7, (index) => 'John ${index + 1}')),
      plan('guided-psalms-7-days', 'Seven Days of Comfort in Psalms',
        ['Psalm 23', 'Psalm 27', 'Psalm 34', 'Psalm 46', 'Psalm 91', 'Psalm 121', 'Psalm 139']),
      plan('guided-faith-7-days', 'Seven Days of Growing in Faith',
        ['Hebrews 11', 'Romans 4', 'James 1', 'Matthew 6', 'Ephesians 2', '1 Peter 1', 'Romans 8']),
    ];
  }

  List<String> _expandVerseRange(String reference) {
    final match = RegExp(r'^(.+?)\s+(\d+):(\d+)-(\d+)$').firstMatch(reference);
    if (match == null) return [reference];
    final book = match.group(1)!;
    final chapter = int.parse(match.group(2)!);
    final first = int.parse(match.group(3)!);
    final last = int.parse(match.group(4)!);
    if (last < first || last - first > 99) return [reference];
    return List.generate(
      last - first + 1,
      (index) => book + ' ' + chapter.toString() + ':' + (first + index).toString(),
    );
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    List<Map<String, dynamic>> plans;
    if (raw == null) {
      plans = _guidedPlans();
      await prefs.setString(_storageKey, jsonEncode(plans));
    } else {
      try {
        plans = (jsonDecode(raw) as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        var changed = false;
        for (final guided in _guidedPlans().reversed) {
          if (!plans.any((p) => p['id'] == guided['id'])) {
            plans.insert(0, guided);
            changed = true;
          }
        }
        if (changed) await prefs.setString(_storageKey, jsonEncode(plans));
      } catch (_) {
        plans = _guidedPlans();
        await prefs.setString(_storageKey, jsonEncode(plans));
      }
    }
    if (mounted) setState(() { _plans = plans; _loading = false; });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_plans));
  }

  int _done(Map<String, dynamic> plan) =>
      (plan['items'] as List).where((item) => item['completedAt'] != null).length;

  Future<void> _toggleItem(int planIndex, int itemIndex, bool done) async {
    final items = List<Map<String, dynamic>>.from(
      (_plans[planIndex]['items'] as List).map((e) => Map<String, dynamic>.from(e as Map)),
    );
    items[itemIndex]['completedAt'] = done ? DateTime.now().toIso8601String() : null;
    _plans[planIndex]['items'] = items;
    setState(() {});
    await _save();
  }

  Future<void> _createPlan() async {
    final titleController = TextEditingController();
    final readingsController = TextEditingController();
    final created = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create a reading plan'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Plan title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: readingsController,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Reading references',
                  hintText: 'Genesis 1\nJohn 3:1-16\nRomans 8',
                  helperText: 'Enter one chapter or verse range per line. Verse ranges become individual checkable verses.',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final title = titleController.text.trim();
              final readings = readingsController.text
                  .split(RegExp(r'[\n,;]+'))
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              if (title.isNotEmpty && readings.isNotEmpty) {
                Navigator.pop(context, {'title': title, 'readings': readings.join('\n')});
              }
            },
            child: const Text('Create plan'),
          ),
        ],
      ),
    );
    titleController.dispose();
    readingsController.dispose();
    if (created == null) return;
    final readings = created['readings']!.split('\n');
    _plans.add({
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'title': created['title'],
      'guided': false,
      'createdAt': DateTime.now().toIso8601String(),
      'items': readings.map((reference) => {
            'reference': reference,
            'completedAt': null,
          }).toList(),
    });
    setState(() {});
    await _save();
  }

  Future<void> _deletePlan(int index) async {
    if (_plans[index]['guided'] == true) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this plan?'),
        content: const Text('Its reading checklist and completion history will be removed from this phone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    _plans.removeAt(index);
    setState(() {});
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bible Reading Plans'),
        actions: [
          IconButton(
            tooltip: 'Create personal plan',
            onPressed: _createPlan,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Choose a guided plan or create your own. Mark each chapter or verse range complete only after you have read it. Your plans and history stay on this phone.',
                    ),
                  ),
                ),
                for (var i = 0; i < _plans.length; i++) ...[
                  const SizedBox(height: 12),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      initiallyExpanded: i == 0,
                      title: Text(
                        _plans[i]['title']?.toString() ?? 'Reading plan',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${_done(_plans[i])} of ${(_plans[i]['items'] as List).length} readings completed',
                      ),
                      trailing: _plans[i]['guided'] == true
                          ? const Icon(Icons.auto_awesome_rounded)
                          : PopupMenuButton<String>(
                              onSelected: (value) { if (value == 'delete') _deletePlan(i); },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'delete', child: Text('Delete plan')),
                              ],
                            ),
                      children: [
                        for (var j = 0; j < (_plans[i]['items'] as List).length; j++)
                          CheckboxListTile(
                            value: (_plans[i]['items'][j]['completedAt']) != null,
                            onChanged: (value) => _toggleItem(i, j, value ?? false),
                            title: Text(_plans[i]['items'][j]['reference']?.toString() ?? ''),
                            subtitle: _plans[i]['items'][j]['completedAt'] == null
                                ? const Text('Not marked complete')
                                : Text('Completed ${DateTime.parse(_plans[i]['items'][j]['completedAt'] as String).toLocal().toString().substring(0, 16)}'),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                const Text('Reading history', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ..._history(),
              ],
            ),
    );
  }

  List<Widget> _history() {
    final entries = <Map<String, String>>[];
    for (final plan in _plans) {
      for (final item in plan['items'] as List) {
        final completedAt = item['completedAt'];
        if (completedAt is String) {
          entries.add({
            'reference': item['reference'].toString(),
            'plan': plan['title'].toString(),
            'date': completedAt,
          });
        }
      }
    }
    entries.sort((a, b) => b['date']!.compareTo(a['date']!));
    if (entries.isEmpty) {
      return [const Text('Completed readings will appear here.')];
    }
    return entries.take(30).map((entry) => ListTile(
          dense: true,
          leading: const Icon(Icons.check_circle_outline_rounded),
          title: Text(entry['reference']!),
          subtitle: Text('${entry['plan']} • ${DateTime.parse(entry['date']!).toLocal().toString().substring(0, 16)}'),
        )).toList();
  }
}
).firstMatch(reference);
    if (match == null) return [reference];
    final book = match.group(1)!;
    final chapter = int.parse(match.group(2)!);
    final first = int.parse(match.group(3)!);
    final last = int.parse(match.group(4)!);
    if (last < first || last - first > 99) return [reference];
    return List.generate(last - first + 1, (index) => '$book $chapter:${first + index}');
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    List<Map<String, dynamic>> plans;
    if (raw == null) {
      plans = _guidedPlan();
      await prefs.setString(_storageKey, jsonEncode(plans));
    } else {
      try {
        plans = (jsonDecode(raw) as List)
            .map((item) => Map<String, dynamic>.from(item as Map))
            .toList();
        if (!plans.any((p) => p['id'] == _guidedId)) {
          plans.insert(0, _guidedPlan().first);
          await prefs.setString(_storageKey, jsonEncode(plans));
        }
      } catch (_) {
        plans = _guidedPlan();
        await prefs.setString(_storageKey, jsonEncode(plans));
      }
    }
    if (mounted) setState(() { _plans = plans; _loading = false; });
  }

  Future<void> _save() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_storageKey, jsonEncode(_plans));
  }

  int _done(Map<String, dynamic> plan) =>
      (plan['items'] as List).where((item) => item['completedAt'] != null).length;

  Future<void> _toggleItem(int planIndex, int itemIndex, bool done) async {
    final items = List<Map<String, dynamic>>.from(
      (_plans[planIndex]['items'] as List).map((e) => Map<String, dynamic>.from(e as Map)),
    );
    items[itemIndex]['completedAt'] = done ? DateTime.now().toIso8601String() : null;
    _plans[planIndex]['items'] = items;
    setState(() {});
    await _save();
  }

  Future<void> _createPlan() async {
    final titleController = TextEditingController();
    final readingsController = TextEditingController();
    final created = await showDialog<Map<String, String>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Create a reading plan'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Plan title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: readingsController,
                minLines: 3,
                maxLines: 6,
                decoration: const InputDecoration(
                  labelText: 'Reading references',
                  hintText: 'Genesis 1\nJohn 3:1-16\nRomans 8',
                  helperText: 'Enter one chapter or verse range per line.',
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(
            onPressed: () {
              final title = titleController.text.trim();
              final readings = readingsController.text
                  .split(RegExp(r'[\n,;]+'))
                  .map((e) => e.trim())
                  .where((e) => e.isNotEmpty)
                  .toList();
              if (title.isNotEmpty && readings.isNotEmpty) {
                Navigator.pop(context, {'title': title, 'readings': readings.join('\n')});
              }
            },
            child: const Text('Create plan'),
          ),
        ],
      ),
    );
    titleController.dispose();
    readingsController.dispose();
    if (created == null) return;
    final readings = created['readings']!.split('\n');
    _plans.add({
      'id': DateTime.now().microsecondsSinceEpoch.toString(),
      'title': created['title'],
      'guided': false,
      'createdAt': DateTime.now().toIso8601String(),
      'items': readings.map((reference) => {
            'reference': reference,
            'completedAt': null,
          }).toList(),
    });
    setState(() {});
    await _save();
  }

  Future<void> _deletePlan(int index) async {
    if (_plans[index]['guided'] == true) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete this plan?'),
        content: const Text('Its reading checklist and completion history will be removed from this phone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
        ],
      ),
    );
    if (confirmed != true) return;
    _plans.removeAt(index);
    setState(() {});
    await _save();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bible Reading Plans'),
        actions: [
          IconButton(
            tooltip: 'Create personal plan',
            onPressed: _createPlan,
            icon: const Icon(Icons.add_rounded),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: Text(
                      'Choose a guided plan or create your own. Mark each chapter or verse range complete only after you have read it. Your plans and history stay on this phone.',
                    ),
                  ),
                ),
                for (var i = 0; i < _plans.length; i++) ...[
                  const SizedBox(height: 12),
                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ExpansionTile(
                      initiallyExpanded: i == 0,
                      title: Text(
                        _plans[i]['title']?.toString() ?? 'Reading plan',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      subtitle: Text(
                        '${_done(_plans[i])} of ${(_plans[i]['items'] as List).length} readings completed',
                      ),
                      trailing: _plans[i]['guided'] == true
                          ? const Icon(Icons.auto_awesome_rounded)
                          : PopupMenuButton<String>(
                              onSelected: (value) { if (value == 'delete') _deletePlan(i); },
                              itemBuilder: (_) => const [
                                PopupMenuItem(value: 'delete', child: Text('Delete plan')),
                              ],
                            ),
                      children: [
                        for (var j = 0; j < (_plans[i]['items'] as List).length; j++)
                          CheckboxListTile(
                            value: (_plans[i]['items'][j]['completedAt']) != null,
                            onChanged: (value) => _toggleItem(i, j, value ?? false),
                            title: Text(_plans[i]['items'][j]['reference']?.toString() ?? ''),
                            subtitle: _plans[i]['items'][j]['completedAt'] == null
                                ? const Text('Not marked complete')
                                : Text('Completed ${DateTime.parse(_plans[i]['items'][j]['completedAt'] as String).toLocal().toString().substring(0, 16)}'),
                          ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                const Text('Reading history', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                ..._history(),
              ],
            ),
    );
  }

  List<Widget> _history() {
    final entries = <Map<String, String>>[];
    for (final plan in _plans) {
      for (final item in plan['items'] as List) {
        final completedAt = item['completedAt'];
        if (completedAt is String) {
          entries.add({
            'reference': item['reference'].toString(),
            'plan': plan['title'].toString(),
            'date': completedAt,
          });
        }
      }
    }
    entries.sort((a, b) => b['date']!.compareTo(a['date']!));
    if (entries.isEmpty) {
      return [const Text('Completed readings will appear here.')];
    }
    return entries.take(30).map((entry) => ListTile(
          dense: true,
          leading: const Icon(Icons.check_circle_outline_rounded),
          title: Text(entry['reference']!),
          subtitle: Text('${entry['plan']} • ${DateTime.parse(entry['date']!).toLocal().toString().substring(0, 16)}'),
        )).toList();
  }
}
