import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'bible_repository.dart';

/// Reads the bundled WEB text through Android's installed speech engine.
/// No audio files are downloaded or streamed.
class BibleAudioPage extends StatefulWidget {
  const BibleAudioPage({
    super.key,
    required this.book,
    required this.chapter,
    required this.verses,
    required this.repository,
  });

  final String book;
  final int chapter;
  final List<BibleVerse> verses;
  final BibleRepository repository;

  @override
  State<BibleAudioPage> createState() => _BibleAudioPageState();
}

class _BibleAudioPageState extends State<BibleAudioPage> {
  final FlutterTts _tts = FlutterTts();
  late int _chapter;
  late List<BibleVerse> _verses;
  List<int> _chapters = [];
  int _index = 0;
  double _rate = 0.45;
  bool _playing = false;
  bool _paused = false;
  bool _ready = false;
  String? _error;
  int _playSession = 0;

  @override
  void initState() {
    super.initState();
    _chapter = widget.chapter;
    _verses = widget.verses;
    _loadChapterList();
    _configure();
  }

  Future<void> _loadChapterList() async {
    try {
      final chapters = await widget.repository.chapters(widget.book);
      if (mounted) setState(() => _chapters = chapters.map((e) => e.number).toList());
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not load chapter list: $e');
    }
  }

  Future<void> _configure() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(_rate);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(true);
      _tts.setErrorHandler((message) {
        if (!mounted) return;
        setState(() {
          _playing = false;
          _paused = false;
          _error = 'The installed phone speech engine could not read this passage: $message';
        });
      });
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _error = 'Text-to-speech is unavailable. Install or enable an English speech voice in Android settings. $e');
    }
  }

  Future<void> _speak() async {
    if (!_ready || _verses.isEmpty) return;
    if (_index >= _verses.length - 1 && !_paused) _index = 0;
    await _tts.stop();
    await _tts.setSpeechRate(_rate);
    final session = ++_playSession;
    if (!mounted) return;
    setState(() { _playing = true; _paused = false; _error = null; });
    for (var i = _index; i < _verses.length; i++) {
      if (!mounted || session != _playSession) return;
      setState(() => _index = i);
      try {
        await _tts.speak('${_verses[i].number}. ${_verses[i].text}');
      } catch (e) {
        if (mounted) setState(() { _playing = false; _error = 'Speech playback stopped: $e'; });
        return;
      }
    }
    if (mounted && session == _playSession) {
      setState(() { _playing = false; _paused = false; _index = _verses.length - 1; });
    }
  }

  Future<void> _pause() async {
    _playSession++;
    try {
      await _tts.pause();
      if (mounted) setState(() { _paused = true; _playing = false; });
    } catch (_) {
      await _tts.stop();
      if (mounted) setState(() { _paused = true; _playing = false; });
    }
  }

  Future<void> _stop() async {
    _playSession++;
    await _tts.stop();
    if (mounted) setState(() { _playing = false; _paused = false; _index = 0; });
  }

  Future<void> _changeRate(double value) async {
    setState(() => _rate = value);
    await _tts.setSpeechRate(value);
  }

  Future<void> _goToChapter(int delta) async {
    if (_chapters.isEmpty) return;
    final index = _chapters.indexOf(_chapter);
    final next = index + delta;
    if (next < 0 || next >= _chapters.length) return;
    _playSession++;
    await _tts.stop();
    if (mounted) setState(() { _playing = false; _paused = false; _index = 0; });
    try {
      final verses = await widget.repository.verses(widget.book, _chapters[next]);
      if (mounted) setState(() { _chapter = _chapters[next]; _verses = verses; });
    } catch (e) {
      if (mounted) setState(() => _error = 'Could not load chapter: $e');
    }
  }

  @override
  void dispose() {
    _tts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentVerse = _verses.isEmpty ? 0 : _verses[_index].number;
    final chapterIndex = _chapters.indexOf(_chapter);
    return Scaffold(
      appBar: AppBar(
        title: Text('Listen • ${widget.book} $_chapter'),
        actions: [
          IconButton(
            tooltip: 'Previous chapter',
            onPressed: chapterIndex > 0 ? () => _goToChapter(-1) : null,
            icon: const Icon(Icons.skip_previous_rounded),
          ),
          IconButton(
            tooltip: 'Next chapter',
            onPressed: chapterIndex >= 0 && chapterIndex < _chapters.length - 1 ? () => _goToChapter(1) : null,
            icon: const Icon(Icons.skip_next_rounded),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.record_voice_over_rounded, size: 58),
          const SizedBox(height: 12),
          Text('${widget.book} $_chapter', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          const Text('Narration uses your phone’s installed speech voice. No audio download or streaming is used. Offline playback depends on having an offline English voice installed on the phone.', textAlign: TextAlign.center),
          const SizedBox(height: 24),
          if (_verses.isEmpty) const Text('No verse text is available for this chapter.'),
          if (_verses.isNotEmpty) ...[
            Text('Starting at verse $currentVerse of ${_verses.last.number}', textAlign: TextAlign.center),
            Slider(
              min: 0,
              max: (_verses.length - 1).toDouble(),
              divisions: _verses.length > 1 ? _verses.length - 1 : null,
              value: _index.toDouble(),
              onChanged: (value) async {
                _playSession++;
                await _tts.stop();
                setState(() { _index = value.round(); _playing = false; _paused = false; });
              },
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(_verses.skip(_index).map((v) => '${v.number}. ${v.text}').join('\n\n')),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(tooltip: 'Stop and restart chapter', onPressed: _stop, icon: const Icon(Icons.stop_circle_outlined, size: 32)),
                const SizedBox(width: 14),
                FilledButton.icon(
                  onPressed: !_ready ? null : (_playing ? _pause : _speak),
                  icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  label: Text(_playing ? 'Pause' : (_paused ? 'Resume from selected verse' : 'Play chapter')),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text('Speech speed • ${_rate.toStringAsFixed(2)}×'),
            Slider(min: 0.25, max: 0.65, divisions: 8, value: _rate, onChanged: _changeRate),
          ],
          if (!_ready && _error == null) const Center(child: CircularProgressIndicator()),
          if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: Theme.of(context).colorScheme.error))),
        ],
      ),
    );
  }
}
