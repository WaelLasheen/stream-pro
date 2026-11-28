import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:stream_pro/core/shared/widgets/app_error_widget/app_error_widget.dart';
import 'package:stream_pro/core/shared/widgets/empty_view/app_empty_widget.dart';
import 'package:stream_pro/core/theme/app_themes.dart';
import 'package:stream_pro/feature/search/domain/entities/search_suggestion_entity.dart';
import 'package:stream_pro/feature/search/presentation/controllers/search_suggestions_cubit/search_suggestions_cubit.dart';
import 'package:stream_pro/feature/search/presentation/controllers/search_suggestions_cubit/search_suggestions_state.dart';
import 'package:stream_pro/feature/search/presentation/widgets/search_suggestion_tile.dart';
import 'package:stream_pro/feature/search/presentation/widgets/search_suggestions_view.dart';
import 'package:stream_pro/generated/l10n.dart';

class MockSearchSuggestionsCubit extends MockCubit<SearchSuggestionsState>
    implements SearchSuggestionsCubit {}

void main() {
  late MockSearchSuggestionsCubit cubit;

  setUp(() {
    cubit = MockSearchSuggestionsCubit();
  });

  group('SearchSuggestionsView', () {
    testWidgets(
      'should display suggestions and call onSuggestionTap with correct video id',
      (tester) async {
        // Arrange
        const suggestions = [
          SearchSuggestionEntity(
            id: 'video-1',
            title: 'Flutter Testing',
            thumbnailUrl: '',
          ),
          SearchSuggestionEntity(
            id: 'video-2',
            title: 'Dart Testing',
            thumbnailUrl: '',
          ),
        ];

        const state = SearchSuggestionsLoaded(
          query: 'flutter',
          suggestions: suggestions,
        );

        whenListen(
          cubit,
          const Stream<SearchSuggestionsState>.empty(),
          initialState: state,
        );

        String? tappedVideoId;

        // Act
        await pumpSearchSuggestionsView(
          tester,
          cubit: cubit,
          onSuggestionTap: (videoId) => tappedVideoId = videoId,
          onRetry: () {},
        );

        // Assert
        expect(find.byType(SearchSuggestionTile), findsNWidgets(2));
        expect(find.text('Flutter Testing'), findsOneWidget);
        expect(find.text('Dart Testing'), findsOneWidget);

        await tester.tap(find.byType(SearchSuggestionTile).first);
        await tester.pump();

        expect(tappedVideoId, 'video-1');
      },
    );

    testWidgets('should display empty widget when suggestions list is empty', (
      tester,
    ) async {
      // Arrange
      const state = SearchSuggestionsLoaded(query: 'flutter', suggestions: []);

      whenListen(
        cubit,
        const Stream<SearchSuggestionsState>.empty(),
        initialState: state,
      );

      // Act
      await pumpSearchSuggestionsView(
        tester,
        cubit: cubit,
        onSuggestionTap: (_) {},
        onRetry: () {},
      );

      // Assert
      expect(find.byType(AppEmptyWidget), findsOneWidget);
      expect(find.byType(SearchSuggestionTile), findsNothing);
      expect(find.text(S.current.noSuggestionsFor('flutter')), findsOneWidget);
    });

    testWidgets(
      'should display error widget and call onRetry when retry is tapped',
      (tester) async {
        // Arrange
        const errorMessage = 'Failed to load suggestions';
        const state = SearchSuggestionsError(errorMessage);

        whenListen(
          cubit,
          const Stream<SearchSuggestionsState>.empty(),
          initialState: state,
        );

        var retryCallCount = 0;

        // Act
        await pumpSearchSuggestionsView(
          tester,
          cubit: cubit,
          onSuggestionTap: (_) {},
          onRetry: () => retryCallCount++,
        );

        // Assert
        expect(find.byType(AppErrorWidget), findsOneWidget);
        expect(find.text(errorMessage), findsOneWidget);

        await tester.tap(find.text(S.current.retry));
        await tester.pump();

        expect(retryCallCount, 1);
      },
    );
  });
}

Future<void> pumpSearchSuggestionsView(
  WidgetTester tester, {
  required SearchSuggestionsCubit cubit,
  required ValueChanged<String> onSuggestionTap,
  required VoidCallback onRetry,
}) async {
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
          home: BlocProvider<SearchSuggestionsCubit>.value(
            value: cubit,
            child: Scaffold(
              body: SearchSuggestionsView(
                onSuggestionTap: onSuggestionTap,
                onRetry: onRetry,
              ),
            ),
          ),
        );
      },
    ),
  );

  await tester.pumpAndSettle();
}
