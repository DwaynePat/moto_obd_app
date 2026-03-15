import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_state.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../widgets/section_header.dart';

class LiveDataScreen extends StatelessWidget {
  const LiveDataScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AppState>(builder: (ctx, state, _) {
      return Scaffold(
        backgroundColor: AppTheme.primaryBg,
        appBar: AppBar(
          backgroundColor: AppTheme.primaryBg,
          title: const Text('Live Data',
              style: TextStyle(color: AppTheme.textPrimary)),
          actions: [
            if (state.isLiveDataRunning)
              const Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: Center(child: _LiveBadge())),
          ],
        ),
        body: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _controlCard(ctx, state),
            const SizedBox(height: 20),
            if (state.isLiveDataRunning) ...[
              _chartCard(
                title: 'Engine RPM  ·  Live Trend',
                icon: Icons.speed_rounded,
                color: AppTheme.accentOrange,
                value:
                    '${state.sensors.isNotEmpty ? state.sensors[0].value.toStringAsFixed(0) : "0"} rpm',
                data: state.rpmHistory,
                maxVal: 12000,
              ),
              const SizedBox(height: 16),
              _chartCard(
                title: 'Coolant Temp  ·  Kalman Filtered',
                icon: Icons.thermostat_rounded,
                color: AppTheme.accentBlue,
                value:
                    '${state.sensors.length > 1 ? state.sensors[1].value.toStringAsFixed(1) : "0"}°C',
                data: state.tempHistory,
                maxVal: 130,
              ),
              const SizedBox(height: 20),
            ],
            SectionHeader(
              title: 'Sensor Readings',
              subtitle: state.isLiveDataRunning ? 'Live' : 'Connect first',
              icon: Icons.sensors_rounded,
            ),
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  mainAxisSpacing: 12,
                  crossAxisSpacing: 12,
                  childAspectRatio: 1.2),
              itemCount: state.sensors.length,
              itemBuilder: (_, i) => _SensorTile(sensor: state.sensors[i]),
            ),
          ]),
        ),
      );
    });
  }

  Widget _controlCard(BuildContext ctx, AppState state) {
    final connected = state.connection.status == ConnectionStatus.connected;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Row(children: [
        Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(
              state.isLiveDataRunning
                  ? 'Live Monitoring Active'
                  : 'Live Monitoring Stopped',
              style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 15,
                  fontWeight: FontWeight.w700)),
          const SizedBox(height: 4),
          Text(
              state.isLiveDataRunning
                  ? 'Real-time Kalman-filtered sensor data'
                  : connected
                      ? 'Tap to start live sensor stream'
                      : 'Connect OBD-II device first',
              style:
                  const TextStyle(color: AppTheme.textSecondary, fontSize: 12)),
        ])),
        const SizedBox(width: 12),
        GestureDetector(
          onTap: connected ? null : () => state.connect(ctx),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: connected
                  ? AppTheme.accentGreen.withAlpha(38)
                  : AppTheme.accentOrange.withAlpha(38),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: state.isLiveDataRunning
                      ? AppTheme.accentGreen.withAlpha(102)
                      : AppTheme.accentOrange.withAlpha(102)),
            ),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(
                  state.isLiveDataRunning
                      ? Icons.stop_rounded
                      : Icons.play_arrow_rounded,
                  color: state.isLiveDataRunning
                      ? AppTheme.accentGreen
                      : AppTheme.accentOrange,
                  size: 20),
              const SizedBox(width: 6),
              Text(connected ? 'Connected' : 'Connect',
                  style: TextStyle(
                      color: connected
                          ? AppTheme.accentGreen
                          : AppTheme.accentOrange,
                      fontWeight: FontWeight.w700,
                      fontSize: 14)),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _chartCard({
    required String title,
    required IconData icon,
    required Color color,
    required String value,
    required List<double> data,
    required double maxVal,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.cardBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(icon, color: color, size: 16),
          const SizedBox(width: 6),
          Text(title,
              style: const TextStyle(
                  color: AppTheme.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w600)),
          const Spacer(),
          Text(value,
              style: TextStyle(
                  color: color, fontSize: 16, fontWeight: FontWeight.w800)),
        ]),
        const SizedBox(height: 14),
        SizedBox(
            height: 60,
            child: CustomPaint(
              painter:
                  _SparklinePainter(data: data, color: color, maxValue: maxVal),
              child: const SizedBox.expand(),
            )),
      ]),
    );
  }
}

// ── Live badge ────────────────────────────────────────────────────────────────

class _LiveBadge extends StatefulWidget {
  const _LiveBadge();
  @override
  State<_LiveBadge> createState() => _LiveBadgeState();
}

class _LiveBadgeState extends State<_LiveBadge>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 900))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppTheme.accentGreen
                .withAlpha(((0.1 + _ctrl.value * 0.1) * 255).round()),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppTheme.accentGreen.withAlpha(102)),
          ),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(
                    color: AppTheme.accentGreen
                        .withAlpha(((0.6 + _ctrl.value * 0.4) * 255).round()),
                    shape: BoxShape.circle)),
            const SizedBox(width: 5),
            const Text('LIVE',
                style: TextStyle(
                    color: AppTheme.accentGreen,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1)),
          ]),
        ),
      );
}

// ── Sparkline ─────────────────────────────────────────────────────────────────

class _SparklinePainter extends CustomPainter {
  final List<double> data;
  final Color color;
  final double maxValue;
  _SparklinePainter(
      {required this.data, required this.color, required this.maxValue});

  static const double minValue = 0;

  @override
  void paint(Canvas canvas, Size size) {
    if (data.length < 2) return;
    final paint = Paint()
      ..color = color
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [color.withAlpha(77), color.withAlpha(0)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    final range = maxValue - minValue;
    final path = Path();
    final fillPath = Path();

    for (int i = 0; i < data.length; i++) {
      final x = (i / (data.length - 1)) * size.width;
      final n = ((data[i] - minValue) / range).clamp(0.0, 1.0);
      final y = size.height - n * size.height;
      if (i == 0) {
        path.moveTo(x, y);
        fillPath.moveTo(x, size.height);
        fillPath.lineTo(x, y);
      } else {
        path.lineTo(x, y);
        fillPath.lineTo(x, y);
      }
    }
    fillPath.lineTo(size.width, size.height);
    fillPath.close();
    canvas.drawPath(fillPath, fill);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _SparklinePainter old) => old.data != data;
}

// ── Sensor Tile ───────────────────────────────────────────────────────────────

class _SensorTile extends StatelessWidget {
  final SensorReading sensor;
  const _SensorTile({required this.sensor});
  @override
  Widget build(BuildContext context) {
    final color = sensor.statusColor;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.cardBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
            color:
                sensor.value > 0 ? color.withAlpha(64) : AppTheme.cardBorder),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Icon(sensor.icon, color: color, size: 16),
          const Spacer(),
          if (sensor.value > 0)
            Container(
                width: 8,
                height: 8,
                decoration:
                    BoxDecoration(color: color, shape: BoxShape.circle)),
        ]),
        const Spacer(),
        Text(
          sensor.value != 0
              ? sensor.value.toStringAsFixed(sensor.unit == 'V' ? 1 : 0)
              : '—',
          style: TextStyle(
              color: sensor.value != 0 ? color : AppTheme.textMuted,
              fontSize: 22,
              fontWeight: FontWeight.w800),
        ),
        Text(sensor.unit,
            style:
                const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
        const SizedBox(height: 4),
        Text(sensor.shortLabel,
            style: const TextStyle(
                color: AppTheme.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.8)),
        const SizedBox(height: 6),
        if (sensor.value != 0)
          ClipRRect(
              borderRadius: BorderRadius.circular(3),
              child: LinearProgressIndicator(
                  value: sensor.normalizedValue,
                  backgroundColor: AppTheme.cardBorder,
                  color: color,
                  minHeight: 4)),
      ]),
    );
  }
}
