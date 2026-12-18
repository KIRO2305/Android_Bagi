import 'package:flutter/material.dart';

const green = Color(0xff006b53);
const mint = Color(0xff97f3c6);
const gold = Color(0xffffc85c);
const pickup = 'Campus Store · корпус А';

enum Leg { idle, offer, pickup, dropoff }

class RouteMap extends StatelessWidget {
  const RouteMap(this.leg, {super.key});
  final Leg leg;
  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return ClipRRect(
      borderRadius: BorderRadius.circular(26),
      child: SizedBox(
        height: (MediaQuery.sizeOf(context).height * .31).clamp(175.0, 315.0),
        child: Stack(
          fit: StackFit.expand,
          children: [
            CustomPaint(painter: _Streets(leg, dark)),
            if (leg != Leg.idle) ...[
              _pin(
                'A',
                .39,
                .29,
                leg == Leg.dropoff ? const Color(0xff70857e) : green,
                Colors.white,
              ),
              _pin('B', .825, .60, gold, const Color(0xff2b291c)),
            ],
            _pin(
              '',
              leg == Leg.dropoff ? .32 : .14,
              leg == Leg.dropoff ? .35 : .72,
              const Color(0xff1c3851),
              Colors.white,
            ),
            Positioned(
              left: 12,
              bottom: 12,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: dark
                      ? const Color(0xdd142926)
                      : const Color(0xeeffffff),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  child: Text(
                    'Демо-схема',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pin(String text, double x, double y, Color bg, Color fg) =>
      LayoutBuilder(
        builder: (_, box) {
          final r = text.isEmpty ? 15.0 : 19.0;
          return Stack(
            children: [
              Positioned(
                left: box.maxWidth * x - r,
                top: box.maxHeight * y - r,
                child: Container(
                  width: r * 2,
                  height: r * 2,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: bg,
                    border: Border.all(color: Colors.white, width: 2.5),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 8,
                        offset: Offset(0, 3),
                      ),
                    ],
                  ),
                  child: text.isEmpty
                      ? Transform.rotate(
                          angle: .65,
                          child: Icon(
                            Icons.navigation_rounded,
                            size: 18,
                            color: fg,
                          ),
                        )
                      : Text(
                          text,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                            color: fg,
                          ),
                        ),
                ),
              ),
            ],
          );
        },
      );
}

class _Streets extends CustomPainter {
  _Streets(this.leg, this.dark);
  final Leg leg;
  final bool dark;
  @override
  void paint(Canvas c, Size s) {
    Offset p(double x, double y) => Offset(s.width * x, s.height * y);
    final paint = Paint();
    c.drawColor(
      dark ? const Color(0xff263e3c) : const Color(0xffe4e9e4),
      BlendMode.src,
    );
    c.save();
    c.translate(s.width * .5, s.height * .5);
    c.rotate(-.19);
    for (int i = -7; i < 8; i++) {
      for (int j = -6; j < 7; j++) {
        final park = (i * 7 + j * 11) % 9 == 0;
        paint.color = park
            ? (dark ? const Color(0xff315b47) : const Color(0xffbfddbf))
            : (dark ? const Color(0xff324c49) : const Color(0xffd4dcd7));
        c.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTWH(i * 65.0, j * 43.0, 58, 36),
            const Radius.circular(5),
          ),
          paint,
        );
      }
    }
    c.restore();
    void line(List<Offset> pts, Color color, double width) {
      final path = Path()..addPolygon(pts, false);
      c.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..color = color
          ..strokeJoin = StrokeJoin.round
          ..strokeCap = StrokeCap.round,
      );
    }

    line(
      [p(.61, -.1), p(.66, .22), p(.73, .37), p(.78, .79), p(.9, 1.1)],
      dark ? const Color(0xff315e70) : const Color(0xffaed8e7),
      17,
    );
    final a = [p(.14, .72), p(.27, .67), p(.245, .415), p(.39, .29)];
    final b = [
      p(.39, .29),
      p(.53, .24),
      p(.57, .57),
      p(.65, .655),
      p(.825, .60),
    ];
    final street = dark ? const Color(0xff49625d) : const Color(0xfffafcf9);
    for (final points in [
      [p(-.1, .81), ...a, ...b.skip(1), p(1.1, .5)],
      [p(.07, -.1), p(.245, .415), p(.27, .67), p(.34, 1.1)],
      [p(.48, -.1), p(.53, .24), p(.57, .57), p(.48, 1.1)],
    ]) {
      line(points, street, 12);
    }
    if (leg == Leg.idle) return;
    final color = dark ? mint : green;
    if (leg != Leg.dropoff) line(a, color, 6);
    line(
      b,
      leg == Leg.pickup
          ? (dark ? Colors.white38 : Colors.blueGrey.shade300)
          : color,
      leg == Leg.pickup ? 3 : 6,
    );
  }

  @override
  bool shouldRepaint(_Streets old) => old.dark != dark || old.leg != leg;
}
