import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../config/buyer_config.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import '../domain/video_model.dart';


final videoSyncServiceProvider = Provider<VideoSyncService>((ref) {
  return VideoSyncService(ref);
});

class VideoSyncService {
  final Ref _ref;
  static const String _boxName = 'videos_box';
  static const String _metaBoxName = 'sync_meta_box';
  static const String _lastSyncKey = 'last_sync_time';

  
  
  
  
  static const String _officialRulesUrl = BuyerConfig.appConfigUrl;
  
  
  static const String _internalSystemKey = BuyerConfig.appSecretKey;
  
  
  static final _iv = encrypt.IV.fromUtf8('FixedIV123456789');

  
  bool _isActivated = false;
  List<dynamic> _apiSources = [];
  Map<String, dynamic> _selectors = {};

  bool _isSyncing = false;
  bool get isSyncing => _isSyncing;

  
  final StreamController<double> _progressController = StreamController<double>.broadcast();
  Stream<double> get progressStream => _progressController.stream;
  
  final ValueNotifier<int> dataVersion = ValueNotifier(0);
  
  
  final _updateController = StreamController<void>.broadcast();
  Stream<void> get onDataUpdated => _updateController.stream;

  VideoSyncService(this._ref);

  
  Future<bool> init() async {
    
    if (BuyerConfig.prefilledLicenseKey.isNotEmpty) {
      print("检测到预填 Key，正在验证...");
      final success = await activate(BuyerConfig.prefilledLicenseKey);
      if (success) return true;
    }

    
    final prefs = await SharedPreferences.getInstance();
    final localKey = prefs.getString('license_key');
    if (localKey != null && localKey.isNotEmpty) {
      return await activate(localKey);
    }

    return false;
  }

  
  Future<bool> activate(String userLicenseKey) async {
    try {
      
      
      List<String> candidates = [_officialRulesUrl];
      
      
      if (_officialRulesUrl.contains('github.com') || _officialRulesUrl.contains('githubusercontent.com')) {
         candidates.add('https://mirror.ghproxy.com/$_officialRulesUrl'); 
         candidates.add('https://ghproxy.net/$_officialRulesUrl');        
      }

      http.Response? response;
      
      
      for (var url in candidates) {
         try {
           print("Attempting to download config from: $url");
           final res = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 10)); 
           if (res.statusCode == 200) {
              response = res;
              print("✅ Download Success from: $url");
              break; 
           } else {
              print("⚠️ HTTP Error ${res.statusCode} from $url");
           }
         } catch (e) {
           print("⚠️ Connection Failed for $url: $e");
         }
      }

      if (response == null || response.statusCode != 200) {
        print("❌ All download attempts failed.");
        return false;
      }

      
      
      String keyStr = _internalSystemKey;
      if (keyStr.length > 32) keyStr = keyStr.substring(0, 32);
      if (keyStr.length < 32) keyStr = keyStr.padRight(32, '0');

      final key = encrypt.Key.fromUtf8(keyStr);
      final encrypter = encrypt.Encrypter(encrypt.AES(key));
      
      
      final encryptedData = response.body.trim().replaceAll('\n', '');
      final decrypted = encrypter.decrypt64(encryptedData, iv: _iv);
      
      
      final json = jsonDecode(decrypted);
      if (json is! Map) throw Exception("Config 格式错误");

      
      List<dynamic> whitelist = json['whitelist'] ?? [];

      
      if (!whitelist.contains(userLicenseKey)) {
        print("🚫 激活失败：授权码 [$userLicenseKey] 不在白名单内！");
        return false;
      }

      
      
      _apiSources = json['api_sources'] ?? [];
      _selectors = Map<String, dynamic>.from(json); 
      
      
      await _filterBlockedSources();
      
      
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('license_key', userLicenseKey);

      _isActivated = true;
      print("✅ 激活成功！欢迎客户: $userLicenseKey. 有效资源站: ${_apiSources.length}");
      return true;

    } catch (e) {
      print("❌ 激活过程出错: $e");
      return false;
    }
  }

  
  bool isSourceBlocked(String identifier) {
     
     
     
     
     if (identifier.contains('拉黑') || identifier.contains('加白') || identifier.contains('屏蔽') || identifier.contains('客服')) {
        return true;
     }
     return false; 
  }
  
  
  Future<void> cleanDeadLineVideos(String blockedName) async {
     
     Future.microtask(() async {
        try {
           final box = await Hive.openBox<Video>(_boxName);
           final keysToDelete = <dynamic>[];
           
           for (var key in box.keys) {
              final v = box.get(key);
              if (v == null) continue;
              
              if (v.vodPlayFrom != null && v.vodPlayFrom!.contains(blockedName)) {
                  keysToDelete.add(key);
              }
           }
           
           if (keysToDelete.isNotEmpty) {
              await box.deleteAll(keysToDelete);
              print("🧹 [Cleanup] Removed ${keysToDelete.length} videos from dead line: $blockedName");
           }
        } catch (e) {
           print("Cleanup error: $e");
        }
     });
  }

  Future<void> _filterBlockedSources() async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonStr = prefs.getString('source_blacklist');
    if (jsonStr == null) return;
    
    try {
      final Map<String, dynamic> blacklist = jsonDecode(jsonStr);
      final now = DateTime.now().millisecondsSinceEpoch;
      final newBlacklist = <String, dynamic>{};
      
      final sourcesToRemove = <String>{};

      blacklist.forEach((url, expireTime) {
         if (expireTime > now) {
            newBlacklist[url] = expireTime;
            sourcesToRemove.add(url);
         }
      });
      
      
      await prefs.setString('source_blacklist', jsonEncode(newBlacklist));
      
      
      if (sourcesToRemove.isNotEmpty) {
         print("🚫 [Shield] Removing blocked sources: $sourcesToRemove");
         _apiSources.removeWhere((s) {
            final url = s['url'];
            return sourcesToRemove.contains(url);
         });
      }
    } catch (e) {
      print("Blacklist filter error: $e");
    }
  }

  Future<void> _blacklistSource(String url) async {
    final prefs = await SharedPreferences.getInstance();
    final String? jsonStr = prefs.getString('source_blacklist');
    final Map<String, dynamic> blacklist = jsonStr != null ? jsonDecode(jsonStr) : {};
    
    
    final expireTime = DateTime.now().millisecondsSinceEpoch + (12 * 3600 * 1000);
    blacklist[url] = expireTime;
    
    await prefs.setString('source_blacklist', jsonEncode(blacklist));
    print("🛡️ [Shield] Source added to blacklist (12h): $url");
  }

  
  
  Future<void> checkAndSync() async {
    if (!_isActivated || _isSyncing) return;

    final metaBox = await Hive.openBox(_metaBoxName);
    final lastSync = metaBox.get(_lastSyncKey) as int? ?? 0;
    final now = DateTime.now().millisecondsSinceEpoch;

    
    if (lastSync == 0) {
      await _startSync(pages: 3, isInitial: true); 
      startFullCrawl();
    } else if (now - lastSync > 8 * 3600 * 1000) {
      await _startSync(pages: 5, isInitial: false); 
      startFullCrawl();
    } else {
       startFullCrawl();
    }
  }

  
  Future<void> performCleanup() async {
    print("🧹 [System] Starting cleanup task...");
    
    
    try {
       await DefaultCacheManager().emptyCache();
       print("🚀 [System] Image cache cleared.");
    } catch (e) {
       print("Cache clear error: $e");
    }

    
    final box = await Hive.openBox<Video>(_boxName);
    if (box.isEmpty) {
       print("✨ [System] Database is clean (Empty).");
       return;
    }

    final now = DateTime.now();
    final keysToDelete = <dynamic>[];
    
    int scanned = 0;
    
    for (var key in box.keys) {
       final v = box.get(key);
       if (v == null) continue;
       scanned++;
       
       bool shouldDelete = false;
       
       
       if (v.vodName.contains('拉黑') || 
           v.vodName.contains('加白') || 
           v.vodName.contains('屏蔽') || 
           v.vodName.contains('客服')) {
           shouldDelete = true;
       }
       
       
       
       if (!shouldDelete && v.vodTime != null && v.vodTime!.isNotEmpty) {
          try {
             
             String timeStr = v.vodTime!;
             if (!timeStr.contains('T') && timeStr.contains(' ')) {
                timeStr = timeStr.replaceFirst(' ', 'T');
             }
             
             final time = DateTime.tryParse(timeStr);
             if (time != null) {
                final diff = now.difference(time).inHours;
                if (diff > 48) {
                   shouldDelete = true;
                }
             }
          } catch (_) {}
       }
       
       if (shouldDelete) {
          keysToDelete.add(key);
       }
    }
    
    if (keysToDelete.isNotEmpty) {
       await box.deleteAll(keysToDelete);
       print("🧹 [System] Purged ${keysToDelete.length} stale/invalid records from $scanned total.");
    } else {
       print("✨ [System] Database is clean (Scanned $scanned items).");
    }
  }

  Future<void> startFullCrawl() async {
     if (!_isActivated || _isSyncing) return;
     _isSyncing = true;
     
     
     await performCleanup();
     
     
     await syncCategories();
     
     final metaBox = await Hive.openBox(_metaBoxName);
     int startPage = metaBox.get('last_synced_page', defaultValue: 1);
     const int targetPage = 5000; 
     
     try {
       final box = await Hive.openBox<Video>(_boxName);
       
       for (int i = startPage; i <= targetPage; i++) {
         try {
           if (i % 10 == 0) await Future.delayed(const Duration(milliseconds: 500)); 
           
           final videos = await _fetchPageWithFailover(i);
           if (videos.isEmpty) break; 

           final Map<dynamic, Video> entries = {};
           for (var v in videos) entries[v.vodId] = v;
           await box.putAll(entries);
           
           dataVersion.value++;
           _updateController.add(null); 
           _progressController.add(i / targetPage); 
           
           await metaBox.put('last_synced_page', i + 1);
           
         } catch (e) {
           print("Crawl page $i failed: $e");
         }
       }
     } catch (e) {
       print("Full Crawl Error: $e");
     } finally {
       _isSyncing = false;
       _progressController.add(1.0);
     }
  }

  Future<void> _startSync({required int pages, required bool isInitial}) async {
    if (!_isActivated) return;
    _isSyncing = true;
    _progressController.add(0.01);

    try {
      final box = await Hive.openBox<Video>(_boxName);
      
      for (int i = 1; i <= pages; i++) {
         try {
           final videos = await _fetchPageWithFailover(i);
           if (videos.isEmpty) break;

           
           bool allExistingAndSame = true;
           if (!isInitial) {
             for (var v in videos) {
               if (!box.containsKey(v.vodId)) {
                 allExistingAndSame = false; 
                 continue; 
               }
               final existing = box.get(v.vodId);
               if (existing == null || existing.vodTime != v.vodTime) {
                 allExistingAndSame = false;
               }
             }
             if (allExistingAndSame) break; 
           }

           final Map<dynamic, Video> entries = {};
           for (var v in videos) entries[v.vodId] = v;
           await box.putAll(entries);
           
           dataVersion.value++;
           _updateController.add(null);
           _progressController.add(i / pages);
           
         } catch (e) {
           print("Sync page $i failed: $e");
         }
      }
      final metaBox = await Hive.openBox(_metaBoxName);
      await metaBox.put(_lastSyncKey, DateTime.now().millisecondsSinceEpoch);
    } catch (e) {
      print("Sync error: $e");
    } finally {
      _isSyncing = false;
      _progressController.add(1.0); 
    }
  }

  
  Future<List<Video>> _fetchPageWithFailover(int page) async {
    for (var source in _apiSources) {
      final url = source['url'];
      if (url == null) continue;

      try {
        final uri = Uri.parse(url).replace(queryParameters: {
          'ac': 'detail',
          'pg': page.toString(),
        });

        final response = await http.get(uri).timeout(const Duration(seconds: 10));
        
        
        if (response.statusCode == 403 || response.statusCode == 404) {
            throw Exception("Source Blocked (HTTP ${response.statusCode})");
        }
        
        if (response.statusCode == 200) {
          
          final parseData = ParseData(response.body, _selectors);
          return await compute(parseVideosInWorker, parseData);
        }
      } catch (e) {
        print("⚠️ Source failed (${source['name']}): $e. Switching to next...");
        
        
        final err = e.toString();
        if (err.contains('Source Blocked') ||  
            err.contains('Connection refused') || 
            err.contains('Connection reset') || 
            err.contains('ClientException')) { 
              
           await _blacklistSource(url);
        }
        
        continue; 
      }
    }
    return [];
  }

  
  Future<void> syncCategories() async {
    if (!_isActivated) return;

    for (var source in _apiSources) {
       final url = source['url'];
       if (url == null) continue;
       
       try {
         final uri = Uri.parse(url).replace(queryParameters: {
            'ac': 'list',
            'at': 'json',
         });
         
         final response = await http.get(uri).timeout(const Duration(seconds: 10));
         if (response.statusCode == 200) {
            final List<dynamic> jsonList = await compute(parseCategoriesInWorker, response.body);
            final box = await Hive.openBox('category_box');
            await box.clear();
            await box.put('all_categories', jsonList);
            return; 
         }
       } catch (e) {
         continue;
       }
    }
  }

  
  Future<void> fetchWithFilters({
    String? typeId,
    String? keyword,
    String? year,
    String? region,
    int page = 1,
  }) async {
    if (!_isActivated) return;

    for (var source in _apiSources) {
        final url = source['url'];
        if (url == null) continue;
        
        try {
           final Map<String, String> params = {
              'ac': 'detail',
              'pg': page.toString(),
           };
           if (typeId != null) params['t'] = typeId;
           if (keyword != null) params['wd'] = keyword;
           
           final uri = Uri.parse(url).replace(queryParameters: params);
           final response = await http.get(uri).timeout(const Duration(seconds: 10));
           
           if (response.statusCode == 200) {
               final parseData = ParseData(response.body, _selectors);
               final videos = await compute(parseVideosInWorker, parseData);
               
               if (videos.isNotEmpty) {
                   final box = await Hive.openBox<Video>(_boxName);
                   final Map<dynamic, Video> entries = {};
                   for (var v in videos) entries[v.vodId] = v;
                   await box.putAll(entries);
                   
                   dataVersion.value++;
                   _updateController.add(null);
               }
               return; 
           }
        } catch (e) {
           continue;
        }
    }
  }

  
  Future<List<Video>> getVideos({
     int offset = 0, 
     int limit = 18, 
     String? typeId,
     String? keyword,
     String? year,
     String? region,
     String sort = 'latest', 
  }) async {
     final box = await Hive.openBox<Video>(_boxName);
     Iterable<Video> values = box.values;
     
     
     var filtered = values.where((v) {
        bool match = true;
        if (typeId != null && v.typeId.toString() != typeId) match = false;
        if (match && keyword != null && v.vodName.toLowerCase().contains(keyword.toLowerCase()) == false) match = false;
        if (match && year != null && year != 'All' && year != '全部' && v.vodYear != year) match = false;
        if (match && region != null && region != 'All' && region != '全部' && v.vodArea != region) match = false;
        return match;
     }).toList();
     
     
     if (sort == 'hottest') {
        filtered.sort((a, b) => (b.vodHits ?? 0).compareTo(a.vodHits ?? 0));
     } else {
        
        filtered.sort((a, b) => (b.vodTime ?? '').compareTo(a.vodTime ?? '')); 
     }

     return filtered.skip(offset).take(limit).toList();
  }
}


class ParseData {
  final String jsonString;
  final Map<String, dynamic> selectors;
  ParseData(this.jsonString, this.selectors);
}

List<Video> parseVideosInWorker(ParseData data) {
  try {
    final json = jsonDecode(data.jsonString);
    if (json is Map && json.containsKey('list')) {
       final list = json['list'] as List;
       final videos = <Video>[];
       
       int invalidCount = 0;
       
       for (var e in list) {
          final v = Video.fromJson(e);
          
          
          final name = v.vodName;
          if (name.contains('拉黑') || name.contains('加白') || name.contains('客服') || name.contains('屏蔽')) {
             invalidCount++;
          }
          
          videos.add(v);
       }
       
       
       if (invalidCount >= 3) {
          throw Exception("⚠️ Source Blocked (Content Poisoning Detected). Triggering Failover...");
       }
       
       return videos;
    }
    return [];
  } catch (e) {
    
    if (e.toString().contains('Source Blocked')) rethrow;
    return [];
  }
}

List<dynamic> parseCategoriesInWorker(String jsonString) {
  try {
    final json = jsonDecode(jsonString);
    return json['class'] as List; 
  } catch (e) {
    return [];
  }
}