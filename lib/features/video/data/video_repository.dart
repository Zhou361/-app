import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive/hive.dart';
import '../../video/data/video_sync_service.dart';
import '../domain/video_model.dart';
import '../domain/category_model.dart';

final videoRepositoryProvider = Provider<VideoRepository>((ref) {
  return VideoRepository(ref);
});

class VideoRepository {
  final Ref _ref;

  VideoRepository(this._ref);

  
  
  
  Future<List<CategoryModel>> fetchCategories() async {
    final box = await Hive.openBox('category_box');
    final rawList = box.get('all_categories'); 
    
    if (rawList == null || rawList is! List || rawList.isEmpty) return _getDefaultCategories();
    
    
    final List<CategoryModel> allRaw = rawList
        .map((e) => CategoryModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();
    
    
    
    final List<CategoryModel> roots = allRaw.where((c) => c.typePid == '0' || c.typePid == 0 || c.typePid == '0.0').toList();
    
    
    final List<CategoryModel> subCategories = allRaw.where((c) => c.typePid != '0' && c.typePid != 0 && c.typePid != '0.0').toList();

    
    for (var root in roots) {
      root.subGenres = subCategories
          .where((sub) => sub.typePid == root.typeId)
          .toList();
          
      
      if (root.subGenres.isEmpty) {
        root.subGenres = [CategoryModel(typeId: root.typeId, typeName: "全部", typePid: root.typeId)];
      }
    }
    
    if (roots.isEmpty) return _getDefaultCategories();

    return roots; 
  }
  
  List<CategoryModel> _getDefaultCategories() {
      return [
        CategoryModel(typeId: '1', typeName: '电影', typePid: '0', subGenres: [
           CategoryModel(typeId: '6', typeName: '动作片', typePid: '1'),
           CategoryModel(typeId: '7', typeName: '喜剧片', typePid: '1'),
           CategoryModel(typeId: '8', typeName: '爱情片', typePid: '1'),
           CategoryModel(typeId: '9', typeName: '科幻片', typePid: '1'),
           CategoryModel(typeId: '10', typeName: '恐怖片', typePid: '1'),
           CategoryModel(typeId: '11', typeName: '剧情片', typePid: '1'),
           CategoryModel(typeId: '12', typeName: '战争片', typePid: '1'),
        ]),
        CategoryModel(typeId: '2', typeName: '连续剧', typePid: '0', subGenres: [
           CategoryModel(typeId: '13', typeName: '国产剧', typePid: '2'),
           CategoryModel(typeId: '14', typeName: '港台剧', typePid: '2'),
           CategoryModel(typeId: '15', typeName: '日韩剧', typePid: '2'),
           CategoryModel(typeId: '16', typeName: '欧美剧', typePid: '2'),
        ]),
        CategoryModel(typeId: '3', typeName: '综艺', typePid: '0', subGenres: []),
        CategoryModel(typeId: '4', typeName: '动漫', typePid: '0', subGenres: []),
     ];
  }

  
  
  
  Future<void> ensureVideos({
    String? typeId, 
    String? keyword,
    String? year,
    String? region,
  }) async {
    final syncService = _ref.read(videoSyncServiceProvider);
    
    
    final localList = await syncService.getVideos(
      limit: 10,
      typeId: typeId,
      keyword: keyword,
      year: year,
      region: region,
    );

    
    if (localList.length < 5) {
      print("🚀 [Antigravity] 正在为筛选条件渗透抓取数据...");
      await syncService.fetchWithFilters(
        typeId: typeId,
        keyword: keyword,
        year: year,
        region: region,
        page: 1, 
      );
    }
  }

  
  
  
  Future<List<Video>> fetchLocalVideos({
    int offset = 0,
    int limit = 30,
    String? typeId,
    String? keyword,
    String? year,
    String? region,
    String sort = 'latest',
  }) async {
    final syncService = _ref.read(videoSyncServiceProvider);
    return syncService.getVideos(
      offset: offset,
      limit: limit,
      typeId: typeId,
      keyword: keyword,
      year: year,
      region: region,
      sort: sort,
    );
  }

  
  Future<VideoListResponse> fetchVideos({
    int offset = 0, 
    int limit = 18, 
    String? typeId, 
    String? keyword,
    String? year,
    String? region,
    String sort = 'latest',
  }) async {
    final list = await fetchLocalVideos(
      offset: offset,
      limit: limit,
      typeId: typeId,
      keyword: keyword,
      year: year,
      region: region,
      sort: sort,
    );
    return VideoListResponse(list: list, page: 1, total: 9999);
  }
}