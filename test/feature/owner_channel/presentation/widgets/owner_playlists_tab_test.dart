import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/routing/app_routes.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_sliver.dart';
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_sliver.dart';
import 'package:stream_pro/core/shared/widgets/playlist_card/playlist_card_shimmer.dart';
import 'package:stream_pro/core/shared/widgets/playlist_card/playlist_card_widget.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_playlists_cubit/owner_playlists_state.dart';
import 'package:stream_pro/generated/l10n.dart';
import 'owner_channel_widget_test_helpers.dart';

Widget buildPlaylistDetailsRoute(
  BuildContext context,
  RouteSettings settings,
  bool? result,
) {
  return Scaffold(
    body: Center(
      child: TextButton(
        onPressed: () => Navigator.of(context).pop<dynamic>(result),
        child: const Text('Return to owner channel'),
      ),
    ),
  );
}

void main() {
  late OwnerChannelWidgetTestMocks mocks;

  setUp(() {
    mocks = OwnerChannelWidgetTestMocks();
    mocks.stubActions();
  });

  group('Owner Playlists Tab', () {
    testWidgets('displays loading shimmer', (tester) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 1,
        playlistsState: const OwnerPlaylistsLoadingState(),
        settle: false,
      );

      expect(find.byType(PlaylistCardShimmer), findsWidgets);
      expect(find.byType(PlaylistCardWidget), findsNothing);
    });

    testWidgets('displays loaded playlists', (tester) async {
      final playlist = createOwnerPlaylist('playlist-1');

      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 1,
        playlistsState: OwnerPlaylistsLoadedState(playlists: [playlist]),
      );

      expect(find.byType(PlaylistCardWidget), findsOneWidget);
      expect(find.text(playlist.title), findsOneWidget);
      expect(find.byType(AppEmptySliver), findsNothing);
    });

    testWidgets('displays error and retries fetching playlists', (
      tester,
    ) async {
      const errorMessage = 'Failed to load owner playlists';

      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 1,
        playlistsState: const OwnerPlaylistsErrorState(message: errorMessage),
      );

      expect(find.byType(AppErrorSliver), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);
      expect(find.text(S.current.retry), findsOneWidget);

      await tester.tap(find.text(S.current.retry));
      await tester.pump();

      verify(() => mocks.ownerPlaylistsCubit.fetchOwnerPlaylists()).called(1);
    });

    testWidgets('displays empty state when there are no playlists', (
      tester,
    ) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 1,
        playlistsState: const OwnerPlaylistsLoadedState(playlists: []),
      );

      expect(find.byType(AppEmptySliver), findsOneWidget);
      expect(find.text(S.current.noPlaylistsYet), findsOneWidget);
      expect(find.byType(PlaylistCardWidget), findsNothing);
    });

    Future<void> testNavigationResult(
      WidgetTester tester, {
      required bool? result,
    }) async {
      final playlist = createOwnerPlaylist('playlist-1');

      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 1,
        playlistsState: OwnerPlaylistsLoadedState(playlists: [playlist]),
        routeBuilders: {
          AppRoutes.playlistDetails: (context, settings) =>
              buildPlaylistDetailsRoute(context, settings, result),
        },
      );

      // Open playlist details.
      await tester.tap(find.text(playlist.title));
      await tester.pumpAndSettle();

      expect(find.text('Return to owner channel'), findsOneWidget);

      // Return with the supplied result.
      await tester.tap(find.text('Return to owner channel'));
      await tester.pumpAndSettle();
    }

    testWidgets('refreshes playlists when details returns true', (
      tester,
    ) async {
      await testNavigationResult(tester, result: true);

      verify(
        () => mocks.ownerPlaylistsCubit.fetchOwnerPlaylists(showLoading: false),
      ).called(1);
    });

    testWidgets('does not refresh playlists when details returns false', (
      tester,
    ) async {
      await testNavigationResult(tester, result: false);

      verifyNever(
        () => mocks.ownerPlaylistsCubit.fetchOwnerPlaylists(showLoading: false),
      );
    });

    testWidgets('does not refresh playlists when details returns null', (
      tester,
    ) async {
      await testNavigationResult(tester, result: null);

      verifyNever(
        () => mocks.ownerPlaylistsCubit.fetchOwnerPlaylists(showLoading: false),
      );
    });
  });
}
