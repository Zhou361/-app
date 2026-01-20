import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'features/video/data/video_adapter.dart';
import 'package:media_kit/media_kit.dart';
import 'core/config/config_service.dart';
import 'core/services/analytics_service.dart';
import 'config/routes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  
  await Hive.initFlutter();
  Hive.registerAdapter(VideoAdapter()); 
  
  
  await Hive.openBox('video_cache_box'); 
  await Hive.openBox('playback_history_box');
  

  
  MediaKit.ensureInitialized();

  runApp(const ProviderScope(child: MyApp()));
}

class MyApp extends ConsumerStatefulWidget {
  const MyApp({super.key});

  @override
  ConsumerState<MyApp> createState() => _MyAppState();
}

class _MyAppState extends ConsumerState<MyApp> {
  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    
    final configService = ref.read(configServiceProvider);
    final localConfig = await configService.init();
    
    if (localConfig != null) {
      ref.read(appConfigProvider.notifier).state = localConfig;
      
      if (localConfig.statsConfig != null) {
          ref.read(analyticsServiceProvider).logEvent();
      }
    }
    
    
    configService.fetchConfig().then((config) {
        ref.read(appConfigProvider.notifier).state = config;
        
        
        if (config.statsConfig != null) {
          ref.read(analyticsServiceProvider).logEvent();
        }
    });
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    
     
     
     
    return MaterialApp.router(
      title: 'Serverless Video App',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: Colors.black, 
        
        primaryColor: config?.ui?.themeColor != null 
            ? _parseColor(config!.ui!.themeColor) 
            : Colors.red, 
      ),
      routerConfig: appRouter, 
      debugShowCheckedModeBanner: false,
    );
  }

  Color _parseColor(String hex) {
     try {
       return Color(int.parse(hex.replaceFirst('#', '0xFF')));
     } catch (_) {
       return Colors.red;
     }
  }
}
