import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

const Duration kRootTransitionDuration = Duration(milliseconds: 320);
const Duration kRootReverseTransitionDuration = Duration(milliseconds: 240);
const Duration kPushTransitionDuration = Duration(milliseconds: 320);
const Duration kPushReverseTransitionDuration = Duration(milliseconds: 260);
const Duration kTabTransitionDuration = Duration(milliseconds: 280);

/// Root/mode transition combining gentle fade, subtle scale, and slight lift.
CustomTransitionPage<void> buildFadeScalePage({
  required LocalKey key,
  required Widget child,
  String? name,
}) {
  return CustomTransitionPage<void>(
    key: key,
    name: name,
    transitionDuration: kRootTransitionDuration,
    reverseTransitionDuration: kRootReverseTransitionDuration,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      if (MediaQuery.disableAnimationsOf(context)) {
        return child;
      }

      final fade = CurvedAnimation(
        parent: animation,
        curve: const Interval(0.0, 0.85, curve: Curves.easeOut),
      );
      final slide = Tween<Offset>(
        begin: const Offset(0.0, 0.03),
        end: Offset.zero,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      final scale = Tween<double>(
        begin: 0.96,
        end: 1.0,
      ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
      final secondaryScale = Tween<double>(begin: 1.0, end: 0.985).animate(
        CurvedAnimation(
          parent: secondaryAnimation,
          curve: Curves.easeInOutCubic,
        ),
      );

      return FadeTransition(
        opacity: fade,
        child: SlideTransition(
          position: slide,
          child: ScaleTransition(
            scale: scale,
            child: ScaleTransition(scale: secondaryScale, child: child),
          ),
        ),
      );
    },
  );
}

/// Push/stack transition sliding in from the right with a subtle parallax exit
/// on the route underneath.
CustomTransitionPage<void> buildSlideFadePage({
  required LocalKey key,
  required Widget child,
  String? name,
}) {
  return CustomTransitionPage<void>(
    key: key,
    name: name,
    transitionDuration: kPushTransitionDuration,
    reverseTransitionDuration: kPushReverseTransitionDuration,
    child: child,
    transitionsBuilder: _buildSlideFadeTransition,
  );
}

Widget _buildSlideFadeTransition(
  BuildContext context,
  Animation<double> animation,
  Animation<double> secondaryAnimation,
  Widget child,
) {
  if (MediaQuery.disableAnimationsOf(context)) {
    return child;
  }

  final slideIn = Tween<Offset>(
    begin: const Offset(0.18, 0.0),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic));
  final fadeIn = CurvedAnimation(
    parent: animation,
    curve: const Interval(0.0, 0.78, curve: Curves.easeOut),
  );
  final slideOut =
      Tween<Offset>(begin: Offset.zero, end: const Offset(-0.06, 0.0)).animate(
        CurvedAnimation(
          parent: secondaryAnimation,
          curve: Curves.easeInOutCubic,
        ),
      );
  final scaleOut = Tween<double>(begin: 1.0, end: 0.97).animate(
    CurvedAnimation(parent: secondaryAnimation, curve: Curves.easeInOutCubic),
  );

  return SlideTransition(
    position: slideOut,
    child: ScaleTransition(
      scale: scaleOut,
      child: SlideTransition(
        position: slideIn,
        child: FadeTransition(opacity: fadeIn, child: child),
      ),
    ),
  );
}

/// Global [PageTransitionsBuilder] so standard MaterialPageRoutes match the
/// app's slide-and-fade navigation style on every platform.
class SmartSpendPageTransitionsBuilder extends PageTransitionsBuilder {
  const SmartSpendPageTransitionsBuilder();

  @override
  Widget buildTransitions<T>(
    PageRoute<T> route,
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    return _buildSlideFadeTransition(
      context,
      animation,
      secondaryAnimation,
      child,
    );
  }
}

/// Animated container for [StatefulShellRoute] branches that plays directional
/// horizontal slide + fade + subtle scale transitions while keeping every
/// branch mounted in a fixed widget tree position to preserve state.
class AnimatedBranchContainer extends StatefulWidget {
  const AnimatedBranchContainer({
    super.key,
    required this.currentIndex,
    required this.children,
    this.duration = kTabTransitionDuration,
  });

  final int currentIndex;
  final List<Widget> children;
  final Duration duration;

  @override
  State<AnimatedBranchContainer> createState() =>
      _AnimatedBranchContainerState();
}

class _AnimatedBranchContainerState extends State<AnimatedBranchContainer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late int _currentIndex;
  int? _previousIndex;
  int _direction = 1;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.currentIndex;
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
      value: 1.0,
    )..addStatusListener(_handleAnimationStatus);
  }

  void _handleAnimationStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        mounted &&
        _previousIndex != null) {
      setState(() => _previousIndex = null);
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedBranchContainer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.duration != oldWidget.duration) {
      _controller.duration = widget.duration;
    }
    if (widget.currentIndex != _currentIndex) {
      _previousIndex = _currentIndex;
      _direction = widget.currentIndex > _currentIndex ? 1 : -1;
      _currentIndex = widget.currentIndex;
      if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
        _previousIndex = null;
        _controller.value = 1.0;
      } else {
        _controller.forward(from: 0.0);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: List<Widget>.generate(widget.children.length, (index) {
          final isCurrent = index == _currentIndex;
          final isPrevious =
              _previousIndex != null &&
              index == _previousIndex &&
              _controller.isAnimating;
          final isVisible = isCurrent || isPrevious;

          return Offstage(
            offstage: !isVisible,
            child: IgnorePointer(
              ignoring: !isCurrent,
              child: TickerMode(
                enabled: isCurrent,
                child: AnimatedBuilder(
                  animation: _controller,
                  child: widget.children[index],
                  builder: (context, branchChild) {
                    double opacity = 1.0;
                    double dx = 0.0;
                    double scale = 1.0;

                    if (_previousIndex != null && _controller.isAnimating) {
                      final t = _controller.value;
                      final slideT = Curves.easeOutCubic.transform(t);
                      if (isCurrent) {
                        final fadeT = const Interval(
                          0.0,
                          0.85,
                          curve: Curves.easeOut,
                        ).transform(t);
                        opacity = fadeT;
                        dx = _direction * 0.08 * (1.0 - slideT);
                        scale = 0.985 + 0.015 * slideT;
                      } else if (isPrevious) {
                        final fadeT = const Interval(
                          0.0,
                          0.72,
                          curve: Curves.easeIn,
                        ).transform(t);
                        opacity = 1.0 - fadeT;
                        dx = -_direction * 0.06 * slideT;
                        scale = 1.0 - 0.015 * slideT;
                      } else {
                        opacity = 0.0;
                      }
                    } else if (!isCurrent) {
                      opacity = 0.0;
                    }

                    return Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: Transform.scale(
                        scale: scale,
                        child: FractionalTranslation(
                          translation: Offset(dx, 0.0),
                          child: branchChild,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          );
        }),
      ),
    );
  }
}
