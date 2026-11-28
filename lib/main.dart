import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:stream_pro/core/app_config/app_config_cubit.dart';
import 'package:stream_pro/core/app_config/app_config_state.dart';
import 'package:stream_pro/core/di/di.dart';
import 'package:stream_pro/core/live_error_logger/crashlytics_service.dart';
import 'package:stream_pro/core/routing/observers/app_route_observer.dart';
import 'package:stream_pro/core/routing/app_router.dart';
import 'package:stream_pro/core/routing/app_routes.dart';
import 'package:stream_pro/core/theme/app_themes.dart';
import 'package:stream_pro/generated/l10n.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await setUpLocators();

  FlutterError.onError = (FlutterErrorDetails details) {
    getIt<CrashlyticsService>().logFatal(
      details.exception,
      details.stack ?? StackTrace.current,
    );
  };

  PlatformDispatcher.instance.onError = (error, stack) {
    getIt<CrashlyticsService>().logFatal(error, stack);
    return true;
  };

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, _) {
        return BlocProvider(
          create: (_) => getIt<AppConfigCubit>(),
          child: BlocBuilder<AppConfigCubit, AppConfigState>(
            builder: (_, configState) {
              final isLightTheme =
                  configState.currentTheme == AppThemeType.light ||
                  configState.currentTheme == AppThemeType.green;

              return MaterialApp(
                title: 'Stream Pro',
                debugShowCheckedModeBanner: false,

                // 1. Theme Configuration
                theme: AppThemes.getTheme(configState.currentTheme),
                themeMode: isLightTheme ? ThemeMode.light : ThemeMode.dark,
                themeAnimationCurve: Curves.bounceInOut,
                themeAnimationDuration: Duration(milliseconds: 300),

                // 2. Localization Configuration
                localizationsDelegates: const [
                  S.delegate,
                  GlobalMaterialLocalizations.delegate,
                  GlobalWidgetsLocalizations.delegate,
                  GlobalCupertinoLocalizations.delegate,
                ],
                supportedLocales: S.delegate.supportedLocales,
                locale: configState.locale,

                // 3. Navigation & Routing
                navigatorKey: navigatorKey,
                onGenerateRoute: getIt<AppRouter>().onGenerateRoute,
                initialRoute: AppRoutes.splash,
                navigatorObservers: [routeObserver, routeHistoryObserver],
              );
            },
          ),
        );
      },
    );
  }
}
