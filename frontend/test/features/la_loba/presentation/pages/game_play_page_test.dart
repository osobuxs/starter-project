import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:news_app_clean_architecture/core/resources/data_state.dart';
import 'package:news_app_clean_architecture/features/la_loba/domain/entities/game.dart';
import 'package:news_app_clean_architecture/features/la_loba/domain/entities/hand.dart';
import 'package:news_app_clean_architecture/features/la_loba/domain/entities/hand_commit.dart';
import 'package:news_app_clean_architecture/features/la_loba/domain/entities/participant.dart';
import 'package:news_app_clean_architecture/features/la_loba/domain/repository/game_repository.dart';
import 'package:news_app_clean_architecture/features/la_loba/presentation/bloc/game_bloc.dart';
import 'package:news_app_clean_architecture/features/la_loba/presentation/bloc/game_event.dart';
import 'package:news_app_clean_architecture/features/la_loba/presentation/bloc/multi_game_bloc.dart';
import 'package:news_app_clean_architecture/features/la_loba/presentation/bloc/multi_game_event.dart';
import 'package:news_app_clean_architecture/features/la_loba/presentation/bloc/multi_game_state.dart';
import 'package:news_app_clean_architecture/features/la_loba/presentation/bloc/participant_bloc.dart';
import 'package:news_app_clean_architecture/features/la_loba/presentation/bloc/participant_event.dart';
import 'package:news_app_clean_architecture/features/la_loba/presentation/bloc/participant_state.dart';
import 'package:news_app_clean_architecture/features/la_loba/presentation/pages/game_finished_page.dart';
import 'package:news_app_clean_architecture/features/la_loba/presentation/pages/game_play_page.dart';
import 'package:news_app_clean_architecture/core/celebration/winner_celebration.dart';
import 'package:news_app_clean_architecture/features/la_loba/presentation/widgets/game_history_tile.dart';
import 'package:news_app_clean_architecture/core/celebration/score_speaker.dart';

class _FakeCelebration implements WinnerCelebration {
  final List<String> celebrated = [];

  @override
  Future<void> celebrate(String winnerName) async => celebrated.add(winnerName);

  @override
  void dispose() {}
}

class _FakeSpeaker implements ScoreSpeaker {
  final List<String> spoken = [];

  @override
  Future<void> speak(String text) async => spoken.add(text);

  @override
  void dispose() {}
}

class _MockParticipantBloc extends MockBloc<ParticipantEvent, ParticipantState>
    implements ParticipantBloc {}

class _MockMultiGameBloc extends MockBloc<MultiGameEvent, MultiGameState>
    implements MultiGameBloc {}

const _participants = [
  ParticipantEntity(id: 'p1', name: 'Ana'),
  ParticipantEntity(id: 'p2', name: 'Beto'),
  ParticipantEntity(id: 'p3', name: 'Caro'),
];

void main() {
  late _FakeGameRepository repository;
  late GameBloc gameBloc;
  late _MockParticipantBloc participantBloc;
  late _MockMultiGameBloc multiGameBloc;
  late _FakeSpeaker speaker;

  setUp(() {
    speaker = _FakeSpeaker();
    repository = _FakeGameRepository();
    participantBloc = _MockParticipantBloc();
    multiGameBloc = _MockMultiGameBloc();
    whenListen(
      multiGameBloc,
      const Stream<MultiGameState>.empty(),
      initialState: const MultiGameState(),
    );
  });

  void givenAdmin(bool isAdmin) {
    whenListen(
      participantBloc,
      const Stream<ParticipantState>.empty(),
      initialState: ParticipantState(
        status: ParticipantBlocStatus.loaded,
        participants: _participants,
        isAdmin: isAdmin,
      ),
    );
  }

  Future<void> pumpPage(WidgetTester tester, GameEntity game) async {
    tester.view.physicalSize = const Size(1200, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    // Created inside the test zone so its async work follows the fake clock.
    repository.game = game;
    gameBloc = GameBloc(repository: repository)..add(LoadGameEvent(game.id));
    addTearDown(gameBloc.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<GameBloc>.value(value: gameBloc),
          BlocProvider<ParticipantBloc>.value(value: participantBloc),
          BlocProvider<MultiGameBloc>.value(value: multiGameBloc),
        ],
        child: MaterialApp(
          home: GamePlayPage(gameId: game.id, speaker: speaker),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('read-only viewers see the board but cannot enter scores',
      (tester) async {
    givenAdmin(false);
    await pumpPage(tester, _gameAfterOneHand);

    expect(find.text('R1'), findsOneWidget);
    expect(
      find.text('Modo lectura: no tenés permisos para cargar puntajes.'),
      findsOneWidget,
    );
    expect(find.text('Confirmar ronda'), findsNothing);
    expect(find.text('Corregir última mano'), findsNothing);
  });

  testWidgets('shows the rejoin score under the rejoin cell', (tester) async {
    givenAdmin(false);
    await pumpPage(tester, _gameWithRejoin);

    expect(find.byKey(const ValueKey('rejoin-score-1-p1')), findsOneWidget);
    expect(find.text('(40)'), findsOneWidget);
  });

  testWidgets('admin closes a round and the board updates immediately',
      (tester) async {
    givenAdmin(true);
    await pumpPage(tester, _newGame);

    await tester.enterText(find.byType(TextField).at(0), '12');
    await tester.enterText(find.byType(TextField).at(1), '3');
    await tester.tap(find.text('Confirmar ronda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sí'));
    await tester.pumpAndSettle();

    expect(find.text('R1'), findsOneWidget);
    expect(find.textContaining('Mano 2'), findsOneWidget);
    expect(repository.commits.single.hand.scores, {
      'p1': 12,
      'p2': 3,
      'p3': 0,
    });
  });

  testWidgets('admin decides a rejoin in the retry dialog', (tester) async {
    givenAdmin(true);
    await pumpPage(tester, _gameAfterOneHand);

    await tester.enterText(find.byType(TextField).at(0), '30');
    await tester.tap(find.text('Confirmar ronda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sí'));
    await tester.pumpAndSettle();

    expect(find.text('Superó 100 puntos'), findsOneWidget);
    expect(find.textContaining('(base: 50)'), findsOneWidget);

    await tester.tap(find.text('Reingresa'));
    await tester.pumpAndSettle();

    expect(find.text('(50)'), findsOneWidget);
    expect(repository.commits.single.hand.rejoinScores, {'p1': 50});
  });

  testWidgets(
      'perfect cuts add -5 / -10 to the typed points and show in the hand',
      (tester) async {
    givenAdmin(true);
    await pumpPage(tester, _newGame);

    await tester.enterText(find.byType(TextField).at(0), '12');
    await tester.tap(find.byKey(const ValueKey('cut--5-p1')));
    // Toggling twice removes the bonus.
    await tester.tap(find.byKey(const ValueKey('cut--5-p3')));
    await tester.tap(find.byKey(const ValueKey('cut--5-p3')));
    await tester.tap(find.byKey(const ValueKey('cut--10-p2')));
    await tester.pump();

    // The typed points stay as typed.
    expect(find.widgetWithText(TextField, '12'), findsOneWidget);
    expect(gameBloc.state.currentHandCuts, {'p1': -5, 'p2': -10});

    await tester.tap(find.text('Confirmar ronda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sí'));
    await tester.pumpAndSettle();

    final hand = repository.commits.single.hand;
    expect(hand.scores, {'p1': 7, 'p2': -10, 'p3': 0});
    expect(hand.cutBonuses, {'p1': -5, 'p2': -10});
    expect(find.byKey(const ValueKey('cut-bonus-1-p1--5')), findsOneWidget);
    expect(find.text('(-5)'), findsOneWidget);
    expect(find.text('(-10)'), findsOneWidget);
    expect(find.byKey(const ValueKey('cut-bonus-1-p3--5')), findsNothing);
    expect(gameBloc.state.currentHandCuts, isEmpty);
  });

  testWidgets('correcting a hand splits the cut back into its button',
      (tester) async {
    givenAdmin(true);
    await pumpPage(tester, _gameWithCut);

    await tester.tap(find.text('Corregir última mano'));
    await tester.pumpAndSettle();

    expect(find.widgetWithText(TextField, '12'), findsOneWidget);
    expect(gameBloc.state.currentHandCuts, {'p1': -5});
  });

  testWidgets('holding a name for one second reads its score aloud',
      (tester) async {
    givenAdmin(true);
    await pumpPage(tester, _gameAfterOneHand);

    final header = find.byKey(const ValueKey('speak-header-p2'));
    final quick = await tester.startGesture(tester.getCenter(header));
    await tester.pump(const Duration(milliseconds: 500));
    await quick.up();
    await tester.pump();
    expect(speaker.spoken, isEmpty);

    final hold = await tester.startGesture(tester.getCenter(header));
    await tester.pump(const Duration(milliseconds: 1100));
    await hold.up();
    await tester.pump();
    expect(speaker.spoken, ['Beto, 50 puntos']);

    final entry = find.byKey(const ValueKey('speak-entry-p3'));
    final entryHold = await tester.startGesture(tester.getCenter(entry));
    await tester.pump(const Duration(milliseconds: 1100));
    await entryHold.up();
    await tester.pump();
    expect(speaker.spoken.last, 'Caro, 20 puntos');
  });

  testWidgets('the speaker button reads everyone in table order',
      (tester) async {
    givenAdmin(false);
    await pumpPage(tester, _gameAfterOneHand);

    await tester.tap(find.byKey(const ValueKey('speak-scoreboard')));
    await tester.pump();

    expect(speaker.spoken, [
      'Ana, 80 puntos. Beto, 50 puntos. Caro, 20 puntos',
    ]);
  });

  testWidgets('both perfect cuts can be claimed in the same hand',
      (tester) async {
    givenAdmin(true);
    await pumpPage(tester, _newGame);

    await tester.enterText(find.byType(TextField).at(0), '20');
    await tester.tap(find.byKey(const ValueKey('cut--5-p1')));
    await tester.tap(find.byKey(const ValueKey('cut--10-p1')));
    await tester.pump();
    expect(gameBloc.state.currentHandCuts, {'p1': -15});

    await tester.tap(find.text('Confirmar ronda'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sí'));
    await tester.pumpAndSettle();

    expect(repository.commits.single.hand.scores['p1'], 5);
    expect(find.byKey(const ValueKey('cut-bonus-1-p1--5')), findsOneWidget);
    expect(find.byKey(const ValueKey('cut-bonus-1-p1--10')), findsOneWidget);
  });

  testWidgets('the knock-out button fills exactly what reaches 101',
      (tester) async {
    givenAdmin(true);
    await pumpPage(tester, _gameAfterOneHand);

    await tester.tap(find.byKey(const ValueKey('cut--5-p1')));
    await tester.tap(find.byKey(const ValueKey('knockout-p1')));
    await tester.pump();

    expect(find.widgetWithText(TextField, '21'), findsOneWidget);
    expect(gameBloc.state.currentHandScores['p1'], 21);
    // Going out drops the cut so the player really reaches 101.
    expect(gameBloc.state.currentHandCuts, isEmpty);
  });

  testWidgets('typed points are capped at what reaches 101', (tester) async {
    givenAdmin(true);
    await pumpPage(tester, _gameAfterOneHand);

    await tester.enterText(find.byType(TextField).at(1), '150');
    await tester.pump();
    expect(find.widgetWithText(TextField, '51'), findsOneWidget);
    expect(gameBloc.state.currentHandScores['p2'], 51);

    await tester.tap(find.byIcon(Icons.add).at(1));
    await tester.pump();
    expect(gameBloc.state.currentHandScores['p2'], 51);
  });

  testWidgets('the speaker names the winner of a finished game',
      (tester) async {
    givenAdmin(false);
    await pumpPage(tester, _finishedGame);

    await tester.tap(find.byKey(const ValueKey('speak-scoreboard')));
    await tester.pump();

    expect(speaker.spoken, [
      'Ana, ganador, 30 puntos. Beto, eliminado, 105 puntos. '
          'Caro, eliminado, 120 puntos',
    ]);
  });

  group('finished page', () {
    Future<_FakeCelebration> pumpFinished(
      WidgetTester tester, {
      required bool celebrate,
    }) async {
      final celebration = _FakeCelebration();
      repository.game = _finishedGame;
      gameBloc = GameBloc(repository: repository)
        ..add(LoadGameEvent(_finishedGame.id));
      addTearDown(gameBloc.close);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<GameBloc>.value(value: gameBloc),
            BlocProvider<ParticipantBloc>.value(value: participantBloc),
          ],
          child: MaterialApp(
            home: GameFinishedPage(
              gameId: _finishedGame.id,
              celebrate: celebrate,
              celebration: celebration,
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump();
      return celebration;
    }

    testWidgets('celebrates the winner right after the game ends',
        (tester) async {
      givenAdmin(true);
      final celebration = await pumpFinished(tester, celebrate: true);

      expect(celebration.celebrated, ['Ana']);
      expect(find.byKey(const ValueKey('winner-fireworks')), findsOneWidget);

      await tester.pump(const Duration(seconds: 6));
      expect(find.byKey(const ValueKey('winner-fireworks')), findsNothing);
      expect(celebration.celebrated, ['Ana']);
    });

    testWidgets('reopening a result from the history stays quiet',
        (tester) async {
      givenAdmin(true);
      final celebration = await pumpFinished(tester, celebrate: false);

      expect(celebration.celebrated, isEmpty);
      expect(find.byKey(const ValueKey('winner-fireworks')), findsNothing);
    });
  });

  group('history tile', () {
    Future<void> pumpTile(WidgetTester tester, GameHistoryTile tile) {
      return tester.pumpWidget(
        MaterialApp(home: Scaffold(body: ListView(children: [tile]))),
      );
    }

    testWidgets('shows who won a finished game', (tester) async {
      await pumpTile(
        tester,
        GameHistoryTile(
          game: _finishedGame,
          onTap: () {},
          showWinner: true,
          winnerName: 'Ana',
        ),
      );

      expect(find.text('Ganador: Ana'), findsOneWidget);
      expect(find.byKey(const ValueKey('game-won-g1')), findsNothing);
    });

    testWidgets('marks the games won by the profile owner', (tester) async {
      await pumpTile(
        tester,
        GameHistoryTile(
          game: _finishedGame,
          onTap: () {},
          showWinner: true,
          winnerName: 'Ana',
          highlightWin: true,
        ),
      );

      expect(find.byKey(const ValueKey('game-won-g1')), findsOneWidget);
      expect(find.text('Ganó'), findsOneWidget);
    });
  });

  testWidgets('the entry row with cut buttons fits a phone screen',
      (tester) async {
    givenAdmin(true);
    await pumpPage(tester, _newGame);
    tester.view.physicalSize = const Size(360, 800);
    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.byKey(const ValueKey('cut--10-p3')), findsOneWidget);
  });

  testWidgets('shows the duration up to the last hand', (tester) async {
    givenAdmin(false);
    await pumpPage(tester, _gameWithCut);

    expect(find.text('Duración: 1 h 05 min'), findsOneWidget);
  });
}

const _finishedGame = GameEntity(
  id: 'g1',
  name: 'Partida',
  date: 0,
  status: 'finished',
  winnerId: 'p1',
  participantIds: ['p1', 'p2', 'p3'],
  currentDealerId: 'p2',
  currentHand: 2,
  participantStates: {
    'p1': {'score': 30, 'status': 'active'},
    'p2': {'score': 105, 'status': 'eliminated'},
    'p3': {'score': 120, 'status': 'eliminated'},
  },
  hands: [
    HandEntity(
      handNumber: 1,
      dealerId: 'p1',
      scores: {'p1': 30, 'p2': 105, 'p3': 120},
      timestamp: 1,
      finishedGame: true,
      winnerId: 'p1',
    ),
  ],
);

const _gameWithCut = GameEntity(
  id: 'g1',
  name: 'Partida',
  date: 0,
  updatedAt: 65 * 60 * 1000,
  participantIds: ['p1', 'p2', 'p3'],
  currentDealerId: 'p2',
  currentHand: 2,
  participantStates: {
    'p1': {'score': 7, 'status': 'active'},
    'p2': {'score': 10, 'status': 'active'},
    'p3': {'score': 20, 'status': 'active'},
  },
  hands: [
    HandEntity(
      handNumber: 1,
      dealerId: 'p1',
      scores: {'p1': 7, 'p2': 10, 'p3': 20},
      timestamp: 60 * 60 * 1000,
      participantStatesBefore: {
        'p1': {'score': 0, 'status': 'active'},
        'p2': {'score': 0, 'status': 'active'},
        'p3': {'score': 0, 'status': 'active'},
      },
      dealerIdBefore: 'p1',
      cutBonuses: {'p1': -5},
    ),
  ],
);

const _newGame = GameEntity(
  id: 'g1',
  name: 'Partida',
  date: 1,
  participantIds: ['p1', 'p2', 'p3'],
  currentDealerId: 'p1',
  currentHand: 1,
  participantStates: {
    'p1': {'score': 0, 'status': 'active'},
    'p2': {'score': 0, 'status': 'active'},
    'p3': {'score': 0, 'status': 'active'},
  },
);

const _gameAfterOneHand = GameEntity(
  id: 'g1',
  name: 'Partida',
  date: 1,
  participantIds: ['p1', 'p2', 'p3'],
  currentDealerId: 'p2',
  currentHand: 2,
  participantStates: {
    'p1': {'score': 80, 'status': 'active'},
    'p2': {'score': 50, 'status': 'active'},
    'p3': {'score': 20, 'status': 'active'},
  },
  hands: [
    HandEntity(
      handNumber: 1,
      dealerId: 'p1',
      scores: {'p1': 80, 'p2': 50, 'p3': 20},
      timestamp: 1,
    ),
  ],
);

const _gameWithRejoin = GameEntity(
  id: 'g1',
  name: 'Partida',
  date: 1,
  participantIds: ['p1', 'p2', 'p3'],
  currentDealerId: 'p2',
  currentHand: 2,
  participantStates: {
    'p1': {'score': 40, 'status': 'active', 'rejoinedAtHand': 1},
    'p2': {'score': 40, 'status': 'active'},
    'p3': {'score': 20, 'status': 'active'},
  },
  hands: [
    HandEntity(
      handNumber: 1,
      dealerId: 'p1',
      scores: {'p1': 105, 'p2': 40, 'p3': 20},
      timestamp: 1,
      rejoinScores: {'p1': 40},
    ),
  ],
);

class _FakeGameRepository implements GameRepository {
  GameEntity? game;
  final List<HandCommit> commits = [];

  @override
  Future<DataState<GameEntity>> getGame(String gameId) async {
    return DataSuccess(game!);
  }

  @override
  Stream<DataState<GameEntity>> watchGame(String gameId) {
    return const Stream.empty();
  }

  @override
  Future<DataState<void>> commitHand(HandCommit commit) async {
    commits.add(commit);
    return const DataSuccess(null);
  }

  @override
  Future<DataState<void>> addParticipantToGame(
    String gameId,
    String participantId, {
    int? insertIndex,
  }) async {
    return const DataSuccess(null);
  }

  @override
  Future<DataState<GameEntity>> createGame(
    String name, [
    List<String>? participantIds,
  ]) async {
    return DataSuccess(game!);
  }

  @override
  Future<DataState<List<GameEntity>>> getGameHistory() async {
    return const DataSuccess([]);
  }

  @override
  Future<DataState<void>> updateGameStatus(String gameId, String status) async {
    return const DataSuccess(null);
  }
}
