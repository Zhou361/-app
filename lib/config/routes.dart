import 'package:go_router/go_router.dart';
import 'package:flutter/material.dart';
import '../features/common/splash_screen.dart';
import '../features/home/presentation/home_screen.dart';
import '../features/activation/presentation/activation_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/home',
      builder: (context, state) => const HomeScreen(),
    ),
    GoRoute(
      path: '/activation',
      builder: (context, state) => const ActivationScreen(),
    ),
  ],
);
