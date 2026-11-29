import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/core/navigation/route_names.dart';
import 'package:news_app_clean_architecture/core/widgets/app_section_scaffold.dart';
import 'package:news_app_clean_architecture/core/widgets/module_icons.dart';
import 'package:news_app_clean_architecture/features/auth/presentation/bloc/auth_cubit.dart';
import 'package:news_app_clean_architecture/features/auth/presentation/bloc/auth_state.dart';
import 'package:news_app_clean_architecture/features/truco/presentation/truco_route_names.dart';

class _MockAuthCubit extends MockCubit<AuthState> implements AuthCubit {}

void main() {
  late _MockAuthCubit authCubit;

  setUp(() {
    authCubit = _MockAuthCubit();
    whenListen(
      authCubit,
      const Stream<AuthState>.empty(),
      initialState: AuthUnauthenticated(),
    );
  });

  Widget section(String routeName) => AppSectionScaffold(
        title: routeName,
        currentRouteName: routeName,
        body: Text('page $routeName'),
      );

  Future<void> pumpApp(WidgetTester tester, String initialRoute) {
    return tester.pumpWidget(
      BlocProvider<AuthCubit>.value(
        value: authCubit,
        child: MaterialApp(
          initialRoute: initialRoute,
          onGenerateInitialRoutes: (name) => [
            MaterialPageRoute(
              settings: RouteSettings(name: name),
              builder: (_) => section(name),
            ),
          ],
          onGenerateRoute: (settings) => MaterialPageRoute(
            settings: settings,
            builder: (_) => section(settings.name!),
          ),
        ),
      ),
    );
  }

  testWidgets('back from a module opened as the first route goes to Inicio',
      (tester) async {
    await pumpApp(tester, AppRouteNames.laLoba);
    expect(find.text('page ${AppRouteNames.laLoba}'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();

    expect(find.text('page ${AppRouteNames.dashboard}'), findsOneWidget);
  });

  testWidgets('the drawer lists Inicio, the modules and Mi perfil',
      (tester) async {
    await pumpApp(tester, AppRouteNames.dashboard);
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();

    double top(String label) => tester.getTopLeft(find.text(label)).dy;
    expect(top('Inicio'), lessThan(top('Noticias')));
    expect(top('Noticias'), lessThan(top('La Loba')));
    expect(top('La Loba'), lessThan(top('Dardos')));
    expect(top('Dardos'), lessThan(top('Truco')));
    expect(top('Truco'), lessThan(top('Mi perfil')));
    // The news pages moved to the Noticias bottom bar.
    expect(find.text('Mis notas'), findsNothing);
    expect(find.byType(ModuleIcon), findsNWidgets(3));
  });

  testWidgets('opening a module from the drawer keeps Inicio below it',
      (tester) async {
    await pumpApp(tester, AppRouteNames.dashboard);
    await tester.tap(find.byTooltip('Open navigation menu'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Truco'));
    await tester.pumpAndSettle();
    expect(find.text('page ${TrucoRouteNames.truco}'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('page ${AppRouteNames.dashboard}'), findsOneWidget);
  });

  testWidgets('Noticias has its own bottom bar with the news pages',
      (tester) async {
    await pumpApp(tester, AppRouteNames.news);

    expect(find.byKey(const ValueKey('news-section-nav')), findsOneWidget);
    for (final label in [
      'Noticias',
      'Crear noticia',
      'Mis notas',
      'Mis favoritos',
    ]) {
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('news-section-nav')),
          matching: find.text(label),
        ),
        findsOneWidget,
      );
    }
  });

  testWidgets('modules other than Noticias have no news bar', (tester) async {
    await pumpApp(tester, AppRouteNames.dardos);

    expect(find.byKey(const ValueKey('news-section-nav')), findsNothing);
  });
}
