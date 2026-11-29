import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';

import 'bible_repository.dart';

/// Uses the Android device's installed speech engine. No narration audio is
/// downloaded or streamed; verse text is read locally by the device.
class BibleAudioPage extends StatefulWidget {
  const BibleAudioPage({
    super.key,
    required this.book,
    required this.chapter,
    required this.verses,
  });

  final String book;
  final int chapter;
  final List<BibleVerse> verses;

  @override
  State<BibleAudioPage> createState() => _BibleAudioPageState();
}

class _BibleAudioPageState extends State<BibleAudioPage> {
  final FlutterTts _tts = FlutterTts();
  int _index = 0;
  double _rate = 0.45;
  bool _playing = false;
  bool _paused = false;
  bool _ready = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _configure();
  }

  Future<void> _configure() async {
    try {
      await _tts.setLanguage('en-US');
      await _tts.setSpeechRate(_rate);
      await _tts.setPitch(1.0);
      await _tts.awaitSpeakCompletion(false);
      _tts.setCompletionHandler(_onComplete);
      _tts.setErrorHandler((message) {
        if (!mounted) return;
        setState(() {
          _playing = false;
          _paused = false;
          _error = 'The phone speech engine could not read this passage: $message';
        });
      });
      if (mounted) setState(() => _ready = true);
    } catch (e) {
      if (mounted) setState(() => _error = 'Text-to-speech is unavailable on this device. Check that a speech engine is installed in Android settings. $e');
    }
  }

  String _utterance() {
    final text = widget.verses.skip(_index).map((v) => v.text).join(' ');
    return text;
  }

  Future<void> _speak() async {
    if (!_ready || widget.verses.isEmpty) return;
    await _tts.stop();
    await _tts.setSpeechRate(_rate);
    if (!mounted) return;
    setState(() { _playing = true; _paused = false; _error = null; });
    await _tts.speak(_utterance());
  }

  void _onComplete() {
    if (!mounted) return;
    setState(() { _playing = false; _paused = false; });
    if (_index < widget.verses.length - 1) {
      setState(() => _index = widget.verses.length - 1);
    }
  }

  Future<void> _pause() async {
    try {
      await _tts.pause();
      if (mounted) setState(() { _paused = true; _playing = false; });
    } catch (_) {
      await _tts.stop();
      if (mounted) setState(() { _paused = true; _playing = false; });
    }
  }

  Future<void> _stop() async {
    await _tts.stop();
    if (mounted) setState(() { _playing = false; _paused = false; _index = 0; });
  }

  Future<void> _changeRate(double value) async {
    setState(() => _rate = value);
    await _tts.setSpeechRate(value);
  }

  @override
  void dispose() {
    _tts.stop();
    _tts.setCompletionHandler(() {});
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentVerse = widget.verses.isEmpty ? 0 : widget.verses[_index].number;
    return Scaffold(
      appBar: AppBar(title: Text('Listen • ${widget.book} ${widget.chapter}')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Icon(Icons.record_voice_over_rounded, size: 58),
          const SizedBox(height: 12),
          Text('${widget.book} ${widget.chapter}', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 6),
          const Text('Uses your phone’s speech engine. Internet and audio downloads are not required once the Bible is installed.', textAlign: TextAlign.center),
          const SizedBox(height: 24),
          if (widget.verses.isEmpty) const Text('No verse text is available for this chapter.'),
          if (widget.verses.isNotEmpty) ...[
            Text('Starting at verse $currentVerse of ${widget.verses.last.number}', textAlign: TextAlign.center),
            Slider(
              min: 0,
              max: (widget.verses.length - 1).toDouble(),
              divisions: widget.verses.length > 1 ? widget.verses.length - 1 : null,
              value: _index.toDouble(),
              onChanged: (value) async {
                await _tts.stop();
                setState(() { _index = value.round(); _playing = false; _paused = false; });
              },
            ),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(widget.verses.skip(_index).map((v) => '${v.number}. ${v.text}').join('\n\n')),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(tooltip: 'Restart', onPressed: _stop, icon: const Icon(Icons.stop_circle_outlined, size: 32)),
                const SizedBox(width: 14),
                FilledButton.icon(
                  onPressed: !_ready ? null : (_playing ? _pause : _speak),
                  icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                  label: Text(_playing ? 'Pause' : (_paused ? 'Resume from verse $currentVerse' : 'Play chapter')),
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
