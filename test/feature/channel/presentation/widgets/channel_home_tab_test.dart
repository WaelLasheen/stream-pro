import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_widget.dart';
import 'package:stream_pro/core/shared/widgets/playlist_card/playlist_card_widget.dart';
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_widget.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_widget.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_home_tab_cubit/channel_home_tab_state.dart';
import 'package:stream_pro/generated/l10n.dart';
import 'channel_widget_test_helpers.dart';

void main() {
  late ChannelWidgetTestMocks mocks;

  setUp(() {
    mocks = ChannelWidgetTestMocks();
    mocks.stubActions();
  });

  group('Channel Home Tab', () {
    testWidgets(
      'should display videos and playlists when channel home is loaded',
      (tester) async {
        // Arrange
        final video = createChannelVideo('home-video');
        final playlist = createChannelPlaylist('home-playlist');

        final home = createChannelHome(videos: [video], playlists: [playlist]);

        // Act
        await pumpChannelScreen(
          tester,
          mocks: mocks,
          homeState: ChannelHomeTabLoadedState(home: home),
        );

        final homeKey = 'channel_home_$testChannelId';

        // Assert: video is displayed.
        expect(
          findInChannelTab(homeKey, find.byType(VideoCardWidget)),
          findsOneWidget,
        );
        expect(find.text(video.title), findsOneWidget);

        // Scroll until the playlist is visible.
        final scrollable = findChannelTabScrollable(homeKey);

        await tester.scrollUntilVisible(
          find.text(playlist.title),
          250,
          scrollable: scrollable,
        );

        expect(
          findInChannelTab(homeKey, find.byType(PlaylistCardWidget)),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'should display empty widget when channel has no videos or playlists',
      (tester) async {
        // Arrange
        final home = createChannelHome();
        final homeKey = 'channel_home_$testChannelId';

        // Act
        await pumpChannelScreen(
          tester,
          mocks: mocks,
          homeState: ChannelHomeTabLoadedState(home: home),
        );

        // Assert
        expect(
          findInChannelTab(homeKey, find.byType(AppEmptyWidget)),
          findsOneWidget,
        );

        expect(
          findInChannelTab(
            homeKey,
            find.text(S.current.noContentAvailableInThisChannelYet),
          ),
          findsOneWidget,
        );

        expect(
          findInChannelTab(homeKey, find.byType(VideoCardWidget)),
          findsNothing,
        );

        expect(
          findInChannelTab(homeKey, find.byType(PlaylistCardWidget)),
          findsNothing,
        );
      },
    );

    testWidgets('should display error and retry fetching channel home', (
      tester,
    ) async {
      // Arrange
      const errorMessage = 'Failed to load channel home';
      final homeKey = 'channel_home_$testChannelId';

      // Act
      await pumpChannelScreen(
        tester,
        mocks: mocks,
        homeState: const ChannelHomeTabErrorState(message: errorMessage),
      );

      // Assert
      expect(
        findInChannelTab(homeKey, find.byType(AppErrorWidget)),
        findsOneWidget,
      );
      expect(find.text(errorMessage), findsOneWidget);
      expect(find.text(S.current.retry), findsOneWidget);

      // Retry
      await tester.tap(find.text(S.current.retry));
      await tester.pump();

      verify(() => mocks.homeCubit.fetchChannelHome(testChannelId)).called(1);
    });
  });
}
