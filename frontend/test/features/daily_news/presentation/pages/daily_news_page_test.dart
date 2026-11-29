import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/core/resources/data_state.dart';
import 'package:news_app_clean_architecture/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:news_app_clean_architecture/features/auth/presentation/bloc/auth_state.dart';
import 'package:news_app_clean_architecture/features/daily_news/domain/entities/article.dart';
import 'package:news_app_clean_architecture/features/daily_news/domain/entities/paginated_articles_entity.dart';
import 'package:news_app_clean_architecture/features/daily_news/domain/usecases/get_article.dart';
import 'package:news_app_clean_architecture/features/daily_news/presentation/bloc/article/remote/remote_article_bloc.dart';
import 'package:news_app_clean_architecture/features/daily_news/presentation/pages/home/daily_news.dart';

class _MockAuthCubit extends MockCubit<AuthState> implements AuthCubit {}

class _StubGetArticleUseCase implements GetArticleUseCase {
  int calls = 0;

  @override
  Future<DataState<PaginatedArticlesEntity>> call({
    GetArticlesParams? params,
  }) async {
    calls++;
    return const DataSuccess(
      PaginatedArticlesEntity(
        articles: [
          ArticleEntity(
            firestoreId: 'a1',
            title: 'Primera noticia',
            content: 'Contenido',
            isPublished: true,
            isActive: true,
          ),
        ],
        nextCursor: null,
        hasReachedMax: true,
      ),
    );
  }
}

void main() {
  testWidgets(
    'opening Noticias with a fresh bloc requests the first page '
    '(regression: it stayed on the spinner forever)',
    (tester) async {
      final authCubit = _MockAuthCubit();
      whenListen(
        authCubit,
        const Stream<AuthState>.empty(),
        initialState: AuthUnauthenticated(),
      );
      final useCase = _StubGetArticleUseCase();
      final bloc = RemoteArticlesBloc(useCase);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AuthCubit>.value(value: authCubit),
            BlocProvider<RemoteArticlesBloc>.value(value: bloc),
          ],
          child: const MaterialApp(home: DailyNews()),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(useCase.calls, 1);
      expect(find.text('Cargando noticias...'), findsNothing);
      expect(find.text('Primera noticia'), findsOneWidget);
      await tester.runAsync(bloc.close);
    },
  );
}
