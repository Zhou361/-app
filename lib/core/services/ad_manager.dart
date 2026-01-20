import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_config.dart';
import 'analytics_service.dart';

final adManagerProvider = Provider<AdManager>((ref) {
  return AdManager(ref);
});

class AdManager {
  final Ref _ref;

  AdManager(this._ref);

  bool shouldShowAd(AdUnit? ad) {
    if (ad == null) return false;
    if (ad.url == null || ad.url!.isEmpty) return false;
    return true;
  }

  Future<void> handleAdClick(AdUnit ad) async {
    if (ad.target == null || ad.target!.isEmpty) return;

    
    final analytics = _ref.read(analyticsServiceProvider);
    await analytics.logEvent(); 

    
    final uri = Uri.parse(ad.target!);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}
