import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_widget.dart';
import 'package:stream_pro/core/shared/widgets/app_fields/app_form_field.dart';
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_widget.dart';
import 'package:stream_pro/core/shared/widgets/video_card/video_card_widget.dart';
import 'package:stream_pro/core/theme/app_themes.dart';
import 'package:stream_pro/feature/category/presentation/controllers/category_cubit/category_cubit.dart';
import 'package:stream_pro/feature/category/presentation/controllers/category_cubit/category_state.dart';
import 'package:stream_pro/feature/search/domain/entities/paginated_search_result_entity.dart';
import 'package:stream_pro/feature/search/domain/entities/search_video_entity.dart';
import 'package:stream_pro/feature/search/presentation/controllers/search_cubit/search_cubit.dart';
import 'package:stream_pro/feature/search/presentation/controllers/search_cubit/search_state.dart';
import 'package:stream_pro/feature/search/presentation/controllers/search_suggestions_cubit/search_suggestions_cubit.dart';
import 'package:stream_pro/feature/search/presentation/controllers/search_suggestions_cubit/search_suggestions_state.dart';
import 'package:stream_pro/feature/search/presentation/screens/video_search_screen.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_cubit.dart';
import 'package:stream_pro/feature/watch_later/presentation/controllers/watch_later_button_cubit/watch_later_button_state.dart';
import 'package:stream_pro/generated/l10n.dart';

class MockSearchCubit extends MockCubit<SearchState> implements SearchCubit {}

class MockSearchSuggestionsCubit extends MockCubit<SearchSuggestionsState>
    implements SearchSuggestionsCubit {}

class MockCategoryCubit extends MockCubit<CategoryState>
    implements CategoryCubit {}

class MockWatchLaterButtonCubit extends MockCubit<WatchLaterButtonState>
    implements WatchLaterButtonCubit {}

void main() {
  late MockSearchCubit searchCubit;
  late MockSearchSuggestionsCubit suggestionsCubit;
  late MockCategoryCubit categoryCubit;

  setUp(() {
    searchCubit = MockSearchCubit();
    suggestionsCubit = MockSearchSuggestionsCubit();
    categoryCubit = MockCategoryCubit();

    whenListen(
      suggestionsCubit,
      const Stream<SearchSuggestionsState>.empty(),
      initialState: const SearchSuggestionsInitial(),
    );

    whenListen(
      categoryCubit,
      const Stream<CategoryState>.empty(),
      initialState: const CategoryLoaded([]),
    );
  });

  group('VideoSearchScreen', () {
    testWidgets('should display video cards when search succeeds', (
      tester,
    ) async {
      // Arrange
      final searchResult = createSearchResult(
        items: [createSearchVideo()],
        hasNextPage: false,
      );

      whenListen(
        searchCubit,
        const Stream<SearchState>.empty(),
        initialState: SearchLoaded(searchResult: searchResult),
      );

      // Act
      await pumpVideoSearchScreen(
        tester,
        searchCubit: searchCubit,
        suggestionsCubit: suggestionsCubit,
        categoryCubit: categoryCubit,
      );

      // Assert
      expect(find.byType(VideoCardWidget), findsOneWidget);
      expect(find.text('Flutter Testing'), findsOneWidget);
      expect(find.byType(AppEmptyWidget), findsNothing);
      expect(find.byType(AppErrorWidget), findsNothing);
    });

    testWidgets('should display empty widget when search returns no videos', (
      tester,
    ) async {
      // Arrange
      final searchResult = createSearchResult(items: [], hasNextPage: false);

      whenListen(
        searchCubit,
        const Stream<SearchState>.empty(),
        initialState: SearchLoaded(searchResult: searchResult),
      );

      // Act
      await pumpVideoSearchScreen(
        tester,
        searchCubit: searchCubit,
        suggestionsCubit: suggestionsCubit,
        categoryCubit: categoryCubit,
      );

      setSearchQuery(tester, 'flutter');

      await pumpVideoSearchScreen(
        tester,
        searchCubit: searchCubit,
        suggestionsCubit: suggestionsCubit,
        categoryCubit: categoryCubit,
      );

      // Assert
      expect(find.byType(AppEmptyWidget), findsOneWidget);
      expect(find.text(S.current.noVideosFoundFor('flutter')), findsOneWidget);
      expect(find.byType(VideoCardWidget), findsNothing);
    });

    testWidgets('should display error and retry search using current query', (
      tester,
    ) async {
      // Arrange
      const errorMessage = 'Failed to search videos';

      whenListen(
        searchCubit,
        const Stream<SearchState>.empty(),
        initialState: const SearchFailure(message: errorMessage),
      );

      when(
        () => searchCubit.search(
          query: any(named: 'query'),
          category: any(named: 'category'),
        ),
      ).thenAnswer((_) async {});

      // Act
      await pumpVideoSearchScreen(
        tester,
        searchCubit: searchCubit,
        suggestionsCubit: suggestionsCubit,
        categoryCubit: categoryCubit,
      );

      setSearchQuery(tester, 'flutter');
      await tester.pump();

      expect(find.byType(AppErrorWidget), findsOneWidget);
      expect(find.text(errorMessage), findsOneWidget);

      await tester.tap(find.text(S.current.retry));
      await tester.pump();

      // Assert
      verify(
        () => searchCubit.search(query: 'flutter', category: null),
      ).called(1);
    });

    testWidgets(
      'should keep previous results and retry loading more after pagination failure',
      (tester) async {
        // Arrange
        const errorMessage = 'Failed to load more videos';

        final searchResult = createSearchResult(
          items: [createSearchVideo()],
          hasNextPage: true,
        );

        whenListen(
          searchCubit,
          const Stream<SearchState>.empty(),
          initialState: SearchFailure(
            message: errorMessage,
            searchResult: searchResult,
          ),
        );

        when(
          () => searchCubit.loadMore(
            query: any(named: 'query'),
            category: any(named: 'category'),
          ),
        ).thenAnswer((_) async {});

        // Act
        await pumpVideoSearchScreen(
          tester,
          searchCubit: searchCubit,
          suggestionsCubit: suggestionsCubit,
          categoryCubit: categoryCubit,
        );

        setSearchQuery(tester, 'flutter');
        await tester.pump();

        // Assert: previous results are still displayed.
        expect(find.byType(VideoCardWidget), findsOneWidget);
        expect(find.text('Flutter Testing'), findsOneWidget);

        expect(find.byType(AppErrorWidget), findsOneWidget);
        expect(find.text(errorMessage), findsOneWidget);

        // Retry the failed pagination request.
        final retryFinder = find.text(S.current.retry);

        expect(retryFinder, findsOneWidget);

        await tester.ensureVisible(retryFinder);
        await tester.pumpAndSettle();

        await tester.tap(retryFinder);
        await tester.pumpAndSettle();

        verify(
          () => searchCubit.loadMore(query: 'flutter', category: null),
        ).called(1);
      },
    );
  });
}

SearchVideoEntity createSearchVideo() {
  return SearchVideoEntity(
    videoId: 'video-1',
    title: 'Flutter Testing',
    thumbnailUrl: '',
    durationSeconds: 120,
    views: 150,
    channelId: 'channel-1',
    channelName: 'Stream Pro',
    channelProfileImageUrl: '',
    updatedAt: DateTime.utc(2026, 11, 28),
  );
}

PaginatedSearchResultEntity createSearchResult({
  required List<SearchVideoEntity> items,
  required bool hasNextPage,
}) {
  return PaginatedSearchResultEntity(
    items: items,
    pageNumber: 1,
    pageSize: 10,
    totalCount: items.length,
    hasNextPage: hasNextPage,
  );
}

void setSearchQuery(WidgetTester tester, String query) {
  final field = tester.widget<AppFormField>(find.byType(AppFormField));

  field.controller.text = query;
}

Future<void> pumpVideoSearchScreen(
  WidgetTester tester, {
  required SearchCubit searchCubit,
  required SearchSuggestionsCubit suggestionsCubit,
  required CategoryCubit categoryCubit,
}) async {
  final watchLaterButtonCubit = MockWatchLaterButtonCubit();

  whenListen(
    watchLaterButtonCubit,
    const Stream<WatchLaterButtonState>.empty(),
    initialState: const WatchLaterButtonInitial(),
  );
  await tester.pumpWidget(
    ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (_, _) {
        return MaterialApp(
          theme: AppThemes.getTheme(AppThemeType.light),
          localizationsDelegates: const [
            S.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: S.delegate.supportedLocales,
          home: MultiBlocProvider(
            providers: [
              BlocProvider<SearchCubit>.value(value: searchCubit),
              BlocProvider<SearchSuggestionsCubit>.value(
                value: suggestionsCubit,
              ),
              BlocProvider<CategoryCubit>.value(value: categoryCubit),
              BlocProvider<WatchLaterButtonCubit>.value(
                value: watchLaterButtonCubit,
              ),
            ],
            child: const VideoSearchScreen(),
          ),
        );
      },
    ),
  );

  await tester.pumpAndSettle();
}
