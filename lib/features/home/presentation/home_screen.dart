import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shimmer/shimmer.dart';
import 'package:hive_flutter/hive_flutter.dart'; 
import '../../video/domain/video_model.dart';
import '../../video/data/video_sync_service.dart';
import '../../../../core/services/analytics_service.dart';
import 'detail_screen.dart';
import 'home_view_model.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(analyticsServiceProvider).logAntiGravityAccess();
    });

    _scrollController.addListener(() {
      if (_scrollController.position.pixels >= _scrollController.position.maxScrollExtent - 500) {
        ref.read(homeViewModelProvider.notifier).loadMore();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }
  
  void _onSearch(String value) {
     if (value.trim().isEmpty) return;
     ref.read(homeViewModelProvider.notifier).search(value.trim());
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(homeViewModelProvider);
    final viewModel = ref.read(homeViewModelProvider.notifier);
    final availableGenres = viewModel.getAvailableGenres();
    
    if (state.searchKeyword == null || state.searchKeyword!.isEmpty) {
       if (_searchController.text.isNotEmpty) {
         _searchController.clear();
       }
    }

    return Scaffold(
      backgroundColor: Colors.black, 
      body: SafeArea(
        child: Column(
          children: [
            
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
              child: Row(
                children: [
                  
                  Image.asset(
                    'assets/images/logo.png',
                    height: 40,
                    errorBuilder: (ctx, err, stack) => const Text(
                      "红星", 
                      style: TextStyle(color: Color(0xFFE50914), fontSize: 24, fontWeight: FontWeight.bold)
                    ),
                  ),
                  const SizedBox(width: 16),
                  
                  
                  Expanded(
                    child: Container(
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.grey[900],
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: Colors.grey[800]!),
                      ),
                      child: TextField(
                        controller: _searchController,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        textInputAction: TextInputAction.search,
                        onSubmitted: _onSearch,
                        decoration: const InputDecoration(
                          hintText: "搜索精彩内容...",
                          hintStyle: TextStyle(color: Colors.grey, fontSize: 13),
                          prefixIcon: Icon(Icons.search, color: Colors.grey, size: 18),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(vertical: 0), 
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            
            StreamBuilder<double>(
              stream: ref.watch(videoSyncServiceProvider).progressStream,
              builder: (context, snapshot) {
                 if (snapshot.hasData && snapshot.data! < 1.0) {
                    return LinearProgressIndicator(
                      value: snapshot.data,
                      backgroundColor: Colors.transparent,
                      valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFE50914)),
                      minHeight: 2,
                    );
                 }
                 return const SizedBox.shrink();
              },
            ),

            
            Container(
              color: Colors.black,
              width: double.infinity,
              padding: const EdgeInsets.only(bottom: 8),
              child: Column(
                children: [
                   
                   _buildFilterRow(
                     context, ref, 
                     state.categoryList.map((e) => e.typeName).toList(), 
                     'Category', 
                     state.selectedCategory 
                   ),
                   
                   
                   _buildFilterRow(
                       context, ref, 
                       availableGenres.isEmpty ? [''] : availableGenres, 
                       'Genre',
                       state.selectedGenre
                   ),
                     
                   
                   _buildFilterRow(
                     context, ref, 
                     ['全部', '2026', '2025', '2024', '2023', '2022', '2021', '2020', '2019', '2018'], 
                     'Year', 
                     state.selectedYear
                   ),
                   
                   
                   _buildFilterRow(
                     context, ref, 
                     ['全部', '大陆', '香港', '台湾', '美国', '韩国', '日本', '泰国', '新加坡', '马来西亚', '印度', '英国', '法国', '加拿大', '西班牙', '俄罗斯', '其他'], 
                     'Region', 
                     state.selectedRegion
                   ),

                   
                   _buildFilterRow(
                     context, ref, 
                     ['最新影讯', '热度最高'], 
                     'Sort', 
                     state.selectedSort == 'latest' ? '最新影讯' : '热度最高'
                   ),
                ],
              ),
            ),

            
            Expanded(
              child: Stack(
                children: [
                  state.videoList.isEmpty && !state.isLoading
                  ? const Center(child: Text("暂无数据", style: TextStyle(color: Colors.grey)))
                  : Scrollbar( 
                      controller: _scrollController,
                      thumbVisibility: true,
                      thickness: 6.0,
                      radius: const Radius.circular(10),
                      child: RefreshIndicator(
                        onRefresh: () async {
                          await ref.read(homeViewModelProvider.notifier).refresh();
                        },
                        child: GridView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.all(12),
                          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3, 
                            childAspectRatio: 3 / 4.4, 
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 16,
                          ),
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: state.videoList.length + (state.hasMore ? 1 : 0),
                          itemBuilder: (context, index) {
                            if (index >= state.videoList.length) {
                               return const Center(child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFE50914)));
                            }
                            return _buildVideoCard(state.videoList[index]);
                          },
                        ),
                      ),
                  ),
                  
                  
                  if (state.isLoading && state.videoList.isEmpty)
                    Container(
                      color: Colors.black, 
                      child: const Center(
                        child: CircularProgressIndicator(color: Color(0xFFE50914)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFilterRow(BuildContext context, WidgetRef ref, List<String> items, String type, String selected) {
    return SizedBox(
      height: 30, 
      child: items.isEmpty || (items.length == 1 && items.first.isEmpty)
        ? Align(
            alignment: Alignment.centerLeft, 
            child: Padding(
              padding: const EdgeInsets.only(left: 16),
              child: Text("请先选择分类", style: TextStyle(color: Colors.grey[700], fontSize: 13)),
            )
          )
        : ListView.separated(
            scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: items.length,
        separatorBuilder: (_,__) => const SizedBox(width: 16),
        itemBuilder: (context, index) {
           final label = items[index];
           final isSelected = label == selected || (selected == 'All' && label == '全部'); 
           
           return GestureDetector(
             onTap: () {
                final val = label == '全部' ? 'All' : label;
                final viewModel = ref.read(homeViewModelProvider.notifier);
                
                if (type == 'Category') {
                   viewModel.setCategory(label);
                } else if (type == 'Genre') {
                   viewModel.setGenre(label);
                } else if (type == 'Region') {
                   viewModel.setFilter(region: val);
                } else if (type == 'Year') {
                   viewModel.setFilter(year: val);
                } else if (type == 'Sort') {
                   
                   final sortKey = label == '热度最高' ? 'hottest' : 'latest';
                   viewModel.setSort(sortKey);
                }
             },
             child: Column(
               mainAxisAlignment: MainAxisAlignment.center,
               children: [
                 Text(
                   label, 
                   style: TextStyle(
                     color: isSelected ? const Color(0xFFE50914) : Colors.grey, 
                     fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                     fontSize: 14,
                   )
                 ),
                 if (isSelected)
                   Container(
                     margin: const EdgeInsets.only(top: 2),
                     width: 12,
                     height: 2,
                     color: const Color(0xFFE50914),
                   )
               ],
             ),
           );
        },
      ),
    );
  }

  Widget _buildVideoCard(Video video) {
    return GestureDetector(
      onTap: () => _openVideo(context, video),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: CachedNetworkImage(
                    imageUrl: video.vodPic,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(color: Colors.grey[900]),
                    errorWidget: (_, __, ___) => Container(color: Colors.grey[900], child: const Icon(Icons.broken_image, color: Colors.white24)),
                  ),
                ),
                if (video.vodYear != null || video.vodRemarks != null)
                  Positioned(
                    top: 0,
                    right: 0,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: const BoxDecoration(
                        color: Colors.black54,
                        borderRadius: BorderRadius.only(bottomLeft: Radius.circular(8), topRight: Radius.circular(8)),
                      ),
                      child: Text(
                        video.vodRemarks ?? video.vodYear ?? '',
                        style: const TextStyle(color: Colors.white, fontSize: 10),
                      ),
                    ),
                  )
              ],
            ),
          ),
          const SizedBox(height: 6),
          Text(
            video.vodName,
            style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.normal),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            video.vodContent?.replaceAll(RegExp(r'<[^>]*>'), '') ?? video.vodArea ?? '',
            style: const TextStyle(color: Colors.grey, fontSize: 11),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        childAspectRatio: 3 / 4.4,
        crossAxisSpacing: 10,
        mainAxisSpacing: 16,
      ),
      itemCount: 9,
      itemBuilder: (_, __) => _buildShimmerItem(),
    );
  }

  Widget _buildShimmerItem() {
    return Column(
      children: [
        Expanded(
          child: Shimmer.fromColors(
            baseColor: Colors.grey[900]!,
            highlightColor: Colors.grey[800]!,
            child: Container(decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(8))),
          ),
        ),
        const SizedBox(height: 6),
        Container(height: 12, width: 60, color: Colors.grey[900]),
      ],
    );
  }

  void _openVideo(BuildContext context, Video video) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => DetailScreen(video: video)),
    );
  }
}
