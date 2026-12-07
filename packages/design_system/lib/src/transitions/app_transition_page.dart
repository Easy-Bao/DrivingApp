import 'package:design_system/src/transitions/app_transitions.dart';
import 'package:design_system/src/transitions/page_transition.dart';
import 'package:material_ui/material_ui.dart';

enum AppPageTransitionKind { push, fade, modal, none }

class AppTransitionPage<T> extends Page<T> {
  const AppTransitionPage.push({
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
    this.fromRight = true,
    this.transitionDuration = AppTransitions.pushDuration,
    Duration? reverseTransitionDuration,
    required this.child,
  }) : transitionKind = AppPageTransitionKind.push,
       reverseTransitionDuration =
           reverseTransitionDuration ?? AppTransitions.pushReverseDuration;

  const AppTransitionPage.fade({
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
    this.transitionDuration = AppTransitions.fadeDuration,
    Duration? reverseTransitionDuration,
    required this.child,
  }) : transitionKind = AppPageTransitionKind.fade,
       fromRight = true,
       reverseTransitionDuration =
           reverseTransitionDuration ?? AppTransitions.fadeReverseDuration;

  const AppTransitionPage.modal({
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
    this.transitionDuration = AppTransitions.modalDuration,
    Duration? reverseTransitionDuration,
    required this.child,
  }) : transitionKind = AppPageTransitionKind.modal,
       fromRight = true,
       reverseTransitionDuration =
           reverseTransitionDuration ?? AppTransitions.modalReverseDuration;

  const AppTransitionPage.none({
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
    required this.child,
  }) : transitionKind = AppPageTransitionKind.none,
       fromRight = true,
       transitionDuration = Duration.zero,
       reverseTransitionDuration = Duration.zero;

  final AppPageTransitionKind transitionKind;
  final bool fromRight;
  final Duration transitionDuration;
  final Duration reverseTransitionDuration;
  final Widget child;

  Widget buildTransition(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    if (transitionKind == AppPageTransitionKind.none ||
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false)) {
      return child;
    }

    switch (transitionKind) {
      case AppPageTransitionKind.push:
        return buildHorizontalPushTransition(
          context,
          animation,
          secondaryAnimation,
          child,
          fromRight: fromRight,
        );
      case AppPageTransitionKind.fade:
        return FadeTransition(
          opacity: cachedRouteTransitionCurve(animation),
          child: child,
        );
      case AppPageTransitionKind.modal:
        final slide = Tween<Offset>(
          begin: const Offset(0.0, 1.0),
          end: Offset.zero,
        ).animate(cachedSheetTransitionCurve(animation));
        return SlideTransition(position: slide, child: child);
      case AppPageTransitionKind.none:
        return child;
    }
  }

  @override
  Route<T> createRoute(BuildContext context) =>
      _AppTransitionPageRoute<T>(page: this);
}

class _AppTransitionPageRoute<T> extends PageRoute<T> {
  _AppTransitionPageRoute({required AppTransitionPage<T> page})
    : super(settings: page);

  AppTransitionPage<T> get _page => settings as AppTransitionPage<T>;

  @override
  Color? get barrierColor => null;

  @override
  String? get barrierLabel => null;

  @override
  bool get maintainState => true;

  @override
  bool get opaque => true;

  @override
  Duration get transitionDuration => _page.transitionDuration;

  @override
  Duration get reverseTransitionDuration => _page.reverseTransitionDuration;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => Semantics(
    scopesRoute: true,
    explicitChildNodes: true,
    child: _page.child,
  );

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) => _page.buildTransition(context, animation, secondaryAnimation, child);
}
