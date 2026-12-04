import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/routing/app_routes.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_sliver.dart';
import 'package:stream_pro/core/shared/widgets/channel/common_slivers.dart';
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_sliver.dart';
import 'package:stream_pro/core/shared/widgets/subscriber_card/subscriber_card_shimmer.dart';
import 'package:stream_pro/core/shared/widgets/subscriber_card/subscriber_card_widget.dart';
import 'package:stream_pro/feature/owner_channel/presentation/controllers/subscribers_cubit/subscribers_state.dart';
import 'package:stream_pro/generated/l10n.dart';
import 'owner_channel_widget_test_helpers.dart';

void main() {
  late OwnerChannelWidgetTestMocks mocks;

  setUp(() {
    mocks = OwnerChannelWidgetTestMocks();
    mocks.stubActions();
  });

  group('Subscribers Tab - Basic States', () {
    testWidgets('displays loading shimmer', (tester) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 2,
        subscribersState: const SubscribersLoadingState(),
        settle: false,
      );

      expect(find.byType(SubscriberCardShimmer), findsWidgets);
      expect(find.byType(SubscriberCardWidget), findsNothing);
    });

    testWidgets('displays loaded subscribers', (tester) async {
      final subscribers = [createSubscriber('1'), createSubscriber('2')];

      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 2,
        subscribersState: SubscribersLoadedState(
          subscribers: createSubscribersPage(items: subscribers),
        ),
      );

      expect(find.byType(SubscriberCardWidget), findsNWidgets(2));
      expect(find.text(subscribers[0].name), findsOneWidget);
      expect(find.text(subscribers[1].name), findsOneWidget);
      expect(find.byType(AppEmptySliver), findsNothing);
    });

    testWidgets('displays empty view when there are no subscribers', (
      tester,
    ) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 2,
        subscribersState: SubscribersLoadedState(
          subscribers: createSubscribersPage(items: []),
        ),
      );

      expect(find.byType(AppEmptySliver), findsOneWidget);
      expect(find.text(S.current.noSubscribersYet), findsOneWidget);
      expect(find.byType(SubscriberCardWidget), findsNothing);
    });

    testWidgets('displays error and retries fetching subscribers', (
      tester,
    ) async {
      const errorMessage = 'Failed to load subscribers';

      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 2,
        subscribersState: const SubscribersErrorState(message: errorMessage),
      );

      expect(find.byType(AppErrorSliver), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);

      await tester.tap(find.text(S.current.retry));
      await tester.pump();

      verify(() => mocks.subscribersCubit.fetchSubscribers()).called(1);
    });
  });

  group('Subscribers Tab - Pagination', () {
    testWidgets('displays loading more indicator with existing subscribers', (
      tester,
    ) async {
      final subscribers = [createSubscriber('1')];

      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 2,
        subscribersState: SubscribersLoadedState(
          subscribers: createSubscribersPage(items: subscribers),
          isLoadingMore: true,
        ),
        settle: false,
      );

      expect(find.byType(SubscriberCardWidget), findsOneWidget);
      expect(find.text(subscribers.first.name), findsOneWidget);
      expect(find.byType(SliverLoadMoreLoader), findsOneWidget);
    });

    testWidgets('displays existing and newly loaded subscribers', (
      tester,
    ) async {
      final subscribers = [createSubscriber('1'), createSubscriber('2')];

      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 2,
        subscribersState: SubscribersLoadedState(
          subscribers: createSubscribersPage(items: subscribers),
        ),
      );

      expect(find.byType(SubscriberCardWidget), findsNWidgets(2));
      expect(find.text(subscribers[0].name), findsOneWidget);
      expect(find.text(subscribers[1].name), findsOneWidget);
      expect(find.byType(SliverLoadMoreLoader), findsNothing);
    });

    testWidgets('preserves existing subscribers when load more fails', (
      tester,
    ) async {
      final subscribers = [createSubscriber('1')];
      const errorMessage = 'Failed to load more subscribers';

      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 2,
        subscribersState: SubscribersErrorState(
          message: errorMessage,
          subscribers: createSubscribersPage(items: subscribers),
        ),
      );

      expect(find.byType(SubscriberCardWidget), findsOneWidget);
      expect(find.text(subscribers.first.name), findsOneWidget);
      expect(find.byType(SliverLoadMoreError), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);
    });

    testWidgets('retries loading more subscribers', (tester) async {
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 2,
        subscribersState: SubscribersErrorState(
          message: 'Failed to load more subscribers',
          subscribers: createSubscribersPage(items: [createSubscriber('1')]),
        ),
      );

      await tester.tap(find.text(S.current.retry));
      await tester.pump();

      verify(() => mocks.subscribersCubit.loadMore()).called(1);
    });
  });

  group('Subscribers Tab - Interactions', () {
    testWidgets('triggers load more when scrolling near the bottom', (
      tester,
    ) async {
      bool isLoadingMore = false;
      int actualLoadMoreCalls = 0;

      when(() => mocks.subscribersCubit.loadMore()).thenAnswer((_) async {
        if (isLoadingMore) return;

        isLoadingMore = true;
        actualLoadMoreCalls++;
      });

      final subscribers = List.generate(
        20,
        (index) => createSubscriber('${index + 1}'),
      );

      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 2,
        subscribersState: SubscribersLoadedState(
          subscribers: createSubscribersPage(items: subscribers),
        ),
      );

      await tester.drag(
        find.byKey(const PageStorageKey('subscribers')),
        const Offset(0, -3000),
      );

      await tester.pumpAndSettle();

      expect(actualLoadMoreCalls, 1);
    });

    testWidgets('navigates to subscriber channel when tapped', (tester) async {
      final subscriber = createSubscriber('1');
      await pumpOwnerChannelScreen(
        tester,
        mocks: mocks,
        initialTabIndex: 2,
        subscribersState: SubscribersLoadedState(
          subscribers: createSubscribersPage(items: [subscriber]),
        ),
        routeBuilders: {
          AppRoutes.channelDetails: (context, settings) {
            return Scaffold(
              body: Center(child: Text('Channel ID: ${settings.arguments}')),
            );
          },
        },
      );

      await tester.tap(find.text(subscriber.name));
      await tester.pumpAndSettle();

      expect(
        find.text('Channel ID: ${subscriber.userChannelId}'),
        findsOneWidget,
      );
    });
  });
}
