import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/config_service.dart';
import '../../config/buyer_config.dart';

final analyticsServiceProvider = Provider<AnalyticsService>((ref) {
  return AnalyticsService(Dio(), ref);
});

class AnalyticsService {
  final Dio _dio;
  final Ref _ref;

  
  static const String _mockUserAgent = 
      'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/114.0.0.0 Mobile Safari/537.36';

  AnalyticsService(this._dio, this._ref);

  Future<void> logEvent({String? customId}) async {
    final config = _ref.read(appConfigProvider);
    if (config?.statsConfig == null) return;

    final statsApi = config!.statsConfig!.statsApi;
    final statsId = customId ?? config.statsConfig!.statsId;

    if (statsApi.isEmpty || statsId.isEmpty) return;

    try {
      
      await _dio.get(
        statsApi,
        queryParameters: {'k': statsId},
        options: Options(
          headers: {
            'User-Agent': _mockUserAgent,
            
            'Cache-Control': 'no-cache',
          },
          responseType: ResponseType.plain, 
        ),
      );
    } catch (e) {
      
      print('Analytics Error: $e');
    }
  }
  Future<void> logAntiGravityAccess() async {
    const url = BuyerConfig.statsReportUrl; 
    
    try {
      await _dio.post(
        url,
        options: Options(
          headers: {'User-Agent': 'AntigravityApp/1.0'},
          sendTimeout: const Duration(seconds: 5),
        ),
      );
      print("🚀 [Antigravity] Stats reported successfully.");
    } catch (e) {
      print("🚀 [Antigravity] Stats report failed (Safe Fail): $e");
    }
  }
}
