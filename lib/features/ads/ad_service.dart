import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/config/config_service.dart';
import '../../core/config/app_config.dart';


export '../../core/config/app_config.dart' show AdsConfig, AdUnit;

final adServiceProvider = Provider<AdService>((ref) {
  return AdService(ref);
});

final adConfigProvider = FutureProvider<AdsConfig>((ref) async {
  final service = ref.read(configServiceProvider);
  
  final appConfig = await service.fetchConfig();
  return appConfig.ads ?? AdsConfig();
});

class AdService {
  final Ref _ref;
  AdService(this._ref);

  Future<void> fetchConfig() async {
    
    await _ref.read(configServiceProvider).fetchConfig();
  }
}
