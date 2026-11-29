import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class HymnLibraryPage extends StatefulWidget {
  const HymnLibraryPage({super.key});

  @override
  State<HymnLibraryPage> createState() => _HymnLibraryPageState();
}

class _HymnLibraryPageState extends State<HymnLibraryPage> {
  static const _favoritesKey = 'ngn_hymn_favorites_v1';
  List<Map<String, dynamic>> _hymns = [];
  List<Map<String, dynamic>> _collections = [];
  Set<String> _favorites = {};
  bool _loading = true;
  String _collection = 'all';
  String _query = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final raw = await rootBundle.loadString('assets/hymns/public_domain_hymns.json');
      final data = jsonDecode(raw) as Map<String, dynamic>;
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _hymns = List<Map<String, dynamic>>.from(data['hymns'] as List);
        _collections = List<Map<String, dynamic>>.from(data['collections'] as List);
        _favorites = (prefs.getStringList(_favoritesKey) ?? []).toSet();
        _loading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _toggleFavorite(String id) async {
    setState(() {
      if (!_favorites.add(id)) _favorites.remove(id);
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favoritesKey, _favorites.toList());
  }

  List<Map<String, dynamic>> get _visible {
    return _hymns.where((hymn) {
      final matchesCollection = _collection == 'all'
          ? true
          : _collection == 'favorites'
              ? _favorites.contains(hymn['id'])
              : (hymn['collection_ids'] as List).contains(_collection);
      final query = _query.trim().toLowerCase();
      final matchesQuery = query.isEmpty ||
          hymn['title'].toString().toLowerCase().contains(query) ||
          hymn['author'].toString().toLowerCase().contains(query);
      return matchesCollection && matchesQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Hymn Library')),
    body: _loading
      ? const Center(child: CircularProgressIndicator())
      : Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search_rounded),
                hintText: 'Search hymns or authors',
                border: OutlineInputBorder(),
              ),
              onChanged: (value) => setState(() => _query = value),
            ),
          ),
          SizedBox(
            height: 48,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                _filterChip('all', 'All hymns'),
                _filterChip('favorites', 'Saved'),
                for (final collection in _collections)
                  _filterChip(collection['id'].toString(), collection['name'].toString()),
              ],
            ),
          ),
          Expanded(
            child: _visible.isEmpty
              ? const Center(child: Text('No hymns match this search.'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _visible.length,
                  itemBuilder: (context, index) {
                    final hymn = _visible[index];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const CircleAvatar(child: Icon(Icons.music_note_rounded)),
                        title: Text(hymn['title'].toString(), style: const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text('${hymn['author']} • ${hymn['year']}'),
                        trailing: IconButton(
                          tooltip: _favorites.contains(hymn['id']) ? 'Remove saved hymn' : 'Save hymn',
                          onPressed: () => _toggleFavorite(hymn['id'].toString()),
                          icon: Icon(_favorites.contains(hymn['id']) ? Icons.favorite_rounded : Icons.favorite_border_rounded),
                        ),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => HymnDetailPage(
                          hymn: hymn,
                          isFavorite: _favorites.contains(hymn['id']),
                          onFavorite: () => _toggleFavorite(hymn['id'].toString()),
                        ))),
                      ),
                    );
                  },
                ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Text('Offline lyrics from historic public-domain hymn texts. No modern recordings or copyrighted arrangements are included.', style: TextStyle(fontSize: 11), textAlign: TextAlign.center),
          ),
        ]),
  );

  Widget _filterChip(String id, String label) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: ChoiceChip(
      label: Text(label),
      selected: _collection == id,
      onSelected: (_) => setState(() => _collection = id),
    ),
  );
}

class HymnDetailPage extends StatefulWidget {
  const HymnDetailPage({
    super.key,
    required this.hymn,
    required this.isFavorite,
    required this.onFavorite,
  });

  final Map<String, dynamic> hymn;
  final bool isFavorite;
  final VoidCallback onFavorite;

  @override
  State<HymnDetailPage> createState() => _HymnDetailPageState();
}

class _HymnDetailPageState extends State<HymnDetailPage> {
  late bool _isFavorite;

  @override
  void initState() {
    super.initState();
    _isFavorite = widget.isFavorite;
  }

  @override
  Widget build(BuildContext context) {
    final stanzas = (widget.hymn['stanzas'] as List).map((e) => e.toString()).toList();
    final allLyrics = stanzas.asMap().entries.map((e) => 'Verse ${e.key + 1}\\n${e.value}').join('\\n\\n');
    return Scaffold(
      appBar: AppBar(
        title: const Text('Hymn'),
        actions: [
          IconButton(
            onPressed: () {
              setState(() => _isFavorite = !_isFavorite);
              widget.onFavorite();
            },
            tooltip: _isFavorite ? 'Remove saved hymn' : 'Save hymn',
            icon: Icon(_isFavorite ? Icons.favorite_rounded : Icons.favorite_border_rounded),
          ),
          IconButton(
            tooltip: 'Copy hymn text',
            onPressed: () async {
              await Clipboard.setData(ClipboardData(text: '${widget.hymn['title']}\\n\\n$allLyrics'));
              if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Hymn text copied.')));
            },
            icon: const Icon(Icons.copy_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(widget.hymn['title'].toString(), style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 6),
          Text('${widget.hymn['author']} • ${widget.hymn['year']}'),
          const Divider(height: 28),
          for (var i = 0; i < stanzas.length; i++) ...[
            Text('Verse ${i + 1}', style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            Text(stanzas[i], style: const TextStyle(fontSize: 16, height: 1.65)),
            const SizedBox(height: 20),
          ],
          const Divider(),
          Text('Source: ${widget.hymn['source']}', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 5),
          Text(widget.hymn['public_domain_note'].toString(), style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 5),
          const Text('This is the historic text only. No melody recording or modern arrangement is provided.', style: TextStyle(fontSize: 12)),
        ],
      ),
    );
  }
}
