import 'dart:math';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import 'package:reprodutor_audio/supabase_config.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class Song {
  final String title;
  final String artist;
  final String album;
  final String url;
  const Song({
    required this.title,
    required this.artist,
    required this.album,
    required this.url,
  });
}

const List<Song> playlist = [
  Song(
    title: 'Beat It',
    artist: 'Michael Jackson',
    album: 'Thriller',
    url: 'https://jwjpivpyhxigadwpajtf.supabase.co/storage/v1/object/public/musica/Michael%20Jackson%20-%20Beat%20It%20(Official%204K%20Video).mp3',
  ),
  Song(
    title: 'Billie Jean',
    artist: 'Michael Jackson',
    album: 'Thriller',
    url: 'https://jwjpivpyhxigadwpajtf.supabase.co/storage/v1/object/public/musica/Michael%20Jackson%20-%20Billie%20Jean%20(Official%20Video).mp3',
  ),
  Song(
    title: 'Faint',
    artist: 'Linkin Park',
    album: 'Meteora',
    url: 'https://jwjpivpyhxigadwpajtf.supabase.co/storage/v1/object/public/musica/Faint%20(Official%20Music%20Video)%20Linkin%20Park.mp3',
  ),
];

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Supabase.initialize(
    url: supabaseUrl,
    anonKey: supabaseAnonKey,
  );
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Reproductor Avançat',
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
  final TextEditingController _searchController = TextEditingController();
  final Random _random = Random();

  int _currentIndex = 0;
  bool _isShuffleMode = false;
  int _repeatMode = 0; // 0: off, 1: one, 2: all
  double _volume = 1.0;
  String _searchQuery = '';

  List<Song> get _filteredSongs {
    if (_searchQuery.isEmpty) return playlist;
    return playlist
        .where((s) =>
        s.title.toLowerCase().contains(_searchQuery.toLowerCase()))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    _loadSong(0);
    _player.playerStateStream.listen(_onPlayerStateChanged);
    _player.volumeStream.listen((vol) {
      if (vol != _volume) {
        setState(() => _volume = vol);
      }
    });
  }

  @override
  void dispose() {
    _player.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onPlayerStateChanged(PlayerState state) {
    if (state.processingState == ProcessingState.completed) {
      _handleSongCompletion();
    }
  }

  void _handleSongCompletion() {
    if (_repeatMode == 1) {
      _player.seek(Duration.zero);
      _player.play();
      return;
    }
    if (_isShuffleMode) {
      int next;
      do {
        next = _random.nextInt(playlist.length);
      } while (next == _currentIndex && playlist.length > 1);
      _loadSong(next);
      return;
    }
    if (_currentIndex < playlist.length - 1) {
      _loadSong(_currentIndex + 1);
    } else if (_repeatMode == 2) {
      _loadSong(0);
    }
  }

  Future<void> _loadSong(int index) async {
    setState(() => _currentIndex = index);
    await _player.setUrl(playlist[index].url);
    await _player.setVolume(_volume);
    await _player.play();
  }

  void _toggleShuffle() {
    setState(() => _isShuffleMode = !_isShuffleMode);
  }

  void _cycleRepeatMode() {
    setState(() {
      _repeatMode = (_repeatMode + 1) % 3;
    });
    switch (_repeatMode) {
      case 0:
        _player.setLoopMode(LoopMode.off);
        break;
      case 1:
        _player.setLoopMode(LoopMode.one);
        break;
      case 2:
        _player.setLoopMode(LoopMode.all);
        break;
    }
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.toString().padLeft(2, '0');
    final s = (d.inSeconds % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  IconData get _repeatIcon {
    switch (_repeatMode) {
      case 1:
        return Icons.repeat_one;
      case 2:
        return Icons.repeat;
      default:
        return Icons.repeat;
    }
  }

  @override
  Widget build(BuildContext context) {
    final song = playlist[_currentIndex];
    return Scaffold(
      appBar: AppBar(
        title: const Text('Reproductor Cloud'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        children: [
          _buildMetadataPanel(song),
          _buildProgressBar(),
          _buildControls(),
          _buildExtraControls(),
          _buildVolumeControl(),
          const Divider(),
          _buildSearchBar(),
          Expanded(child: _buildPlaylist()),
        ],
      ),
    );
  }

  Widget _buildMetadataPanel(Song song) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Text(song.title,
              style: Theme.of(context)
                  .textTheme
                  .headlineSmall
                  ?.copyWith(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(song.artist, style: Theme.of(context).textTheme.bodyLarge),
          const SizedBox(height: 4),
          Text(song.album,
              style: Theme.of(context)
                  .textTheme
                  .bodyLarge
                  ?.copyWith(color: Colors.grey)),
          const SizedBox(height: 8),
          StreamBuilder<Duration?>(
            stream: _player.durationStream,
            builder: (context, snapshot) {
              final dur = snapshot.data ?? Duration.zero;
              return Text(
                _formatDuration(dur),
                style: Theme.of(context).textTheme.bodySmall,
              );
            },
          ),
        ],
      ),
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
            final safePos = position > duration ? duration : position;
            return Column(
              children: [
                Slider(
                  value: safePos.inMilliseconds.toDouble(),
                  max: duration.inMilliseconds.toDouble(),
                  onChanged: (v) =>
                      _player.seek(Duration(milliseconds: v.toInt())),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(_formatDuration(safePos)),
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

  Widget _buildControls() {
    return StreamBuilder<PlayerState>(
      stream: _player.playerStateStream,
      builder: (context, snapshot) {
        final isPlaying = snapshot.data?.playing ?? false;
        return Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: const Icon(Icons.skip_previous),
              iconSize: 36,
              onPressed: _currentIndex > 0
                  ? () => _loadSong(_currentIndex - 1)
                  : null,
            ),
            IconButton(
              icon: Icon(isPlaying ? Icons.pause : Icons.play_arrow),
              iconSize: 48,
              onPressed: () {
                if (isPlaying) {
                  _player.pause();
                } else {
                  _player.play();
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.skip_next),
              iconSize: 36,
              onPressed: _currentIndex < playlist.length - 1
                  ? () => _loadSong(_currentIndex + 1)
                  : null,
            ),
          ],
        );
      },
    );
  }

  Widget _buildExtraControls() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          icon: Icon(
            _isShuffleMode ? Icons.shuffle_on : Icons.shuffle,
            color: _isShuffleMode
                ? Theme.of(context).colorScheme.primary
                : null,
          ),
          onPressed: _toggleShuffle,
          tooltip: 'Aleatori',
        ),
        IconButton(
          icon: Icon(
            _repeatIcon,
            color: _repeatMode != 0
                ? Theme.of(context).colorScheme.primary
                : null,
          ),
          onPressed: _cycleRepeatMode,
          tooltip: 'Repetir',
        ),
      ],
    );
  }

  Widget _buildVolumeControl() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        children: [
          const Icon(Icons.volume_down),
          Expanded(
            child: Slider(
              value: _volume,
              min: 0.0,
              max: 1.0,
              onChanged: (val) {
                _player.setVolume(val);
                setState(() => _volume = val);
              },
            ),
          ),
          const Icon(Icons.volume_up),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: _searchController,
        decoration: InputDecoration(
          hintText: 'Cerca cançó...',
          prefixIcon: const Icon(Icons.search),
          suffixIcon: _searchQuery.isNotEmpty
              ? IconButton(
            icon: const Icon(Icons.clear),
            onPressed: () {
              _searchController.clear();
              setState(() => _searchQuery = '');
            },
          )
              : null,
        ),
        onChanged: (val) => setState(() => _searchQuery = val.trim()),
      ),
    );
  }

  Widget _buildPlaylist() {
    final songs = _filteredSongs;
    return ListView.builder(
      itemCount: songs.length,
      itemBuilder: (context, index) {
        final s = songs[index];
        final globalIndex = playlist.indexOf(s);
        final isActive = globalIndex == _currentIndex;
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: isActive
                ? Theme.of(context).colorScheme.primary
                : Colors.grey.shade300,
            child: Text(
              '${globalIndex + 1}',
              style: TextStyle(
                color: isActive ? Colors.white : Colors.black54,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          title: Text(
            s.title,
            style: TextStyle(
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              color: isActive
                  ? Theme.of(context).colorScheme.primary
                  : null,
            ),
          ),
          subtitle: Text(s.artist),
          trailing: isActive
              ? Icon(Icons.equalizer,
              color: Theme.of(context).colorScheme.primary)
              : null,
          onTap: () => _loadSong(globalIndex),
        );
      },
    );
  }
}