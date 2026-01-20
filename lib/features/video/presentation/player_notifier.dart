import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import '../../../core/config/app_config.dart';
import '../../../core/config/config_service.dart';

final playerProvider = StateNotifierProvider.autoDispose<PlayerNotifier, PlayerState>((ref) {
  return PlayerNotifier(ref);
});

class PlayerState {
  final Player player;
  final VideoController controller;
  final bool isBuffering;
  final bool isAdPlaying;
  final String url;

  PlayerState({
    required this.player,
    required this.controller,
    this.isBuffering = false,
    this.isAdPlaying = false,
    this.url = '',
  });
  
  PlayerState copyWith({
    Player? player,
    VideoController? controller,
    bool? isBuffering,
    bool? isAdPlaying,
    String? url,
  }) {
    return PlayerState(
      player: player ?? this.player,
      controller: controller ?? this.controller,
      isBuffering: isBuffering ?? this.isBuffering,
      isAdPlaying: isAdPlaying ?? this.isAdPlaying,
      url: url ?? this.url,
    );
  }
}

class PlayerNotifier extends StateNotifier<PlayerState> {
  final Ref _ref;
  static const String _boxName = 'playback_history_box';

  PlayerNotifier(this._ref) : super(_createInitialState(_ref)) {
    _initListeners();
  }

  static PlayerState _createInitialState(Ref ref) {
    
    const bufferBytes = 50 * 1024 * 1024; 

    final player = Player(
      configuration: const PlayerConfiguration(
        vo: 'gpu',
        bufferSize: bufferBytes, 
      ),
    );
    
    
    (player.platform as dynamic)?.setProperty('demuxer-max-bytes', bufferBytes.toString());
    (player.platform as dynamic)?.setProperty('demuxer-max-back-bytes', (bufferBytes ~/ 2).toString());
    (player.platform as dynamic)?.setProperty('demuxer-thread', 'yes'); 
    (player.platform as dynamic)?.setProperty('cache', 'yes'); 
    (player.platform as dynamic)?.setProperty('cache-secs', '300'); 
    
    final controller = VideoController(player);
    return PlayerState(player: player, controller: controller);
  }
  
  void _initListeners() {
    
    state.player.stream.position.listen((position) {
      if (state.url.isNotEmpty && position.inSeconds > 5) { 
         _saveProgress(state.url, position);
      }
    });
  }
  
  Future<void> _saveProgress(String url, Duration position) async {
    try {
       
       if (!Hive.isBoxOpen(_boxName)) {
          await Hive.openBox(_boxName);
       }
       final box = Hive.box(_boxName);
       
       
       await box.put(url, position.inSeconds);
    } catch (e) {
      print('Error saving progress: $e');
    }
  }

  Future<void> playUrl(String url) async {
    state = state.copyWith(url: url);
    await state.player.open(Media(url));
    
    
    try {
       if (!Hive.isBoxOpen(_boxName)) {
          await Hive.openBox(_boxName);
       }
       final box = Hive.box(_boxName);
       final lastSeconds = box.get(url);
       
       if (lastSeconds != null && lastSeconds is int && lastSeconds > 5) {
          await state.player.seek(Duration(seconds: lastSeconds));
       }
    } catch (e) {
       print('Error resuming playback: $e');
    }
    
    await state.player.play();
  }

  void setAdPlaying(bool playing) {
    state = state.copyWith(isAdPlaying: playing);
  }

  @override
  void dispose() {
    state.player.dispose();
    super.dispose();
  }
}
