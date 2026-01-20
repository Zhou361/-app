import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'player_notifier.dart';
import '../data/video_sync_service.dart'; 
import '../../../core/config/config_service.dart';
import '../../../core/services/ad_manager.dart';
import '../../../core/config/app_config.dart';
import 'dart:async'; 

class VideoPlayerScreen extends ConsumerStatefulWidget {
  final List<String> urls; 
  final List<String> sourceNames; 
  final String title;

  const VideoPlayerScreen({
    super.key,
    required this.urls,
    required this.sourceNames,
    required this.title,
  });

  @override
  ConsumerState<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends ConsumerState<VideoPlayerScreen> {
  bool _showPreRoll = false;
  AdUnit? _preRollAd;
  bool _adSkipped = false;
  
  
  int _currentUrlIndex = 0;
  bool _isSwitching = false;
  Timer? _timeoutTimer;
  StreamSubscription? _errorSub;
  StreamSubscription? _stateSub;
  
  
  List<int> _validIndices = [];

  @override
  void initState() {
    super.initState();
    
    final config = ref.read(appConfigProvider);
    _preRollAd = config?.ads?.preRoll;
    final adManager = ref.read(adManagerProvider);
    
    
    _filterLines();

    if (adManager.shouldShowAd(_preRollAd)) {
      _showPreRoll = true;
    } else {
      _startVideo();
    }
  }

  void _filterLines() {
     _validIndices.clear();
     final syncService = ref.read(videoSyncServiceProvider); 
     
     for (int i = 0; i < widget.urls.length; i++) {
        
        String name = (i < widget.sourceNames.length) ? widget.sourceNames[i] : '';
        String url = widget.urls[i];
        
        
        if (name.contains('拉黑') || name.contains('加白') || name.contains('屏蔽') || name.contains('客服')) {
           print("🚫 [Player] Line blocked (Keyword): $name");
           
           syncService.cleanDeadLineVideos(name);
           continue; 
        }
        
        
        if (url.contains('bfzyapi.com') || (url.contains('lz-cdn') && name.contains('Unknown'))) {
           print("🚫 [Player] Line blocked (Domain): $url");
           
           continue;
        }

        _validIndices.add(i);
     }
     
     if (_validIndices.isEmpty) {
        _validIndices.add(0); 
     }
     
     
     if (!_validIndices.contains(_currentUrlIndex)) {
        _currentUrlIndex = _validIndices.first;
     }
  }

  void _startVideo() {
    if (_adSkipped) return; 
    _adSkipped = true;
    setState(() => _showPreRoll = false);
    
    _playCurrentUrl();
  }

  void _playCurrentUrl() {
     if (_currentUrlIndex >= widget.urls.length) return;
     
     final url = widget.urls[_currentUrlIndex];
     print("🎬 [Player] Playing URL $_currentUrlIndex: $url");
     
     ref.read(playerProvider.notifier).playUrl(url);
     _monitorPlayback();
  }
  
  void _monitorPlayback() {
     _cancelMonitors();
     
     final playerState = ref.read(playerProvider);
     final player = playerState.player;

     
     _errorSub = player.stream.error.listen((event) {
        print("❌ [Player] Error detected: $event.");
        _triggerAutoSwitch();
     });
     
     
     _timeoutTimer = Timer(const Duration(seconds: 8), () {
        if (!player.state.playing) {
           print("⏰ [Player] Timeout (8s). Switching...");
           _triggerAutoSwitch();
        }
     });

     _stateSub = player.stream.playing.listen((playing) {
        if (playing) {
           _timeoutTimer?.cancel();
        }
     });
  }

  void _cancelMonitors() {
     _timeoutTimer?.cancel();
     _errorSub?.cancel();
     _stateSub?.cancel();
  }
  
  void _triggerAutoSwitch() {
     if (_isSwitching) return;
     
     
     int currentValidPos = _validIndices.indexOf(_currentUrlIndex);
     if (currentValidPos != -1 && currentValidPos + 1 < _validIndices.length) {
        int nextIndex = _validIndices[currentValidPos + 1];

        setState(() => _isSwitching = true); 
        _currentUrlIndex = nextIndex;
        
        Future.delayed(const Duration(seconds: 1), () {
           if (!mounted) return;
           _playCurrentUrl();
           
           Future.delayed(const Duration(seconds: 2), () {
              if (mounted) setState(() => _isSwitching = false);
           });
        });
     } else {
        print("⚠️ [Player] All valid lines failed.");
     }
  }

  @override
  void dispose() {
    _cancelMonitors();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final playerState = ref.watch(playerProvider);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          
          if (!_showPreRoll) 
             Column(
               children: [
                 Expanded(
                   child: Video(
                     controller: playerState.controller,
                     controls: MaterialVideoControls, 
                   ),
                 ),
                 
                 if (widget.urls.length > 1)
                   _buildLineSelector(),
               ],
             ),

          
          if (_showPreRoll && _preRollAd != null)
            _buildPreRollOverlay(_preRollAd!),
            
          
          Positioned(
            top: 40,
            left: 20,
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: () => Navigator.of(context).pop(),
            ),
          ),
          
          
          if (_isSwitching)
             Container(
               color: Colors.black54,
               child: Center(
                 child: Container(
                   padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                   decoration: BoxDecoration(
                     color: Colors.black,
                     borderRadius: BorderRadius.circular(12),
                     border: Border.all(color: Colors.red.withOpacity(0.5)),
                   ),
                   child: const Column(
                     mainAxisSize: MainAxisSize.min,
                     children: [
                       CircularProgressIndicator(color: Colors.red),
                       SizedBox(height: 16),
                       Text("当前线路不稳定/被劫持", style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                       SizedBox(height: 8),
                       Text("已为您自动切换到最优线路...", style: TextStyle(color: Colors.grey, fontSize: 13)),
                     ],
                   ),
                 ),
               ),
             ),
        ],
      ),
    );
  }

  Widget _buildLineSelector() {
    return Container(
      width: double.infinity,
      color: Colors.black,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Wrap(
         spacing: 12.0,
         runSpacing: 12.0,
         alignment: WrapAlignment.start,
         children: List.generate(_validIndices.length, (pos) {
             final originalIndex = _validIndices[pos];
             final displayName = '线路 ${pos + 1}'; 
             final isSelected = originalIndex == _currentUrlIndex;
             
             return ActionChip(
               label: Text(displayName),
               labelStyle: TextStyle(
                 color: isSelected ? Colors.white : Colors.white70,
                 fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                 fontSize: 13,
               ),
               backgroundColor: isSelected ? Colors.red : Colors.white10,
               side: BorderSide.none,
               shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
               onPressed: () {
                  if (!isSelected) {
                     setState(() => _currentUrlIndex = originalIndex);
                     _playCurrentUrl();
                     
                     
                     
                     
                  }
               },
             );
         }),
      ),
    );
  }

  Widget _buildPreRollOverlay(AdUnit ad) {
    return Container(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
           GestureDetector(
            onTap: () {
               ref.read(adManagerProvider).handleAdClick(ad);
            },
            child: CachedNetworkImage(
              imageUrl: ad.url!,
              fit: BoxFit.cover,
            ),
           ),
           Positioned(
             top: 50,
             right: 20,
             child: ElevatedButton(
               style: ElevatedButton.styleFrom(
                 backgroundColor: Colors.black54,
                 foregroundColor: Colors.white,
               ),
               onPressed: _startVideo,
               child: const Text('Skip Ad'),
             ),
           )
        ],
      ),
    );
  }
}
