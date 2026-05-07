import 'dart:math';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';

class Song {
  final String title;
  final String artist;
  final String assetPath;
  const Song({required this.title, required this.artist, required this.assetPath});
}

const List<Song> playlist = [
  Song(title: 'Cançó 1', artist: 'Artista A', assetPath: 'assets/audio/canco1.mp3'),
  Song(title: 'Cançó 2', artist: 'Artista B', assetPath: 'assets/audio/canco2.mp3'),
  Song(title: 'Cançó 3', artist: 'Artista C', assetPath: 'assets/audio/canco3.mp3'),
];

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reproductor de Música',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MusicPlayerPage(),
    );
  }
}

class MusicPlayerPage extends StatefulWidget {
  const MusicPlayerPage({super.key});
  @override
  State<MusicPlayerPage> createState() => _MusicPlayerState();
}

class _MusicPlayerState extends State<MusicPlayerPage> {
  final AudioPlayer _player = AudioPlayer();
  final Random _random = Random();

  int _currentIndex = 0;
  bool _isShuffle = false;   // Estat del mode aleatori
  bool _isRepeat = false;    // Estat del mode repetició
  double _volume = 1.0;      // Volum inicial al màxim

  @override
  void initState() {
    super.initState();
    _loadSong(0);

    _player.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed) {
        // 🔁 Si repeat està activat, torna a reproduir la mateixa cançó
        if (_isRepeat) {
          _loadSong(_currentIndex);
        }
        // 🔀 Si shuffle està activat, tria una cançó aleatòria diferent
        else if (_isShuffle) {
          int nextIndex;
          do {
            nextIndex = _random.nextInt(playlist.length);
          } while (nextIndex == _currentIndex && playlist.length > 1);
          _loadSong(nextIndex);
        }
        // Reproducció seqüencial normal
        else if (_currentIndex < playlist.length - 1) {
          _loadSong(_currentIndex + 1);
        }
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  Future<void> _loadSong(int index) async {
    setState(() {
      _currentIndex = index;
    });
    await _player.setAsset(playlist[index].assetPath);
    // 🔁 Apliquem el LoopMode segons l'estat de repeat
    await _player.setLoopMode(_isRepeat ? LoopMode.one : LoopMode.off);
    await _player.play();
  }

  // 🔀 Activa/desactiva el mode aleatori
  void _toggleShuffle() {
    setState(() {
      _isShuffle = !_isShuffle;
      // Shuffle i repeat no poden estar actius alhora
      if (_isShuffle) _isRepeat = false;
    });
  }

  // 🔁 Activa/desactiva el mode repetició
  void _toggleRepeat() async {
    setState(() {
      _isRepeat = !_isRepeat;
      // Repeat i shuffle no poden estar actius alhora
      if (_isRepeat) _isShuffle = false;
    });
    await _player.setLoopMode(_isRepeat ? LoopMode.one : LoopMode.off);
  }

  // 🔊 Canvia el volum del reproductor
  void _changeVolume(double value) async {
    setState(() {
      _volume = value;
    });
    await _player.setVolume(value);
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  // 🔀🔁 Botó de shuffle i repeat
  Widget _buildExtraControls() {
    final color = Theme.of(context).colorScheme.primary;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Botó Shuffle
        IconButton(
          iconSize: 32,
          icon: Icon(Icons.shuffle),
          color: _isShuffle ? color : Colors.grey,
          tooltip: _isShuffle ? 'Aleatori activat' : 'Aleatori desactivat',
          onPressed: _toggleShuffle,
        ),
        const SizedBox(width: 32),
        // Botó Repeat
        IconButton(
          iconSize: 32,
          icon: Icon(Icons.repeat_one),
          color: _isRepeat ? color : Colors.grey,
          tooltip: _isRepeat ? 'Repetició activada' : 'Repetició desactivada',
          onPressed: _toggleRepeat,
        ),
      ],
    );
  }

  Widget _buildControls() {
    return StreamBuilder<PlayerState>(
      stream: _player.playerStateStream,
      builder: (context, snapshot) {
        final isPlaying = snapshot.data?.playing ?? false;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              iconSize: 48,
              icon: const Icon(Icons.skip_previous),
              onPressed: _currentIndex > 0
                  ? () => _loadSong(_currentIndex - 1)
                  : null,
            ),
            IconButton(
              iconSize: 72,
              icon: Icon(isPlaying
                  ? Icons.pause_circle_filled
                  : Icons.play_circle_filled),
              color: Theme.of(context).colorScheme.primary,
              onPressed: () => isPlaying ? _player.pause() : _player.play(),
            ),
            IconButton(
              iconSize: 48,
              icon: const Icon(Icons.skip_next),
              onPressed: _currentIndex < playlist.length - 1
                  ? () => _loadSong(_currentIndex + 1)
                  : null,
            ),
          ],
        );
      },
    );
  }

  Widget _buildProgressBar() {
    return StreamBuilder<Duration?>(
      stream: _player.durationStream,
      builder: (context, dSnap) {
        final duration = dSnap.data ?? Duration.zero;
        return StreamBuilder<Duration>(
          stream: _player.positionStream,
          builder: (context, pSnap) {
            final position = pSnap.data ?? Duration.zero;
            final valid = position > duration ? duration : position;
            return Column(
              children: [
                Slider(
                  value: valid.inMilliseconds.toDouble(),
                  max: duration.inMilliseconds.toDouble(),
                  onChanged: (v) =>
                      _player.seek(Duration(milliseconds: v.toInt())),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_formatDuration(valid)),
                      Text(_formatDuration(duration)),
                    ],
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // 🔊 Control de volum
  Widget _buildVolumeControl() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: Row(
        children: [
          Icon(
            _volume == 0 ? Icons.volume_off : Icons.volume_up,
            color: Colors.grey,
          ),
          Expanded(
            child: Slider(
              value: _volume,
              min: 0.0,
              max: 1.0,
              divisions: 10,
              label: '${(_volume * 100).round()}%',
              onChanged: _changeVolume,
            ),
          ),
          Text(
            '${(_volume * 100).round()}%',
            style: const TextStyle(color: Colors.grey, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaylist() {
    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: playlist.length,
      itemBuilder: (context, index) {
        final isActive = index == _currentIndex;
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: isActive
                ? Theme.of(context).colorScheme.primary
                : Colors.grey.shade300,
            child: Text('${index + 1}',
                style: TextStyle(
                    color: isActive ? Colors.white : Colors.black54,
                    fontWeight: FontWeight.bold)),
          ),
          title: Text(playlist[index].title,
              style: TextStyle(
                  fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
                  color: isActive
                      ? Theme.of(context).colorScheme.primary
                      : null)),
          subtitle: Text(playlist[index].artist),
          trailing: isActive
              ? Icon(Icons.equalizer,
              color: Theme.of(context).colorScheme.primary)
              : null,
          onTap: () => _loadSong(index),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final song = playlist[_currentIndex];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reproductor de Música'),
        centerTitle: true,
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            Container(
              margin: const EdgeInsets.all(32),
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                Icons.music_note,
                size: 100,
                color: Theme.of(context).colorScheme.primary,
              ),
            ),
            Text(song.title,
                style: Theme.of(context)
                    .textTheme
                    .headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(song.artist,
                style: Theme.of(context)
                    .textTheme
                    .bodyLarge
                    ?.copyWith(color: Colors.grey)),
            const SizedBox(height: 16),
            _buildProgressBar(),
            _buildControls(),
            _buildExtraControls(),   // 🔀🔁 Botó shuffle i repeat
            _buildVolumeControl(),   // 🔊 Control de volum
            const Divider(height: 32),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              child: _buildPlaylist(),
            ),
          ],
        ),
      ),
    );
  }
}
