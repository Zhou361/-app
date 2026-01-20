import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../features/video/data/video_sync_service.dart';
import '../../features/ads/ad_service.dart';

class SplashScreen extends ConsumerStatefulWidget {
  const SplashScreen({super.key});

  @override
  ConsumerState<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends ConsumerState<SplashScreen> {
  bool _adTimerStarted = false;
  bool _isActivated = false;

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    
    final isActivated = await ref.read(videoSyncServiceProvider).init();
    
    
    ref.read(adServiceProvider).fetchConfig(); 

    if (isActivated) {
       if (mounted) {
         setState(() {
           _isActivated = true;
         });
         
         ref.read(videoSyncServiceProvider).checkAndSync();
       }
    } else {
       if (mounted) context.go('/activation');
    }
  }

  void _navigateToHome() {
    if (mounted) {
      context.go('/home');
    }
  }

  void _handleAdClick(AdUnit ad) async {
     if (ad.target != null && await canLaunchUrl(Uri.parse(ad.target!))) {
       await launchUrl(Uri.parse(ad.target!), mode: LaunchMode.externalApplication);
     }
  }

  @override
  Widget build(BuildContext context) {
    
    if (!_isActivated) {
       return const Scaffold(
         backgroundColor: Colors.black,
         body: Center(child: CircularProgressIndicator(color: Color(0xFFE50914))),
       );
    }

    
    final adConfigAsync = ref.watch(adConfigProvider);

    return adConfigAsync.when(
      loading: () => const Scaffold(backgroundColor: Colors.black, body: Center(child: CircularProgressIndicator(color: Colors.red))),
      error: (err, stack) {
         
         if (!_adTimerStarted) {
             _adTimerStarted = true;
             Future.microtask(_navigateToHome);
         }
         return const Scaffold(backgroundColor: Colors.black);
      },
      data: (config) {
        final splashAd = config.splash;
        
        if (splashAd?.url == null) {
          if (!_adTimerStarted) {
            _adTimerStarted = true;
            Future.delayed(const Duration(milliseconds: 500), _navigateToHome);
          }
           return const Scaffold(backgroundColor: Colors.black);
        }

        
        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            fit: StackFit.expand,
            children: [
              GestureDetector(
                onTap: () => _handleAdClick(splashAd!),
                child: CachedNetworkImage(
                  imageUrl: splashAd!.url!,
                  fit: BoxFit.cover,
                  placeholder: (_, __) => const Center(child: CircularProgressIndicator()),
                  errorWidget: (_, __, ___) {
                    WidgetsBinding.instance.addPostFrameCallback((_) => _navigateToHome());
                    return const SizedBox();
                  },
                ),
              ),
              Positioned(
                top: 50,
                right: 20,
                child: GestureDetector(
                  onTap: _navigateToHome,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.5),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Text('Skip', style: TextStyle(color: Colors.white, fontSize: 14)),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

