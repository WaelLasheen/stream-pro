import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_widget.dart';
import 'package:stream_pro/feature/channel/presentation/controllers/channel_details_cubit/channel_details_state.dart';
import 'package:stream_pro/generated/l10n.dart';
import 'channel_widget_test_helpers.dart';

void main() {
  late ChannelWidgetTestMocks mocks;

  setUp(() {
    mocks = ChannelWidgetTestMocks();
    mocks.stubActions();
  });

  group('Channel Header', () {
    testWidgets('should display channel details when details are loaded', (
      tester,
    ) async {
      // Arrange
      final details = createChannelDetails();

      // Act
      await pumpChannelScreen(
        tester,
        mocks: mocks,
        detailsState: ChannelDetailsLoadedState(details: details),
      );

      // Assert
      expect(find.text(details.title), findsOneWidget);
      expect(find.text(details.description!), findsOneWidget);
    });

    testWidgets('should display error and retry fetching channel details', (
      tester,
    ) async {
      // Arrange
      const errorMessage = 'Failed to load channel details';

      // Act
      await pumpChannelScreen(
        tester,
        mocks: mocks,
        detailsState: const ChannelDetailsErrorState(message: errorMessage),
      );

      // Assert
      expect(find.byType(AppErrorWidget), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);
      expect(find.text(S.current.retry), findsOneWidget);

      // Retry
      await tester.tap(find.text(S.current.retry));
      await tester.pump();

      verify(
        () => mocks.detailsCubit.fetchChannelDetails(testChannelId),
      ).called(1);
    });
  });
}
