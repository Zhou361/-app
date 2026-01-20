

part of 'app_config.dart';





AppConfig _$AppConfigFromJson(Map<String, dynamic> json) => AppConfig(
  appVersion: json['app_version'] as String? ?? '1.0.0',
  apiSources:
      (json['api_sources'] as List<dynamic>?)
          ?.map((e) => e as String)
          .toList() ??
      const [],
  statsConfig: json['stats_config'] == null
      ? null
      : StatsConfig.fromJson(json['stats_config'] as Map<String, dynamic>),
  ads: json['ads'] == null
      ? null
      : AdsConfig.fromJson(json['ads'] as Map<String, dynamic>),
  ui: json['ui'] == null
      ? null
      : UiConfig.fromJson(json['ui'] as Map<String, dynamic>),
  playerConfig: json['player_config'] == null
      ? null
      : PlayerConfig.fromJson(json['player_config'] as Map<String, dynamic>),
);

Map<String, dynamic> _$AppConfigToJson(AppConfig instance) => <String, dynamic>{
  'app_version': instance.appVersion,
  'api_sources': instance.apiSources,
  'stats_config': instance.statsConfig,
  'ads': instance.ads,
  'ui': instance.ui,
  'player_config': instance.playerConfig,
};

StatsConfig _$StatsConfigFromJson(Map<String, dynamic> json) => StatsConfig(
  statsApi: json['stats_api'] as String,
  statsId: json['stats_id'] as String,
);

Map<String, dynamic> _$StatsConfigToJson(StatsConfig instance) =>
    <String, dynamic>{
      'stats_api': instance.statsApi,
      'stats_id': instance.statsId,
    };

AdsConfig _$AdsConfigFromJson(Map<String, dynamic> json) => AdsConfig(
  splash: json['splash'] == null
      ? null
      : AdUnit.fromJson(json['splash'] as Map<String, dynamic>),
  preRoll: json['pre_roll'] == null
      ? null
      : AdUnit.fromJson(json['pre_roll'] as Map<String, dynamic>),
  banner: json['banner'] == null
      ? null
      : AdUnit.fromJson(json['banner'] as Map<String, dynamic>),
  detail: json['detail'] == null
      ? null
      : AdUnit.fromJson(json['detail'] as Map<String, dynamic>),
);

Map<String, dynamic> _$AdsConfigToJson(AdsConfig instance) => <String, dynamic>{
  'splash': instance.splash,
  'pre_roll': instance.preRoll,
  'banner': instance.banner,
  'detail': instance.detail,
};

AdUnit _$AdUnitFromJson(Map<String, dynamic> json) => AdUnit(
  url: json['url'] as String?,
  target: json['target'] as String?,
  duration: (json['duration'] as num?)?.toInt(),
);

Map<String, dynamic> _$AdUnitToJson(AdUnit instance) => <String, dynamic>{
  'url': instance.url,
  'target': instance.target,
  'duration': instance.duration,
};

UiConfig _$UiConfigFromJson(Map<String, dynamic> json) => UiConfig(
  showCategoryA: json['show_category_a'] as bool? ?? true,
  themeColor: json['theme_color'] as String? ?? '#000000',
);

Map<String, dynamic> _$UiConfigToJson(UiConfig instance) => <String, dynamic>{
  'show_category_a': instance.showCategoryA,
  'theme_color': instance.themeColor,
};

PlayerConfig _$PlayerConfigFromJson(Map<String, dynamic> json) => PlayerConfig(
  bufferDuration: (json['buffer_duration'] as num?)?.toInt() ?? 300,
  userAgent: json['user_agent'] as String?,
);

Map<String, dynamic> _$PlayerConfigToJson(PlayerConfig instance) =>
    <String, dynamic>{
      'buffer_duration': instance.bufferDuration,
      'user_agent': instance.userAgent,
    };
