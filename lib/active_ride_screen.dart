import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'map_painter.dart';
import 'ride_service.dart';
import 'theme.dart';

/// Course en cours : le chauffeur fait avancer le statut (arrivé → démarré →
/// terminé). Le client voit chaque changement en direct dans son app.
class ActiveRideScreen extends StatefulWidget {
  const ActiveRideScreen({super.key, required this.request});

  final RideRequest request;

  @override
  State<ActiveRideScreen> createState() => _ActiveRideScreenState();
}

class _ActiveRideScreenState extends State<ActiveRideScreen>
    with TickerProviderStateMixin {
  late final AnimationController _pulse;
  late final AnimationController _move;
  StreamSubscription<RideRequest?>? _sub;
  String _status = 'accepted';
  bool _busy = false;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 6))
      ..repeat();
    _move = AnimationController(vsync: this, duration: const Duration(seconds: 30));
    _move.animateTo(0.45,
        duration: const Duration(seconds: 25), curve: Curves.linear);

    // Détecte une annulation faite par le client.
    _sub = RideService.watchOne(widget.request.id).listen(
      (r) {
        if (r != null && r.status == 'cancelled' && !_closing && mounted) {
          _closing = true;
          _snack('Le client a annulé la course.');
          Navigator.pop(context);
        }
      },
      onError: (_) {},
    );
  }

  @override
  void dispose() {
    _sub?.cancel();
    _pulse.dispose();
    _move.dispose();
    super.dispose();
  }

  void _snack(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: AppColors.surface2,
        content: Text(text),
      ),
    );
  }

  Future<void> _advance() async {
    if (_busy || _closing) return;
    final next = switch (_status) {
      'accepted' => 'arrived',
      'arrived' => 'started',
      _ => 'completed',
    };
    setState(() => _busy = true);
    try {
      await RideService.setStatus(widget.request.id, next);
      if (!mounted) return;
      HapticFeedback.mediumImpact();
      setState(() {
        _status = next;
        _busy = false;
      });
      switch (next) {
        case 'arrived':
          _move.animateTo(0.5,
              duration: const Duration(milliseconds: 1200),
              curve: Curves.easeInOut);
          break;
        case 'started':
          _move.animateTo(0.97,
              duration: const Duration(seconds: 30), curve: Curves.linear);
          break;
        case 'completed':
          _move.animateTo(1.0, duration: const Duration(milliseconds: 600));
          _finish();
          break;
      }
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack('Action impossible : vérifiez la connexion.');
    }
  }

  Future<void> _finish() async {
    _closing = true;
    todayEarnings.value += widget.request.price;
    todayRides.value += 1;
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _SummaryDialog(price: widget.request.price),
    );
    if (mounted) Navigator.pop(context);
  }

  Future<void> _cancel() async {
    if (_busy || _closing) return;
    _closing = true;
    try {
      await RideService.setStatus(widget.request.id, 'cancelled');
    } catch (_) {
      // Le client verra tout de même la course expirer.
    }
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.request;

    return PopScope(
      canPop: false,
      child: Scaffold(
        body: Stack(
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: DriverMapPainter(
                    pulse: _pulse,
                    move: _move,
                    showRoute: true,
                    pickupLabel: r.clientName,
                    destLabel: '${r.destination} · ${r.minutes} min',
                  ),
                ),
              ),
            ),
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Glass(
                      radius: 30,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Course ${r.rideType}',
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const Text('  ·  ',
                              style: TextStyle(color: AppColors.muted)),
                          Text(
                            '${r.price} $kCurrency',
                            style: const TextStyle(
                              color: AppColors.goldLight,
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned(left: 0, right: 0, bottom: 0, child: _panel(r)),
          ],
        ),
      ),
    );
  }

  Widget _panel(RideRequest r) {
    final (title, subtitle, icon, actionLabel, actionIcon) = switch (_status) {
      'accepted' => (
          'En route vers le client',
          'Rejoignez : ${r.pickup}',
          Icons.navigation_rounded,
          'Je suis arrivé',
          Icons.place_rounded,
        ),
      'arrived' => (
          'Vous êtes arrivé',
          'En attente de ${r.clientName}',
          Icons.hail_rounded,
          'Démarrer la course',
          Icons.play_arrow_rounded,
        ),
      _ => (
          'Course en cours',
          'Direction ${r.destination}',
          Icons.local_taxi_rounded,
          'Terminer la course',
          Icons.flag_rounded,
        ),
    };
    final step = switch (_status) {
      'accepted' => 0,
      'arrived' => 1,
      _ => 2,
    };

    return GoldPanel(
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      gradient: AppColors.goldGradient,
                    ),
                    child: Icon(icon, color: kInk, size: 26),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.goldLight,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  for (int i = 0; i < 3; i++) ...[
                    Expanded(
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 300),
                        height: 5,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(3),
                          color: i <= step ? AppColors.gold : Colors.white12,
                        ),
                      ),
                    ),
                    if (i != 2) const SizedBox(width: 6),
                  ],
                ],
              ),
              const SizedBox(height: 6),
              const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Vers le client',
                      style: TextStyle(color: AppColors.muted, fontSize: 11)),
                  Text('Arrivé',
                      style: TextStyle(color: AppColors.muted, fontSize: 11)),
                  Text('En course',
                      style: TextStyle(color: AppColors.muted, fontSize: 11)),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: Colors.white.withOpacity(0.07)),
                ),
                child: Row(
                  children: [
                    GoldAvatar(initials: initialsOf(r.clientName), size: 52),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            r.clientName,
                            style: const TextStyle(
                              color: AppColors.text,
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Row(
                            children: [
                              const Icon(Icons.star_rounded,
                                  color: AppColors.gold, size: 16),
                              const SizedBox(width: 3),
                              Text(
                                '${r.clientRating} · ${r.km} km · ${r.minutes} min',
                                style: const TextStyle(
                                    color: AppColors.muted, fontSize: 12.5),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    _roundAction(Icons.call_rounded, 'Appel'),
                    const SizedBox(width: 8),
                    _roundAction(Icons.chat_bubble_rounded, 'Message'),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              ShimmerButton(
                onTap: _busy ? null : _advance,
                child: _busy
                    ? const SizedBox(
                        width: 26,
                        height: 26,
                        child: CircularProgressIndicator(
                          strokeWidth: 3,
                          color: kInk,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(actionIcon, color: kInk, size: 26),
                          const SizedBox(width: 8),
                          Text(
                            actionLabel,
                            style: const TextStyle(
                              color: kInk,
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
              ),
              if (_status != 'started')
                TextButton(
                  onPressed: _cancel,
                  child: const Text(
                    'Annuler la course',
                    style: TextStyle(
                      color: Color(0xFFFF6B6B),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                )
              else
                const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _roundAction(IconData icon, String label) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.lightImpact();
        showDemoSnack(context, label);
      },
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.gold.withOpacity(0.12),
          border: Border.all(color: AppColors.gold.withOpacity(0.35)),
        ),
        child: Icon(icon, color: AppColors.gold, size: 20),
      ),
    );
  }
}

class _SummaryDialog extends StatelessWidget {
  const _SummaryDialog({required this.price});

  final int price;

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0.0, end: 1.0),
              duration: const Duration(milliseconds: 800),
              curve: Curves.elasticOut,
              builder: (context, v, child) =>
                  Transform.scale(scale: v, child: child),
              child: Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.goldGradient,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.gold.withOpacity(0.45),
                      blurRadius: 30,
                    ),
                  ],
                ),
                child: const Icon(Icons.check_rounded, color: kInk, size: 48),
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'Course terminée',
              style: TextStyle(
                color: AppColors.text,
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            ShaderMask(
              shaderCallback: (r) => AppColors.goldGradient.createShader(r),
              child: Text(
                '+$price $kCurrency',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Ajouté à vos gains du jour',
              style: TextStyle(color: AppColors.muted, fontSize: 13),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.gold,
                  side: BorderSide(color: AppColors.gold.withOpacity(0.5)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: const Text(
                  'Continuer',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
