
class Video {
  final dynamic vodId; 
  
  final String vodName;
  
  final String vodPic;
  
  final String? vodRemarks;

  final String? vodArea;

  final String? vodYear;

  final String? vodContent;

  final dynamic typeId; 

  final String? typeName;

  final String? vodPlayUrl;
  
  final String? vodPlayFrom; 
  
  final String? vodTime; 
  
  final int? vodHits;

  Video({
    required this.vodId,
    required this.vodName,
    required this.vodPic,
    this.vodRemarks,
    this.vodArea,
    this.vodYear,
    this.vodContent,
    this.vodPlayUrl,
    this.vodPlayFrom, 
    this.typeId,
    this.typeName,
    this.vodTime,
    this.vodHits,
  });

  factory Video.fromJson(Map<String, dynamic> json) {
    return Video(
      vodId: json['vod_id'],
      vodName: json['vod_name'] as String? ?? '',
      vodPic: json['vod_pic'] as String? ?? '',
      vodRemarks: json['vod_remarks'] as String?,
      vodArea: json['vod_area'] as String?,
      vodYear: json['vod_year'] as String?,
      vodContent: json['vod_content'] as String?,
      vodPlayUrl: json['vod_play_url'] as String?,
      vodPlayFrom: json['vod_play_from'] as String?, 
      typeId: json['type_id'],
      typeName: json['type_name'] as String?,
      vodTime: json['vod_time'] as String?,
      vodHits: json['vod_hits'] is int ? json['vod_hits'] : int.tryParse(json['vod_hits']?.toString() ?? '0'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'vod_id': vodId,
      'vod_name': vodName,
      'vod_pic': vodPic,
      'vod_remarks': vodRemarks,
      'vod_area': vodArea,
      'vod_year': vodYear,
      'vod_content': vodContent,
      'vod_play_url': vodPlayUrl,
      'vod_play_from': vodPlayFrom, 
      'type_id': typeId,
      'type_name': typeName,
      'vod_time': vodTime,
      'vod_hits': vodHits,
    };
  }

  
  
  
  List<String> get sourceNames {
    if (vodPlayFrom == null || vodPlayFrom!.isEmpty) return [];
    return vodPlayFrom!.split('\$\$\$');
  }
  
  
  List<List<Episode>> get sourceGroups {
    if (vodPlayUrl == null || vodPlayUrl!.isEmpty) return [];
    
    
    final sourceSegments = vodPlayUrl!.split('\$\$\$');
    
    return sourceSegments.map((segment) {
        
        final rawSegments = segment.split('#');

        return rawSegments.map((seg) {
          
          final parts = seg.split('\$');
          String name;
          String url;

          if (parts.length >= 2) {
            name = parts[0];
            url = parts[1];
          } else {
            name = 'Play'; 
            url = parts[0];
          }
          return Episode(name: name, url: url);
        }).where((ep) => ep.url.isNotEmpty).toList();
    }).toList();
  }

  
  List<Episode> get episodes {
    if (sourceGroups.isEmpty) return [];
    return sourceGroups.first;
  }
}


class VideoListResponse {
  
  final List<Video> list;

  
  final int? total;

  
  final dynamic page; 

  VideoListResponse({this.list = const [], this.total, this.page});

  factory VideoListResponse.fromJson(Map<String, dynamic> json) {
     var listData = json['list'];
     List<Video> videos = [];
     if (listData is List) {
       videos = listData.map((e) => Video.fromJson(e as Map<String, dynamic>)).toList();
     }
     return VideoListResponse(
       list: videos,
       total: json['total'] as int?,
       page: json['page'],
     );
  }

  Map<String, dynamic> toJson() {
    return {
      'list': list.map((e) => e.toJson()).toList(),
      'total': total,
      'page': page,
    };
  }
}

class Episode {
  final String name;
  final String url;

  Episode({required this.name, required this.url});
}
