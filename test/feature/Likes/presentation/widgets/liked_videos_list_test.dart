import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stream_pro/core/routing/app_routes.dart';
import 'package:stream_pro/core/theme/app_themes.dart';
import 'package:stream_pro/feature/Likes/domain/entities/channel_entity.dart';
import 'package:stream_pro/feature/Likes/domain/entities/liked_video_item_entity.dart';
import 'package:stream_pro/feature/Likes/domain/entities/video_entity.dart';
import 'package:stream_pro/feature/Likes/presentation/widgets/liked_videos_list.dart';
import 'package:stream_pro/feature/video_details/presentation/args/video_details_args.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_cubit.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_state.dart';
import 'package:stream_pro/generated/l10n.dart';

class MockWatchLaterButtonCubit extends MockCubit<WatchLaterButtonState>
    implements WatchLaterButtonCubit {}

const testVideoId = 'video-123';
const testChannelId = 'channel-123';
const testVideoTitle = 'Flutter Widget Testing';
const testChannelTitle = 'Stream Pro Channel';

void main() {
  group('LikedVideosList', () {
    testWidgets('should navigate to video details when video is tapped', (
      tester,
    ) async {
      // Arrange
      await pumpLikedVideosList(tester, onRefresh: () async {});

      // Act
      await tester.tap(find.text(testVideoTitle));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Video ID: $testVideoId'), findsOneWidget);
    });

    testWidgets('should navigate to channel details when channel is tapped', (
      tester,
    ) async {
      // Arrange
      await pumpLikedVideosList(tester, onRefresh: () async {});

      // Act
      await tester.tap(find.text(testChannelTitle));
      await tester.pumpAndSettle();

      // Assert
      expect(find.text('Channel ID: $testChannelId'), findsOneWidget);
    });

    testWidgets('should call onRefresh when user pulls to refresh', (
      tester,
    ) async {
      // Arrange
      var refreshCallCount = 0;

      Future<void> onRefresh() async {
        refreshCallCount++;
      }

      await pumpLikedVideosList(tester, onRefresh: onRefresh);

      // Act
      await tester.drag(find.byType(ListView), const Offset(0, 350));

      await tester.pump();
      await tester.pumpAndSettle();

      // Assert
      expect(refreshCallCount, 1);
    });
  });
}

LikedVideoItemEntity createLikedVideoItem() {
  return LikedVideoItemEntity(
    id: 'liked-item-123',
    createdAt: DateTime.utc(2026, 12, 1),
    video: VideoEntity(
      id: testVideoId,
      createdAt: '2026-12-01T10:00:00Z',
      channel: const ChannelEntity(
        id: testChannelId,
        title: testChannelTitle,
        channelImageUrl: '',
      ),
      title: testVideoTitle,
      durationSeconds: 180,
      thumbnailUrl: '',
      views: 1500,
    ),
  );
}

Future<void> pumpLikedVideosList(
  WidgetTester tester, {
  required Future<void> Function() onRefresh,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(390, 844);

  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final watchLaterButtonCubit = MockWatchLaterButtonCubit();

  whenListen(
    watchLaterButtonCubit,
    const Stream<WatchLaterButtonState>.empty(),
    initialState: const WatchLaterButtonInitial(),
  );

  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(390, 844),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, _) {
        return BlocProvider<WatchLaterButtonCubit>.value(
          value: watchLaterButtonCubit,
          child: MaterialApp(
            locale: const Locale('en'),
            theme: AppThemes.getTheme(AppThemeType.light),
            localizationsDelegates: const [
              S.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: S.delegate.supportedLocales,
            onGenerateRoute: (settings) {
              if (settings.name == AppRoutes.videoDetails) {
                final args = settings.arguments as VideoDetailsArgs;

                return MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) => Scaffold(
                    body: Center(child: Text('Video ID: ${args.videoId}')),
                  ),
                );
              }

              if (settings.name == AppRoutes.channelDetails) {
                final channelId = settings.arguments as String;

                return MaterialPageRoute<void>(
                  settings: settings,
                  builder: (_) => Scaffold(
                    body: Center(child: Text('Channel ID: $channelId')),
                  ),
                );
              }

              return null;
            },
            home: Scaffold(
              body: LikedVideosList(
                items: [createLikedVideoItem()],
                onRefresh: onRefresh,
              ),
            ),
          ),
        );
      },
    ),
  );

  await tester.pumpAndSettle();
}
