import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/shared/widgets/playlist_card/playlist_card_widget.dart';
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_widget.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_widget.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_playlists_cubit/channel_playlists_state.dart';
import 'package:stream_pro/generated/l10n.dart';
import 'channel_widget_test_helpers.dart';

void main() {
  late ChannelWidgetTestMocks mocks;

  setUp(() {
    mocks = ChannelWidgetTestMocks();
    mocks.stubActions();
  });

  group('Channel Playlists Tab', () {
    testWidgets('should display playlist cards when playlists are loaded', (
      tester,
    ) async {
      // Arrange
      final playlist = createChannelPlaylist('playlist-1');

      final playlists = createChannelPlaylistsPage(
        items: [playlist],
        hasNextPage: false,
      );

      final playlistsKey = 'channel_playlists_$testChannelId';

      // Act
      await pumpChannelScreen(
        tester,
        mocks: mocks,
        playlistsState: ChannelPlaylistsLoadedState(playlists: playlists),
      );

      await openChannelTab(tester, S.current.playlists);

      // Assert
      expect(
        findInChannelTab(playlistsKey, find.byType(PlaylistCardWidget)),
        findsOneWidget,
      );

      expect(find.text(playlist.title), findsOneWidget);
    });

    testWidgets('should display empty widget when channel has no playlists', (
      tester,
    ) async {
      // Arrange
      final playlists = createChannelPlaylistsPage(items: []);
      final playlistsKey = 'channel_playlists_$testChannelId';

      // Act
      await pumpChannelScreen(
        tester,
        mocks: mocks,
        playlistsState: ChannelPlaylistsLoadedState(playlists: playlists),
      );

      await openChannelTab(tester, S.current.playlists);

      // Assert
      expect(
        findInChannelTab(playlistsKey, find.byType(AppEmptyWidget)),
        findsOneWidget,
      );

      expect(
        findInChannelTab(playlistsKey, find.text(S.current.noPlaylistsFound)),
        findsOneWidget,
      );

      expect(
        findInChannelTab(playlistsKey, find.byType(PlaylistCardWidget)),
        findsNothing,
      );
    });

    testWidgets('should display initial error and retry fetching playlists', (
      tester,
    ) async {
      // Arrange
      const errorMessage = 'Failed to load channel playlists';
      final playlistsKey = 'channel_playlists_$testChannelId';

      // Act
      await pumpChannelScreen(
        tester,
        mocks: mocks,
        playlistsState: const ChannelPlaylistsErrorState(message: errorMessage),
      );

      await openChannelTab(tester, S.current.playlists);

      // Assert
      expect(
        findInChannelTab(playlistsKey, find.byType(AppErrorWidget)),
        findsOneWidget,
      );

      expect(find.text(errorMessage), findsOneWidget);
      expect(find.text(S.current.retry), findsOneWidget);

      // Retry
      await tester.tap(find.text(S.current.retry));
      await tester.pump();

      verify(
        () => mocks.playlistsCubit.fetchChannelPlaylists(testChannelId),
      ).called(1);
    });

    testWidgets(
      'should keep previous playlists and retry after pagination failure',
      (tester) async {
        // Arrange
        const errorMessage = 'Failed to load more playlists';

        final playlist = createChannelPlaylist('playlist-1');

        final previousPlaylists = createChannelPlaylistsPage(
          items: [playlist],
          pageNumber: 1,
          hasNextPage: true,
          totalCount: 20,
          totalPages: 2,
        );

        final playlistsKey = 'channel_playlists_$testChannelId';

        // Act
        await pumpChannelScreen(
          tester,
          mocks: mocks,
          playlistsState: ChannelPlaylistsErrorState(
            message: errorMessage,
            playlists: previousPlaylists,
          ),
        );

        await openChannelTab(tester, S.current.playlists);

        // Assert: previous results remain visible.
        expect(
          findInChannelTab(playlistsKey, find.byType(PlaylistCardWidget)),
          findsOneWidget,
        );

        expect(find.text(playlist.title), findsOneWidget);
        expect(find.text(errorMessage), findsOneWidget);
        expect(find.text(S.current.retry), findsOneWidget);

        // Retry pagination.
        await tester.ensureVisible(find.text(S.current.retry));
        await tester.pumpAndSettle();

        await tester.tap(find.text(S.current.retry));
        await tester.pump();

        verify(
          () => mocks.playlistsCubit.loadMorePlaylists(testChannelId),
        ).called(1);
      },
    );

    testWidgets(
      'should request more playlists when scrolling near the end of the list',
      (tester) async {
        // Arrange
        final playlistsList = List.generate(
          30,
          (index) => createChannelPlaylist('playlist-$index'),
        );

        final playlists = createChannelPlaylistsPage(
          items: playlistsList,
          pageNumber: 1,
          pageSize: 10,
          totalCount: 30,
          totalPages: 3,
          hasNextPage: true,
        );

        await pumpChannelScreen(
          tester,
          mocks: mocks,
          playlistsState: ChannelPlaylistsLoadedState(playlists: playlists),
        );

        await openChannelTab(tester, S.current.playlists);

        // Act
        final scrollable = findChannelTabScrollable(
          'channel_playlists_$testChannelId',
        );

        await tester.fling(scrollable, const Offset(0, -5000), 10000);

        await tester.pumpAndSettle();

        // Assert
        verify(
          () => mocks.playlistsCubit.loadMorePlaylists(testChannelId),
        ).called(1);
      },
    );
  });
}
