import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';

class ProfileSessionLoader extends StatefulWidget {
  const ProfileSessionLoader({super.key, required this.child});

  final Widget child;

  @override
  State<ProfileSessionLoader> createState() => _ProfileSessionLoaderState();
}

class _ProfileSessionLoaderState extends State<ProfileSessionLoader> {
  @override
  void initState() {
    super.initState();
    _loadFor(BlocProvider.of<SessionBloc>(context).state);
  }

  void _loadFor(SessionState session) {
    if (session is! AuthenticatedSession) return;
    unawaited(BlocProvider.of<ProfileCubit>(context).loadProfile());
  }

  /// Shell tabs stay mounted across sign-in, and signing out resets the
  /// profile cubit, so a load started before the passenger was authenticated
  /// is discarded. Reloading on each new authenticated passenger keeps the
  /// photo and details current without waiting for another screen to refresh.
  static bool _isNewPassenger(SessionState previous, SessionState current) =>
      current is AuthenticatedSession &&
      (previous is! AuthenticatedSession ||
          previous.passengerId != current.passengerId);

  @override
  Widget build(BuildContext context) => BlocListener<SessionBloc, SessionState>(
    listenWhen: _isNewPassenger,
    listener: (_, session) => _loadFor(session),
    child: widget.child,
  );
}
