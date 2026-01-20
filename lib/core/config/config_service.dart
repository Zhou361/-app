import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:encrypt/encrypt.dart' as encrypt;
import '../../config/buyer_config.dart';
import 'app_config.dart';

final configServiceProvider = Provider<ConfigService>((ref) {
  return ConfigService(Dio());
});

final appConfigProvider = StateProvider<AppConfig?>((ref) => null);

class ConfigService {
  static const String _configUrl = BuyerConfig.appConfigUrl;
  static const String _boxName = 'app_config_box';
  static const String _key = 'cached_config';
  
  
  static final _iv = encrypt.IV.fromUtf8('FixedIV123456789');

  
  static const String _fallbackJson = '''
{
  "api_sources": [
    "https://api.tiankongapi.com/api.php/provide/vod/"
  ],
  "ads": {
    "splash": {"url": null, "duration": 0},
    "pre_roll": {"url": null},
    "detail": {"url": null}
  },
  "stats_config": {"stats_api": "", "stats_id": ""},
  "ui_config": {"home_grid_columns": 3},
  "player_config": {"buffer_duration": 300}
}
''';

  final Dio _dio;

  ConfigService(this._dio);

  Future<AppConfig?> init() async {
    try {
      final box = await Hive.openBox(_boxName);
      final cachedJson = box.get(_key);
      if (cachedJson != null) {
        return _parseConfigSafe(cachedJson);
      }
    } catch (e) {
      print('Config init failed: $e');
    }
    return null;
  }

  Future<AppConfig> fetchConfig() async {
    try {
      final response = await _dio.get(
        _configUrl,
        options: Options(
          responseType: ResponseType.plain, 
          sendTimeout: const Duration(seconds: 5),
          receiveTimeout: const Duration(seconds: 5),
        ),
      );

      String rawData = '';
      if (response.data is String) {
        rawData = (response.data as String).trim();
      } else {
        
        rawData = response.data.toString();
      }
      
      
      String decryptedData = rawData;
      try {
         
         String keyStr = BuyerConfig.appSecretKey;
         if (keyStr.length > 32) keyStr = keyStr.substring(0, 32);
         if (keyStr.length < 32) keyStr = keyStr.padRight(32, '0');
         
         final key = encrypt.Key.fromUtf8(keyStr);
         final encrypter = encrypt.Encrypter(encrypt.AES(key));
         
         
         final cleanData = rawData.replaceAll('\n', '').trim();
         decryptedData = encrypter.decrypt64(cleanData, iv: _iv);
         
      } catch (e) {
         print("Decryption failed (might be plain JSON?): $e");
         
         
      }

      final config = _parseConfigSafe(decryptedData);

      
      final box = await Hive.openBox(_boxName);
      await box.put(_key, decryptedData);

      return config;
    } catch (e) {
      print('Config fetch failed: $e');
      
      try {
        final box = await Hive.openBox(_boxName);
        final cachedJson = box.get(_key);
        if (cachedJson != null) {
          return _parseConfigSafe(cachedJson);
        }
      } catch (cacheError) {
        print('Cache failed: $cacheError');
      }

      
      return _parseConfigSafe(_fallbackJson);
    }
  }

  AppConfig _parseConfigSafe(String jsonString) {
    Map<String, dynamic> jsonMap;
    try {
      
      jsonMap = jsonDecode(jsonString);
    } catch (e) {
      print('JSON Decode Error: $e');
      jsonMap = {}; 
    }

    
    
    
    
    
    if (jsonMap['api_sources'] == null || (jsonMap['api_sources'] is! List)) {
      jsonMap['api_sources'] = ["https://api.tiankongapi.com/api.php/provide/vod/"];
    }

    
    if (jsonMap['ads'] == null) {
       jsonMap['ads'] = {
         "splash": {"url": null},
         "pre_roll": {"url": null},
         "detail": {"url": null}
       };
    }

    try {
      return AppConfig.fromJson(jsonMap);
    } catch (e) {
      print('AppConfig Parse Error: $e. Returning default.');
      
      
      
      
      
       return AppConfig.fromJson(jsonDecode(_fallbackJson));
    }
  }
}
