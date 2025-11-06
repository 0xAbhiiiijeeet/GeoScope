import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../core/theme.dart';
import '../utils/helpers.dart';
import '../utils/constants.dart';
import 'dart:math' as math;
class ScoreMeter extends StatelessWidget {
  final double score;
  final double size;
  final bool animate;
  const ScoreMeter({
    super.key,
    required this.score,
    this.size = 200,
    this.animate = true,
  });
  @override
  Widget build(BuildContext context) {
    final scoreColor = Helpers.getScoreColor(score);
    final scoreLabel = AppConstants.getScoreLabel(score);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _ScoreMeterPainter(
              progress: 1.0,
              color: AppTheme.darkBorder,
              strokeWidth: 20,
            ),
          ),
          if (animate)
            CustomPaint(
              size: Size(size, size),
              painter: _ScoreMeterPainter(
                progress: score / 100,
                color: scoreColor,
                strokeWidth: 20,
              ),
            ).animate().scale(
                  duration: 600.ms,
                  curve: Curves.easeOutBack,
                )
          else
            CustomPaint(
              size: Size(size, size),
              painter: _ScoreMeterPainter(
                progress: score / 100,
                color: scoreColor,
                strokeWidth: 20,
              ),
            ),
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (animate)
                Text(
                  score.toStringAsFixed(0),
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontSize: size * 0.25,
                        fontWeight: FontWeight.bold,
                        color: scoreColor,
                      ),
                )
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 200.ms)
                    .scale(delay: 200.ms, duration: 400.ms)
              else
                Text(
                  score.toStringAsFixed(0),
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(
                        fontSize: size * 0.25,
                        fontWeight: FontWeight.bold,
                        color: scoreColor,
                      ),
                ),
              const SizedBox(height: 4),
              if (animate)
                Text(
                  scoreLabel,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                        fontSize: size * 0.08,
                      ),
                )
                    .animate()
                    .fadeIn(duration: 400.ms, delay: 400.ms)
              else
                Text(
                  scoreLabel,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppTheme.textSecondary,
                        fontSize: size * 0.08,
                      ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
class _ScoreMeterPainter extends CustomPainter {
  final double progress;
  final Color color;
  final double strokeWidth;
  _ScoreMeterPainter({
    required this.progress,
    required this.color,
    required this.strokeWidth,
  });
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width - strokeWidth) / 2;
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    const startAngle = -math.pi / 2; // Start from top
    final sweepAngle = 2 * math.pi * progress;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      startAngle,
      sweepAngle,
      false,
      paint,
    );
  }
  @override
  bool shouldRepaint(_ScoreMeterPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.color != color;
  }
}