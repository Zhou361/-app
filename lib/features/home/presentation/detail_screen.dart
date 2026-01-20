import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/config/config_service.dart';
import '../../../core/services/ad_manager.dart';
import '../../video/domain/video_model.dart';
import '../../video/presentation/video_player_screen.dart';

class DetailScreen extends ConsumerWidget {
  final Video video;

  const DetailScreen({super.key, required this.video});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final config = ref.watch(appConfigProvider);
    final detailAd = config?.ads?.detail;
    final adManager = ref.read(adManagerProvider);
    final showAd = adManager.shouldShowAd(detailAd);
    final episodes = video.episodes;

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(video.vodName),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          
          CachedNetworkImage(
            imageUrl: video.vodPic,
            fit: BoxFit.cover,
            errorWidget: (_, __, ___) => Container(color: Colors.black),
          ),
          
          
          BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
            child: Container(
              color: Colors.black.withOpacity(0.6), 
            ),
          ),

          
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      
                      Hero(
                        tag: video.vodId.toString(),
                        child: Container(
                          width: 120,
                          height: 180,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(8),
                            boxShadow: [
                              BoxShadow(color: Colors.black.withOpacity(0.5), blurRadius: 10, offset: const Offset(0, 5))
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: CachedNetworkImage(
                              imageUrl: video.vodPic,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              video.vodName,
                              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 8),
                            _buildInfoText('Year', video.vodYear),
                            _buildInfoText('Area', video.vodArea),
                            const SizedBox(height: 8),
                            if (video.vodRemarks != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.red.withOpacity(0.8),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(video.vodRemarks!, style: const TextStyle(color: Colors.white, fontSize: 12)),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 24),

                  
                  if (episodes.isNotEmpty) ...[
                    const Text('Episodes', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      children: List.generate(episodes.length, (index) {
                         final ep = episodes[index];
                         return Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () {
                               
                               final allUrls = <String>[];
                               for (var group in video.sourceGroups) {
                                  if (index < group.length) {
                                     allUrls.add(group[index].url);
                                  }
                               }
                               _play(context, allUrls, ep.name);
                            },
                            borderRadius: BorderRadius.circular(20),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: Colors.white24, width: 1),
                              ),
                              child: Text(
                                ep.name,
                                style: const TextStyle(color: Colors.white, fontSize: 13),
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  const SizedBox(height: 24),

                  
                  const Text('Introduction', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text(
                    video.vodContent?.replaceAll(RegExp(r'<[^>]*>'), '') ?? 'No description available.', 
                    style: const TextStyle(color: Colors.white70, height: 1.5, fontSize: 14),
                  ),

                  const SizedBox(height: 24),

                  
                  if (showAd && detailAd!.url != null)
                     Center(
                       child: GestureDetector(
                         onTap: () => adManager.handleAdClick(detailAd),
                         child: ClipRRect(
                           borderRadius: BorderRadius.circular(8),
                           child: CachedNetworkImage(
                              imageUrl: detailAd.url!,
                              fit: BoxFit.cover,
                              width: double.infinity, 
                           ),
                         ),
                       ),
                     ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoText(String label, String? value) {
    if (value == null || value.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Text(
        '$label: $value',
        style: const TextStyle(color: Colors.white70, fontSize: 13),
      ),
    );
  }

  void _play(BuildContext context, List<String> urls, String episodeName) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => VideoPlayerScreen(
        urls: urls, 
        sourceNames: video.sourceNames,
        title: '${video.vodName} - $episodeName',
      )),
    );
  }
}
