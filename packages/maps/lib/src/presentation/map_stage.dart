import 'package:design_system/design_system.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

/// Lets a page and the map behind it share what the other one covers.
///
/// Wrap the page with this, and its bottom sheet with [MapStageSheet], so the
/// map can keep its messages above the sheet.
class MapStage extends StatefulWidget {
  const MapStage({super.key, required this.child});

  final Widget child;

  static MapStageState? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_MapStageScope>()?.stage;

  @override
  State<MapStage> createState() => MapStageState();
}

class MapStageState extends State<MapStage> {
  final ValueNotifier<double> sheetHeight = ValueNotifier(0);
  final ValueNotifier<bool> isMapMissing = ValueNotifier(false);

  @override
  void dispose() {
    sheetHeight.dispose();
    isMapMissing.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      _MapStageScope(stage: this, child: widget.child);
}

class _MapStageScope extends InheritedWidget {
  const _MapStageScope({required this.stage, required super.child});

  final MapStageState stage;

  @override
  bool updateShouldNotify(_MapStageScope oldWidget) => stage != oldWidget.stage;
}

/// Marks the sheet that covers the bottom of the map.
class MapStageSheet extends SingleChildRenderObjectWidget {
  const MapStageSheet({super.key, required super.child});

  @override
  RenderObject createRenderObject(BuildContext context) =>
      RenderMapStageSheet(MapStage.maybeOf(context));

  @override
  void updateRenderObject(
    BuildContext context,
    covariant RenderMapStageSheet renderObject,
  ) => renderObject.stage = MapStage.maybeOf(context);
}

class RenderMapStageSheet extends RenderProxyBox {
  RenderMapStageSheet(this.stage);

  MapStageState? stage;

  @override
  void performLayout() {
    super.performLayout();
    if (stage == null || stage?.sheetHeight.value == size.height) return;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (attached && hasSize) stage?.sheetHeight.value = size.height;
    });
  }
}

/// A marker drawn over the middle of the map. It fades while there is no map.
class MapStagePin extends StatelessWidget {
  const MapStagePin({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final stage = MapStage.maybeOf(context);
    if (stage == null) return child;
    return ValueListenableBuilder(
      valueListenable: stage.isMapMissing,
      child: child,
      builder: (context, isMapMissing, child) => AnimatedOpacity(
        opacity: isMapMissing ? 0 : 1,
        duration: AppMotion.resolveDuration(context, AppMotion.fast),
        curve: AppMotion.easeOut,
        child: child,
      ),
    );
  }
}
