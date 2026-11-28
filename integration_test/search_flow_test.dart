import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:stream_pro/core/utils/helper/app_debugging_print.dart';
import 'package:stream_pro/main.dart' as app;
import 'package:stream_pro/feature/auth/presentation/screen/login_screen.dart';
import 'package:stream_pro/feature/main/presentation/screen/main_shell_screen.dart';
import 'package:stream_pro/feature/main/presentation/widgets/main_shell_app_bar.dart';
import 'package:stream_pro/feature/search/presentation/screens/video_search_screen.dart';
import 'package:stream_pro/feature/search/presentation/widgets/search_suggestion_tile.dart';
import 'package:stream_pro/feature/search/presentation/controllers/search_cubit/search_cubit.dart';
import 'package:stream_pro/feature/search/presentation/controllers/search_cubit/search_state.dart';
import 'package:stream_pro/feature/video_details/presentation/screens/video_details_screen.dart';
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_widget.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_widget.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_widget.dart';

const queryPrefix = 'an';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Search flow: suggestions, video navigation, search and category filter',
    (tester) async {
      // 1. Start the actual application.
      await app.main();

      // Wait for the splash screen to finish its session check.
      await _pumpUntil(
        tester,
        () =>
            find.byType(MainShellScreen).evaluate().isNotEmpty ||
            find.byType(LoginScreen).evaluate().isNotEmpty,
        reason: 'application authentication check',
      );

      // This test expects an already authenticated session.
      expect(
        find.byType(MainShellScreen),
        findsOneWidget,
        reason: 'Sign in with the test account before running this test.',
      );

      // 2. Open Search from the main app bar.
      final searchButton = find.descendant(
        of: find.byType(MainShellAppBar),
        matching: find.byIcon(Icons.search),
      );

      await tester.tap(searchButton);

      await _pumpUntil(
        tester,
        () => find.byType(VideoSearchScreen).evaluate().isNotEmpty,
        reason: 'Search screen',
      );

      await tester.pump(const Duration(milliseconds: 350));

      final searchField = find.descendant(
        of: find.byType(VideoSearchScreen),
        matching: find.byType(TextFormField),
      );

      final searchCubit = tester
          .element(find.byType(VideoSearchScreen))
          .read<SearchCubit>();

      // 3. One character should not display suggestions.
      await tester.enterText(searchField, queryPrefix.substring(0, 1));
      await tester.pump();

      expect(find.byType(SearchSuggestionTile), findsNothing);

      // 4. Two characters should load suggestions from the backend.
      await tester.enterText(searchField, queryPrefix);

      await _pumpUntil(
        tester,
        () => find.byType(SearchSuggestionTile).evaluate().isNotEmpty,
        reason: 'search suggestions from the backend',
      );

      // Keep the first suggestion's actual data for the next steps.
      final firstSuggestionFinder = find.byType(SearchSuggestionTile).first;

      final suggestion = tester
          .widget<SearchSuggestionTile>(firstSuggestionFinder)
          .suggestion;

      // 5. Open the selected video's details.
      await tester.ensureVisible(firstSuggestionFinder);
      await tester.tap(firstSuggestionFinder);

      await _pumpUntil(
        tester,
        () => find.byType(VideoDetailsScreen).evaluate().isNotEmpty,
        reason: 'Video Details screen',
      );

      final detailsScreen = tester.widget<VideoDetailsScreen>(
        find.byType(VideoDetailsScreen),
      );

      expect(detailsScreen.videoId, suggestion.id);

      // Let the navigation transition finish.
      await tester.pump(const Duration(milliseconds: 350));

      // 6. Go back to Search.
      await tester.binding.handlePopRoute();
      await _pumpUntil(
        tester,
        () =>
            find.byType(VideoDetailsScreen).evaluate().isEmpty &&
            find.byType(SearchSuggestionTile).evaluate().isNotEmpty,
        reason: 'return to Search with suggestions preserved',
      );

      // The previous Search screen should retain its state.
      expect(
        tester.widget<TextFormField>(searchField).controller!.text,
        queryPrefix,
      );

      expect(find.text(suggestion.title), findsWidgets);

      // 7. Submit a search using the selected suggestion's title.
      await tester.tap(searchField);
      await tester.enterText(searchField, suggestion.title);

      final searchCompletion = _waitForSearchCompletion(searchCubit);

      tester.testTextInput.receiveAction(TextInputAction.search);

      final searchState = await searchCompletion;

      expect(
        searchState,
        isA<SearchLoaded>(),
        reason: 'The video search request should succeed.',
      );

      final searchResult = (searchState as SearchLoaded).searchResult!;

      expect(
        searchResult.items.any((video) => video.videoId == suggestion.id),
        isTrue,
        reason: 'The selected suggestion should also appear in search results.',
      );

      await tester.pump();

      expect(find.byType(SearchSuggestionTile), findsNothing);
      expect(find.byType(VideoCardWidget), findsWidgets);

      // 8. Wait until categories have loaded.
      final categoryChips = find.byType(ChoiceChip);

      await _pumpUntil(
        tester,
        () => categoryChips.evaluate().length > 1,
        reason: 'categories from the backend',
      );

      // The first chip is All. Select the first actual category.
      final allChip = categoryChips.first;
      final categoryChip = categoryChips.at(1);

      final categoryName =
          (tester.widget<ChoiceChip>(categoryChip).label as Text).data!;

      // Subscribe before tapping so we do not miss the new search result.
      final filteredSearchCompletion = _waitForSearchCompletion(searchCubit);

      await tester.tap(categoryChip);

      final filteredState = await filteredSearchCompletion;

      expect(
        filteredState,
        isA<SearchLoaded>(),
        reason:
            'Selecting a category should trigger another successful search.',
      );

      await tester.pump();

      // Verify the selected category and the resulting search UI.
      expect(tester.widget<ChoiceChip>(categoryChip).selected, isTrue);
      expect(tester.widget<ChoiceChip>(allChip).selected, isFalse);

      expect(
        find.byType(VideoCardWidget).evaluate().isNotEmpty ||
            find.byType(AppEmptyWidget).evaluate().isNotEmpty,
        isTrue,
        reason: 'The filtered search should display results or an empty state.',
      );

      expect(
        find.byType(AppErrorWidget),
        findsNothing,
        reason: 'The filtered search should not end in an error.',
      );

      AppDebuggingPrint.printDebug(
        'Search integration flow completed. Category: $categoryName',
      );
    },
  );
}

Future<SearchState> _waitForSearchCompletion(SearchCubit cubit) {
  return cubit.stream
      .firstWhere((state) => state is SearchLoaded || state is SearchFailure)
      .timeout(const Duration(seconds: 45));
}

Future<void> _pumpUntil(
  WidgetTester tester,
  bool Function() condition, {
  required String reason,
  Duration timeout = const Duration(seconds: 45),
}) async {
  final stopwatch = Stopwatch()..start();

  while (stopwatch.elapsed < timeout) {
    await tester.pump(const Duration(milliseconds: 100));

    if (condition()) return;
  }

  fail('Timed out waiting for: $reason');
}
