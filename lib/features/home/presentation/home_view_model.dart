import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../video/data/video_repository.dart';
import '../../video/data/video_sync_service.dart';
import '../../video/domain/video_model.dart';
import '../../video/domain/category_model.dart';

final homeViewModelProvider = StateNotifierProvider<HomeViewModel, HomeState>((ref) {
  return HomeViewModel(ref.read(videoRepositoryProvider), ref);
});

class HomeState {
  
  final List<Video> videoList;
  final bool hasMore;
  final bool isLoading;
  
  
  final List<CategoryModel> categoryList;
  
  
  final String selectedCategory; 
  final String selectedGenre;    
  final String selectedRegion;   
  final String selectedYear;     
  final String? searchKeyword;
  final String selectedSort;     

  HomeState({
    this.videoList = const [],
    this.hasMore = true,
    this.isLoading = false,
    this.categoryList = const [],
    this.selectedCategory = '精选', 
    this.selectedGenre = '全部',
    this.selectedRegion = '全部',
    this.selectedYear = '全部',
    this.searchKeyword,
    this.selectedSort = 'latest',
  });

  factory HomeState.initial() => HomeState();

  HomeState copyWith({
    List<Video>? videoList,
    bool? hasMore,
    bool? isLoading,
    List<CategoryModel>? categoryList,
    String? selectedCategory,
    String? selectedGenre,
    String? selectedRegion,
    String? selectedYear,
    String? searchKeyword,
    String? selectedSort,
  }) {
    return HomeState(
      videoList: videoList ?? this.videoList,
      hasMore: hasMore ?? this.hasMore,
      isLoading: isLoading ?? this.isLoading,
      categoryList: categoryList ?? this.categoryList,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedGenre: selectedGenre ?? this.selectedGenre,
      selectedRegion: selectedRegion ?? this.selectedRegion,
      selectedYear: selectedYear ?? this.selectedYear,
      searchKeyword: searchKeyword ?? this.searchKeyword,
      selectedSort: selectedSort ?? this.selectedSort,
    );
  }
}

class HomeViewModel extends StateNotifier<HomeState> {
  final VideoRepository _repository;
  final Ref _ref;
  Timer? _heartbeatTimer;
  
  HomeViewModel(this._repository, this._ref) : super(HomeState.initial()) {
    _initData();
    
    _startHeartbeat();
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    super.dispose();
  }

  void _startHeartbeat() {
    
    _heartbeatTimer?.cancel();
    
    
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 5), (timer) async {
      
      
      
      if (state.isLoading) return;

      try {
        
        
        final typeId = _resolveTypeId();
        final latestInDb = await _repository.fetchLocalVideos(
           limit: 1,
           typeId: typeId, 
           keyword: state.searchKeyword,
           year: state.selectedYear, 
           region: state.selectedRegion,
           sort: state.selectedSort
        );
        
        if (latestInDb.isEmpty) return;
        
        
        final currentTopId = state.videoList.isNotEmpty ? state.videoList.first.vodId : '';
        
        
        
        if (latestInDb.first.vodId != currentTopId) {
          print("💓 [Heartbeat] New data found! Silent Refresh...");
          
          
          final newTopList = await _repository.fetchLocalVideos(
             limit: 30,
             typeId: typeId,
             keyword: state.searchKeyword,
             year: state.selectedYear, 
             region: state.selectedRegion,
             sort: state.selectedSort
          );
          
          
          state = state.copyWith(videoList: newTopList);
        }
      } catch (e) {
        print("Heartbeat Error: $e");
      }
    });
  }

  Future<void> _initData() async {
    
    var categories = await _repository.fetchCategories();
    
    
    if (categories.isEmpty) {
       await _ref.read(videoSyncServiceProvider).syncCategories();
       categories = await _repository.fetchCategories();
    }
    
    
    final featured = CategoryModel(typeId: '', typeName: '精选', typePid: '0');
    final finalList = [featured, ...categories];
    
    state = state.copyWith(categoryList: finalList);
    
    
    refresh();
  }
  
  
  String? _resolveTypeId() {
    if (state.selectedCategory == '精选') return null;
    
    
    final category = state.categoryList.firstWhere(
      (c) => c.typeName == state.selectedCategory,
      orElse: () => CategoryModel(typeId: '', typeName: '', typePid: ''),
    );
    
    if (category.typeId.isEmpty) return null; 

    
    if (state.selectedGenre != '全部' && category.subGenres.isNotEmpty) {
       final genre = category.subGenres.firstWhere(
         (g) => g.typeName == state.selectedGenre,
         orElse: () => CategoryModel(typeId: '', typeName: '', typePid: ''),
       );
       if (genre.typeId.isNotEmpty) return genre.typeId;
    }
    
    return category.typeId;
  }

  
  Future<void> refresh() async {
    
    state = state.copyWith(isLoading: true, hasMore: true);
    
    final typeId = _resolveTypeId();

    try {
      
      await _repository.ensureVideos(
        typeId: typeId,
        keyword: state.searchKeyword,
        year: state.selectedYear,
        region: state.selectedRegion,
      );
      
      
      final response = await _repository.fetchVideos(
         offset: 0,
         limit: 30,
         typeId: typeId,
         keyword: state.searchKeyword,
         year: state.selectedYear,
         region: state.selectedRegion,
         sort: state.selectedSort,
      );
      
      state = state.copyWith(
         isLoading: false,
         videoList: response.list,
         hasMore: response.list.length >= 30,
      );
      
    } catch (e) {
      print("Refresh Error: $e");
      state = state.copyWith(isLoading: false);
    }
  }

  
  Future<void> loadMore() async {
    if (state.isLoading || !state.hasMore) return;
    
    int currentOffset = state.videoList.length;
    final typeId = _resolveTypeId();
    
    try {
      final response = await _repository.fetchVideos(
         offset: currentOffset,
         limit: 30,
         typeId: typeId,
         keyword: state.searchKeyword,
         year: state.selectedYear,
         region: state.selectedRegion,
         
         
      );
      
      final newVideos = response.list;
      if (newVideos.isEmpty) {
        state = state.copyWith(hasMore: false);
      } else {
        final currentIds = state.videoList.map((e) => e.vodId).toSet();
        final uniqueNew = newVideos.where((v) => !currentIds.contains(v.vodId)).toList();
        
        state = state.copyWith(
           videoList: [...state.videoList, ...uniqueNew],
           hasMore: newVideos.length >= 30,
        );
      }
    } catch (e) {
      print("LoadMore Error: $e");
    }
  }

  
  List<String> getAvailableGenres() {
     if (state.selectedCategory == '精选') return [];
     
     final category = state.categoryList.firstWhere(
       (c) => c.typeName == state.selectedCategory,
       orElse: () => CategoryModel(typeId: '', typeName: '', typePid: ''),
     );
     
     if (category.typeId.isEmpty) return [];
     
     return category.subGenres.map((e) => e.typeName).toList();
  }

  void search(String keyword) {
    state = state.copyWith(
       searchKeyword: keyword,
       selectedCategory: '精选',
       selectedGenre: '全部',
       selectedRegion: '全部',
       selectedYear: '全部',
    );
    refresh();
  }

  void setCategory(String label) {
    if (label != state.selectedCategory) {
       state = state.copyWith(
          selectedCategory: label,
          selectedGenre: '全部', 
          searchKeyword: '',
       );
       refresh();
    }
  }

  void setGenre(String label) {
    if (label != state.selectedGenre) {
       state = state.copyWith(selectedGenre: label);
       refresh();
    }
  }

  void setFilter({String? region, String? year}) {
    state = state.copyWith(
      selectedRegion: region ?? state.selectedRegion,
      selectedYear: year ?? state.selectedYear,
    );
    refresh();
  }

  void setSort(String sortType) {
    
    if (sortType != state.selectedSort) {
      state = state.copyWith(selectedSort: sortType);
      refresh();
    }
  }
}
