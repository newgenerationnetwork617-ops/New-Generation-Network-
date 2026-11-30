import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class BibleStudyLibraryPage extends StatefulWidget {
  const BibleStudyLibraryPage({super.key});

  @override
  State<BibleStudyLibraryPage> createState() => _BibleStudyLibraryPageState();
}

class _BibleStudyLibraryPageState extends State<BibleStudyLibraryPage> {
  Future<List<Map<String, dynamic>>> _load() async {
    final rows = await Supabase.instance.client
        .from('bible_studies')
        .select('id,title,summary,scripture_reference,historical_context,verse_explanation,cross_references,practical_application,reflection_questions,author_name,publish_at')
        .inFilter('status', ['published', 'scheduled'])
        .lte('publish_at', DateTime.now().toUtc().toIso8601String())
        .order('publish_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Bible Study Library')),
    body: FutureBuilder<List<Map<String, dynamic>>>(
      future: _load(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
        if (snapshot.hasError) return Center(child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.cloud_off_rounded, size: 42),
            const SizedBox(height: 12),
            const Text('Bible studies need an internet connection to load. Your WEB Bible reading remains available offline.', textAlign: TextAlign.center),
            const SizedBox(height: 12),
            OutlinedButton(onPressed: () => setState(() {}), child: const Text('Try again')),
          ]),
        ));
        final studies = snapshot.data ?? [];
        if (studies.isEmpty) return const Center(child: Padding(
          padding: EdgeInsets.all(24),
          child: Text('No published Bible studies yet. New ministry studies will appear here after editorial review.', textAlign: TextAlign.center),
        ));
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: studies.length,
          itemBuilder: (context, index) {
            final study = studies[index];
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: const CircleAvatar(child: Icon(Icons.menu_book_rounded)),
                title: Text(study['title']?.toString() ?? ''),
                subtitle: Text('${study['scripture_reference'] ?? ''}\n${study['summary'] ?? ''}', maxLines: 3, overflow: TextOverflow.ellipsis),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right_rounded),
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BibleStudyDetailPage(study: study))),
              ),
            );
          },
        );
      },
    ),
  );
}

class BibleStudyDetailPage extends StatelessWidget {
  const BibleStudyDetailPage({super.key, required this.study});
  final Map<String, dynamic> study;

  Widget _section(BuildContext context, String title, String? body) {
    if (body == null || body.trim().isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
        const SizedBox(height: 7),
        Text(body, style: const TextStyle(height: 1.55)),
      ]),
    );
  }

  @override
  Widget build(BuildContext context) {
    final refs = (study['cross_references'] as List? ?? []).map((e) => e.toString()).toList();
    final questions = (study['reflection_questions'] as List? ?? []).map((e) => e.toString()).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Study')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(study['title']?.toString() ?? '', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 8),
          Text('${study['scripture_reference'] ?? ''} • ${study['author_name'] ?? 'NGN Bible Study Team'}', style: Theme.of(context).textTheme.bodySmall),
          const Divider(height: 28),
          _section(context, 'Overview', study['summary']?.toString()),
          _section(context, 'Historical and biblical context', study['historical_context']?.toString()),
          _section(context, 'Verse explanation', study['verse_explanation']?.toString()),
          if (refs.isNotEmpty) _section(context, 'Cross-references', refs.join('\n')),
          _section(context, 'Practical application', study['practical_application']?.toString()),
          if (questions.isNotEmpty) ...[
            Text('Reflection questions', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            for (var i = 0; i < questions.length; i++)
              Padding(padding: const EdgeInsets.only(bottom: 8), child: Text('${i + 1}. ${questions[i]}')),
          ],
        ],
      ),
    );
  }
}
