import 'package:json_annotation/json_annotation.dart';

part 'app_config.g.dart';

@JsonSerializable()
class AppConfig {
  @JsonKey(name: 'app_version')
  final String appVersion;
  
  @JsonKey(name: 'api_sources')
  final List<String> apiSources;

  @JsonKey(name: 'stats_config')
  final StatsConfig? statsConfig;

  @JsonKey(name: 'ads')
  final AdsConfig? ads;

  @JsonKey(name: 'ui')
  final UiConfig? ui;

  @JsonKey(name: 'player_config')
  final PlayerConfig? playerConfig;

  AppConfig({
    this.appVersion = '1.0.0',
    this.apiSources = const [],
    this.statsConfig,
    this.ads,
    this.ui,
    this.playerConfig,
  });

  factory AppConfig.fromJson(Map<String, dynamic> json) => _$AppConfigFromJson(json);
  Map<String, dynamic> toJson() => _$AppConfigToJson(this);
}

@JsonSerializable()
class StatsConfig {
  @JsonKey(name: 'stats_api')
  final String statsApi;
  
  @JsonKey(name: 'stats_id')
  final String statsId;

  StatsConfig({
    required this.statsApi,
    required this.statsId,
  });

  factory StatsConfig.fromJson(Map<String, dynamic> json) => _$StatsConfigFromJson(json);
  Map<String, dynamic> toJson() => _$StatsConfigToJson(this);
}

@JsonSerializable()
class AdsConfig {
  @JsonKey(name: 'splash')
  final AdUnit? splash;

  @JsonKey(name: 'pre_roll')
  final AdUnit? preRoll;

  @JsonKey(name: 'banner')
  final AdUnit? banner;

  @JsonKey(name: 'detail')
  final AdUnit? detail;

  AdsConfig({this.splash, this.preRoll, this.banner, this.detail});

  factory AdsConfig.fromJson(Map<String, dynamic> json) => _$AdsConfigFromJson(json);
  Map<String, dynamic> toJson() => _$AdsConfigToJson(this);
}

@JsonSerializable()
class AdUnit {
  final String? url;
  final String? target;
  final int? duration;

  bool get isEmpty => url == null || url!.isEmpty;

  AdUnit({this.url, this.target, this.duration});

  factory AdUnit.fromJson(Map<String, dynamic> json) => _$AdUnitFromJson(json);
  Map<String, dynamic> toJson() => _$AdUnitToJson(this);
}

@JsonSerializable()
class UiConfig {
  @JsonKey(name: 'show_category_a')
  final bool showCategoryA;
  
  @JsonKey(name: 'theme_color')
  final String themeColor;

  UiConfig({
    this.showCategoryA = true,
    this.themeColor = '#000000',
  });

  factory UiConfig.fromJson(Map<String, dynamic> json) => _$UiConfigFromJson(json);
  Map<String, dynamic> toJson() => _$UiConfigToJson(this);
}

@JsonSerializable()
class PlayerConfig {
  @JsonKey(name: 'buffer_duration')
  final int bufferDuration; 

  @JsonKey(name: 'user_agent')
  final String? userAgent;

  PlayerConfig({
    this.bufferDuration = 300,
    this.userAgent,
  });

  factory PlayerConfig.fromJson(Map<String, dynamic> json) => _$PlayerConfigFromJson(json);
  Map<String, dynamic> toJson() => _$PlayerConfigToJson(this);
}
