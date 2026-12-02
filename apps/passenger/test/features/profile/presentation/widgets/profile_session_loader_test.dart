import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_session_loader.dart';

class _MockProfileCubit extends MockCubit<ProfileState>
    implements ProfileCubit {}

class _MockSessionBloc extends MockBloc<SessionEvent, SessionState>
    implements SessionBloc {}

void main() {
  late _MockProfileCubit profileCubit;
  late _MockSessionBloc sessionBloc;
  late StreamController<SessionState> sessionStates;

  setUp(() {
    profileCubit = _MockProfileCubit();
    sessionBloc = _MockSessionBloc();
    sessionStates = StreamController<SessionState>.broadcast();
    when(() => profileCubit.state).thenReturn(const ProfileState());
    when(() => profileCubit.loadProfile()).thenAnswer((_) async {});
    when(() => sessionBloc.stream).thenAnswer((_) => sessionStates.stream);
  });

  tearDown(() => sessionStates.close());

  Future<void> pumpLoader(WidgetTester tester, SessionState initial) async {
    when(() => sessionBloc.state).thenReturn(initial);
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<SessionBloc>.value(value: sessionBloc),
          BlocProvider<ProfileCubit>.value(value: profileCubit),
        ],
        child: const ProfileSessionLoader(child: SizedBox.shrink()),
      ),
    );
  }

  Future<void> emitSession(WidgetTester tester, SessionState session) async {
    when(() => sessionBloc.state).thenReturn(session);
    sessionStates.add(session);
    await tester.pump();
  }

  testWidgets('loads the profile when mounted for a signed-in passenger', (
    tester,
  ) async {
    await pumpLoader(
      tester,
      const AuthenticatedSession(passengerId: 'passenger-1'),
    );

    verify(() => profileCubit.loadProfile()).called(1);
  });

  testWidgets('loads the profile once the passenger signs in after mount', (
    tester,
  ) async {
    await pumpLoader(tester, const GuestSession());
    verifyNever(() => profileCubit.loadProfile());

    await emitSession(
      tester,
      const AuthenticatedSession(passengerId: 'passenger-1'),
    );

    verify(() => profileCubit.loadProfile()).called(1);
  });

  testWidgets('reloads only when a different passenger signs in', (
    tester,
  ) async {
    await pumpLoader(tester, const SessionLoading());

    await emitSession(
      tester,
      const AuthenticatedSession(passengerId: 'passenger-1'),
    );
    await emitSession(
      tester,
      const AuthenticatedSession(
        passengerId: 'passenger-1',
        passengerName: 'Ana',
      ),
    );
    verify(() => profileCubit.loadProfile()).called(1);

    await emitSession(
      tester,
      const AuthenticatedSession(passengerId: 'passenger-2'),
    );
    verify(() => profileCubit.loadProfile()).called(1);
  });
}
