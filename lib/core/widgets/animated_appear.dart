import 'package:flutter/material.dart';

/// بيظهر العنصر بحركة ناعمة (يطلع من تحت شوية ويظهر بالتدريج).
/// index بيأخّر الظهور شوية لكل عنصر عشان القايمة تظهر متدرّجة.
class AnimatedAppear extends StatelessWidget {
  const AnimatedAppear({super.key, required this.child, this.index = 0});

  final Widget child;
  final int index;

  static const _base = Duration(milliseconds: 350);

  @override
  Widget build(BuildContext context) {
    // لو المستخدم مقفل الحركات من إعدادات الجهاز: من غير حركة
    if (MediaQuery.disableAnimationsOf(context)) return child;

    final delayMs = 45 * (index > 8 ? 8 : index);
    final total = _base + Duration(milliseconds: delayMs);
    final start = delayMs / total.inMilliseconds;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      curve: Interval(start, 1, curve: Curves.easeOutCubic),
      builder: (context, value, child) => Opacity(
        opacity: value,
        child: Transform.translate(
          offset: Offset(0, 18 * (1 - value)),
          child: child,
        ),
      ),
      child: child,
    );
  }
}