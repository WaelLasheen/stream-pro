import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_widget.dart';
import 'package:stream_pro/core/shared/widgets/channel/channel_header_shimmer.dart';
import 'package:stream_pro/feature/owner_channel/presentation/widget/no_owner_channel_widget.dart';
import 'package:stream_pro/feature/owner_channel/presentation/widget/owner_channel_tab_bar.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/owner_channel_cubit/owner_channel_state.dart';
import 'package:stream_pro/generated/l10n.dart';
import 'owner_channel_widget_test_helpers.dart';

void main() {
  late OwnerChannelWidgetTestMocks mocks;

  setUp(() {
    mocks = OwnerChannelWidgetTestMocks();
    mocks.stubActions();
  });

  group('OwnerChannelScreen', () {
    testWidgets('displays the header shimmer while the channel is loading', (
      tester,
    ) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        channelState: const OwnerChannelLoadingState(),
        settle: false,
      );

      expect(find.byType(ChannelHeaderShimmer), findsOneWidget);
    });

    testWidgets(
      'displays the create channel view when the user has no channel',
      (tester) async {
        await pumpOwnerChannelScreen(
          tester,
          mocks: mocks,
          channelState: const OwnerChannelNoChannelState(),
        );

        expect(find.byType(NoOwnerChannelWidget), findsOneWidget);
        expect(find.text(S.current.noChannelFound), findsOneWidget);
        expect(find.text(S.current.createChannel), findsOneWidget);
      },
    );

    testWidgets(
      'opens the channel editor in create mode when create is tapped',
      (tester) async {
        await pumpOwnerChannelScreen(
          tester,
          mocks: mocks,
          channelState: const OwnerChannelNoChannelState(),
        );

        await tester.tap(find.text(S.current.createChannel));
        await tester.pumpAndSettle();

        expect(find.text('Test Channel Editor'), findsOneWidget);
        expect(find.text('New Channel'), findsOneWidget);
        expect(find.text('Same Owner Cubit'), findsOneWidget);
      },
    );

    testWidgets('displays the error and retries fetching the owner channel', (
      tester,
    ) async {
      const errorMessage = 'Could not load owner channel';

      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        channelState: const OwnerChannelErrorState(message: errorMessage),
      );

      expect(find.byType(AppErrorWidget), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);
      expect(find.text(S.current.retry), findsOneWidget);

      await tester.tap(find.text(S.current.retry));
      await tester.pump();

      verify(() => mocks.ownerChannelCubit.fetchOwnerChannel()).called(1);
    });

    testWidgets(
      'displays channel information and all owner channel tabs when loaded',
      (tester) async {
        final channel = createOwnerChannel(
          title: 'Stream Pro',
          description: 'Flutter and programming content',
        );

        await pumpOwnerChannelScreen(
          tester,
          mocks: mocks,
          channelState: OwnerChannelLoadedState(channel),
        );

        expect(find.text('Stream Pro'), findsOneWidget);
        expect(find.text('Flutter and programming content'), findsOneWidget);

        expect(find.byType(OwnerChannelTabBar), findsOneWidget);
        expect(find.text(S.current.videos), findsOneWidget);
        expect(find.text(S.current.playlists), findsOneWidget);
        expect(find.text(S.current.subscribers), findsOneWidget);
      },
    );

    testWidgets(
      'opens the channel editor with the current channel when edit is tapped',
      (tester) async {
        final channel = createOwnerChannel(
          title: 'Stream Pro',
          description: 'Flutter and programming content',
        );

        await pumpOwnerChannelScreen(
          tester,
          mocks: mocks,
          channelState: OwnerChannelLoadedState(channel),
        );

        final editButton = find.byIcon(Icons.edit);

        expect(editButton, findsOneWidget);

        await tester.ensureVisible(editButton);
        await tester.tap(editButton);
        await tester.pumpAndSettle();

        expect(find.text('Test Channel Editor'), findsOneWidget);
        expect(find.text('Stream Pro'), findsOneWidget);
        expect(find.text('Same Owner Cubit'), findsOneWidget);
      },
    );

    testWidgets('switches between videos, playlists, and subscribers tabs', (
      tester,
    ) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        channelState: OwnerChannelLoadedState(createOwnerChannel()),
      );

      final tabBar = find.byType(TabBar);
      final controller = DefaultTabController.of(tester.element(tabBar));

      expect(controller.index, 0);

      await tester.tap(find.widgetWithText(Tab, S.current.playlists));
      await tester.pumpAndSettle();

      expect(controller.index, 1);

      await tester.tap(find.widgetWithText(Tab, S.current.subscribers));
      await tester.pumpAndSettle();

      expect(controller.index, 2);

      await tester.tap(find.widgetWithText(Tab, S.current.videos));
      await tester.pumpAndSettle();

      expect(controller.index, 0);
    });
  });
}
