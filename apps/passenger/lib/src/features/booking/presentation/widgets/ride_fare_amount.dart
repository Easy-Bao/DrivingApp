import 'package:design_system/design_system.dart';
import 'package:foundation/foundation.dart';
import 'package:material_ui/material_ui.dart';

typedef _Wheel = ({double digit, double width, double share});

class const RideFareAmount({super.key, required this.amount})
    extends StatefulWidget {
  final double amount;

  @override
  State<RideFareAmount> createState() => _RideFareAmountState();
}

class _RideFareAmountState extends State<RideFareAmount>
    with SingleTickerProviderStateMixin {
  static final _digit = RegExp('[0-9]');
  static const _edgeFade = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [
      Colors.transparent,
      Colors.black,
      Colors.black,
      Colors.transparent,
    ],
    stops: [0, 0.12, 0.88, 1],
  );

  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.count,
    value: 1,
  );
  late final CurvedAnimation _progress = CurvedAnimation(
    parent: _controller,
    curve: Curves.easeOutCubic,
  );

  TextStyle? _style;
  List<double> _digitWidths = const [];
  double _height = 0;
  String _text = '';
  List<_Wheel> _from = const [];
  List<_Wheel> _to = const [];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final style = context.textStyles.headlineLarge?.copyWith(
      fontSize: 32,
      color: context.colorScheme.onSurface,
      letterSpacing: -0.8,
      height: 1.15,
      fontWeight: MediaQuery.boldTextOf(context) ? FontWeight.bold : null,
    );
    final painter = TextPainter(
      textDirection: TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
    );
    _style = style;
    _digitWidths = [
      for (var digit = 0; digit < 10; digit++)
        (painter
              ..text = TextSpan(text: '$digit', style: style)
              ..layout())
            .width,
    ];
    _height = painter.height;
    painter.dispose();
    _text = formatPesoAmount(widget.amount);
    _to = _from = _restingWheels(_text);
    _controller.value = 1;
  }

  @override
  void didUpdateWidget(RideFareAmount oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.amount == widget.amount) return;
    final text = formatPesoAmount(widget.amount);
    final current = _wheels;
    final next = _restingWheels(text);
    final isRising = widget.amount > oldWidget.amount;
    final count = current.length > next.length ? current.length : next.length;
    _from = [
      for (var place = 0; place < count; place++)
        place < current.length
            ? current[place]
            : (digit: 0, width: 0, share: 0),
    ];
    _to = [
      for (var place = 0; place < count; place++)
        place < next.length
            ? (
                digit: _turn(
                  _from[place].digit,
                  next[place].digit,
                  isRising: isRising,
                ),
                width: next[place].width,
                share: 1,
              )
            : (digit: _from[place].digit, width: 0, share: 0),
    ];
    if (next.length >= current.length) _text = text;
    if (AppMotion.reduceMotion(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _progress.dispose();
    _controller.dispose();
    super.dispose();
  }

  List<_Wheel> _restingWheels(String text) => [
    for (final match in _digit.allMatches(text).toList().reversed)
      if (int.parse(match[0]!) case final digit)
        (digit: digit.toDouble(), width: _digitWidths[digit], share: 1),
  ];

  List<_Wheel> get _wheels => [
    for (var place = 0; place < _to.length; place++)
      (
        digit: _between(_from[place].digit, _to[place].digit),
        width: _between(_from[place].width, _to[place].width),
        share: _between(_from[place].share, _to[place].share),
      ),
  ];

  double _between(double from, double to) =>
      _controller.isCompleted ? to : from + (to - from) * _progress.value;

  double _turn(double from, double digit, {required bool isRising}) {
    final steps = (isRising ? digit - from : from - digit) % 10;
    final shortest = steps > 9.5 ? steps - 10 : steps;
    return (isRising ? from + shortest : from - shortest).roundToDouble();
  }

  Widget _buildWheel(_Wheel wheel) {
    final digit = wheel.digit.floor();
    final turned = wheel.digit - digit;
    final column = SizedBox(
      width: wheel.width,
      height: _height,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          for (final (face, offset) in [
            (digit, -turned),
            if (turned > 0) (digit + 1, 1 - turned),
          ])
            Positioned.fill(
              child: FractionalTranslation(
                translation: Offset(0, offset),
                child: OverflowBox(
                  maxWidth: double.infinity,
                  child: Text('${face % 10}', style: _style),
                ),
              ),
            ),
        ],
      ),
    );
    return wheel.share < 1 ? ClipRect(child: column) : column;
  }

  @override
  Widget build(BuildContext context) => Semantics(
    label: formatPesoAmount(widget.amount),
    excludeSemantics: true,
    child: AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final wheels = _wheels;
        var place = wheels.length;
        final amount = Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final character in _text.split(''))
              if (_digit.hasMatch(character)) ...[
                if (wheels[--place].share > 0) _buildWheel(wheels[place]),
              ] else if (character != ',')
                Text(character, style: _style)
              else if (wheels[place].share > 0)
                ClipRect(
                  child: Align(
                    widthFactor: wheels[place].share,
                    child: Text(character, style: _style),
                  ),
                ),
          ],
        );
        if (_controller.isCompleted) return amount;
        return ClipRect(
          child: ShaderMask(
            blendMode: BlendMode.dstIn,
            shaderCallback: _edgeFade.createShader,
            child: amount,
          ),
        );
      },
    ),
  );
}
