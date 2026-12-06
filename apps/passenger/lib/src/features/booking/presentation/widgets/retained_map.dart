import 'package:material_ui/material_ui.dart';

// Each native map view holds tens of megabytes of GPU and native memory, so
// at most one stays parked offstage, and none is kept while another map is
// on screen, after a memory warning, or while the app is in the background.
abstract base class RetainedMap<T extends Object> extends ChangeNotifier {
  RetainedMap() {
    _live.add(this);
    _MemoryWatcher.ensureStarted();
  }

  static final Set<RetainedMap<Object>> _live = {};

  final _key = GlobalKey();
  State? _presenter;
  T? _parked;
  bool _disposed = false;

  bool get isPresenting => _presenter != null;

  bool get isParked => _parked != null;

  /// Drops every parked map view so its native resources are freed.
  static void releaseAllParked() {
    for (final retention in _live.toList()) {
      retention.releaseParked();
    }
  }

  /// Drops this parked map view; the next visit builds a new one.
  void releaseParked() {
    if (_disposed || _parked == null) return;
    _parked = null;
    notifyListeners();
  }

  void _releaseOthers() {
    for (final retention in _live.toList()) {
      if (!identical(retention, this)) retention.releaseParked();
    }
  }

  @protected
  Widget buildView(T config);

  Widget _view(T config) => KeyedSubtree(key: _key, child: buildView(config));

  void _present(State presenter) {
    if (_disposed || isPresenting) return;
    _releaseOthers();
    _presenter = presenter;
    _parked = null;
    notifyListeners();
  }

  void _release(State presenter, {T? parkAs}) {
    if (_disposed || _presenter != presenter) return;
    if (parkAs != null) _releaseOthers();
    _presenter = null;
    _parked = parkAs;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _live.remove(this);
    super.dispose();
  }
}

final class _MemoryWatcher with WidgetsBindingObserver {
  static _MemoryWatcher? _instance;

  static void ensureStarted() {
    if (_instance != null) return;
    final watcher = _MemoryWatcher();
    WidgetsBinding.instance.addObserver(watcher);
    _instance = watcher;
  }

  @override
  void didHaveMemoryPressure() => RetainedMap.releaseAllParked();

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      RetainedMap.releaseAllParked();
    }
  }
}

class const RetainedMapParking({
  super.key,
  required this.retention,
  required this.child,
}) extends StatelessWidget {
  final RetainedMap<Object> retention;
  final Widget child;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: retention,
    child: child,
    builder: (context, child) => Stack(
      fit: StackFit.expand,
      children: [
        if (retention._parked case final config?)
          Offstage(
            child: ExcludeFocus(
              child: TickerMode(enabled: false, child: retention._view(config)),
            ),
          ),
        child!,
      ],
    ),
  );
}

class const RetainedMapPresenter<T extends Object>({
  super.key,
  required this.retention,
  required this.config,
  required this.parkedConfig,
}) extends StatefulWidget {
  final RetainedMap<T> retention;
  final T config;
  final T parkedConfig;

  @override
  State<RetainedMapPresenter<T>> createState() =>
      _RetainedMapPresenterState<T>();
}

class _RetainedMapPresenterState<T extends Object>
    extends State<RetainedMapPresenter<T>> {
  Animation<double>? _routeAnimation;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final animation = ModalRoute.of(context)?.animation;
    if (_routeAnimation != animation) {
      _routeAnimation?.removeStatusListener(_onRouteAnimation);
      _routeAnimation = animation;
      animation?.addStatusListener(_onRouteAnimation);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !(_routeAnimation?.isDismissed ?? false)) {
        widget.retention._present(this);
      }
    });
  }

  void _onRouteAnimation(AnimationStatus status) {
    if (status == AnimationStatus.dismissed) {
      widget.retention._release(this, parkAs: widget.parkedConfig);
    }
  }

  @override
  void dispose() {
    _routeAnimation?.removeStatusListener(_onRouteAnimation);
    final retention = widget.retention;
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => retention._release(this),
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final retention = widget.retention;
    return ListenableBuilder(
      listenable: retention,
      builder: (context, _) => retention._presenter == this
          ? retention._view(widget.config)
          : const SizedBox.expand(),
    );
  }
}
