import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_details_cubit/channel_details_state.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_home_tab_cubit/channel_home_tab_state.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_videos_cubit/channel_videos_state.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_playlists_cubit/channel_playlists_state.dart';
import 'package:stream_pro/generated/l10n.dart';
import 'channel_widget_test_helpers.dart';

void main() {
  late ChannelWidgetTestMocks mocks;

  setUp(() {
    mocks = ChannelWidgetTestMocks();
    mocks.stubActions();
  });

  group('Channel Screen Tab Switching', () {
    testWidgets('should switch between Home, Videos, and Playlists tabs', (
      tester,
    ) async {
      // Arrange
      final homeVideo = createChannelVideo('home-video', title: 'Home Video');

      final channelVideo = createChannelVideo(
        'channel-video',
        title: 'Channel Video',
      );

      final playlist = createChannelPlaylist('channel-playlist');

      await pumpChannelScreen(
        tester,
        mocks: mocks,
        detailsState: ChannelDetailsLoadedState(
          details: createChannelDetails(),
        ),
        homeState: ChannelHomeTabLoadedState(
          home: createChannelHome(videos: [homeVideo]),
        ),
        videosState: ChannelVideosLoadedState(
          videos: createChannelVideosPage(items: [channelVideo]),
        ),
        playlistsState: ChannelPlaylistsLoadedState(
          playlists: createChannelPlaylistsPage(items: [playlist]),
        ),
      );

      final tabController = DefaultTabController.of(
        tester.element(find.byType(TabBar)),
      );

      // Initially Home should be selected.
      expect(tabController.index, 0);
      expect(find.text(homeVideo.title), findsOneWidget);

      // Act: switch to Videos.
      await openChannelTab(tester, S.current.videos);

      // Assert
      expect(tabController.index, 1);
      expect(find.text(channelVideo.title), findsOneWidget);

      // Act: switch to Playlists.
      await openChannelTab(tester, S.current.playlists);

      // Assert
      expect(tabController.index, 2);
      expect(find.text(playlist.title), findsOneWidget);

      // Act: return to Home.
      await openChannelTab(tester, S.current.home);

      // Assert
      expect(tabController.index, 0);
      expect(find.text(homeVideo.title), findsOneWidget);
    });
  });
}
