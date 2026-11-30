import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'active_ride_screen.dart';
import 'map_painter.dart';
import 'ride_service.dart';
import 'theme.dart';

const int _countdownSeconds = 15;

/// Accueil chauffeur : en ligne / hors ligne, demandes de course en direct.
class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> with TickerProviderStateMixin {
  late final AnimationController _pulse;
  late final AnimationController _countdown;
  StreamSubscription<List<RideRequest>>? _sub;
  List<RideRequest> _last = const [];
  final Set<String> _handled = <String>{};
  RideRequest? _current;
  bool _online = false;
  bool _inRide = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(vsync: this, duration: const Duration(seconds: 8))
      ..repeat();
    _countdown = AnimationController(
        vsync: this, duration: const Duration(seconds: _countdownSeconds))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) _decline();
      });
  }

  @override
  void dispose() {
    _sub?.cancel();
    _pulse.dispose();
    _countdown.dispose();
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

  void _setOnline(bool value) {
    HapticFeedback.selectionClick();
    setState(() => _online = value);
    if (value) {
      try {
        _sub = RideService.watchPending().listen(
          (list) {
            _last = list;
            _evaluate();
          },
          onError: (_) => _snack('Connexion au serveur impossible'),
        );
      } catch (_) {
        _snack('Connexion au serveur impossible');
        setState(() => _online = false);
      }
    } else {
      _sub?.cancel();
      _sub = null;
      _countdown.stop();
      _last = const [];
      setState(() => _current = null);
    }
  }

  /// Choisit la demande à afficher (la plus ancienne non traitée).
  void _evaluate() {
    if (!mounted || !_online || _inRide || _busy) return;

    final cur = _current;
    if (cur != null && !_last.any((r) => r.id == cur.id)) {
      // Demande prise par un autre chauffeur, annulée ou expirée.
      _countdown.stop();
      setState(() => _current = null);
    }

    if (_current == null) {
      final next = _last.where((r) => !_handled.contains(r.id)).toList()
        ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
      if (next.isNotEmpty) {
        setState(() => _current = next.first);
        _countdown.forward(from: 0);
        HapticFeedback.heavyImpact();
        SystemSound.play(SystemSoundType.alert);
      }
    }
  }

  void _decline() {
    final cur = _current;
    if (cur == null) return;
    _handled.add(cur.id);
    _countdown.stop();
    setState(() => _current = null);
    _evaluate();
  }

  Future<void> _accept() async {
    final r = _current;
    if (r == null || _busy) return;
    setState(() => _busy = true);
    _countdown.stop();
    try {
      final ok = await RideService.accept(r.id, kDriverName);
      if (!mounted) return;
      _handled.add(r.id);
      if (!ok) {
        setState(() {
          _current = null;
          _busy = false;
        });
        _snack('Cette course a déjà été prise ou annulée.');
        _evaluate();
        return;
      }
      HapticFeedback.mediumImpact();
      setState(() {
        _current = null;
        _busy = false;
        _inRide = true;
      });
      await Navigator.push(
        context,
        premiumRoute<void>(ActiveRideScreen(request: r)),
      );
      if (!mounted) return;
      _inRide = false;
      _evaluate();
    } catch (_) {
      if (!mounted) return;
      setState(() => _busy = false);
      _snack('Impossible d\'accepter : vérifiez la connexion.');
      _countdown.forward(from: _countdown.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cur = _current;

    return Stack(
      children: [
        Positioned.fill(
          child: RepaintBoundary(
            child: CustomPaint(
              painter: DriverMapPainter(
                pulse: _pulse,
                online: _online,
                showRoute: cur != null,
                pickupLabel: cur?.clientName ?? 'Client',
                destLabel: cur == null ? '' : '${cur.destination} · ${cur.minutes} min',
              ),
            ),
          ),
        ),
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: SafeArea(bottom: false, child: _header()),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            switchInCurve: Curves.easeOutCubic,
            transitionBuilder: (child, anim) => SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0, 0.15),
                end: Offset.zero,
              ).animate(anim),
              child: FadeTransition(opacity: anim, child: child),
            ),
            child: cur != null ? _requestPanel(cur) : _statsPanel(),
          ),
        ),
      ],
    );
  }

  // ── En-tête ────────────────────────────────────────────────

  Widget _header() {
    final h = DateTime.now().hour;
    final greeting = h < 12 ? 'Bonjour' : (h < 18 ? 'Bon après-midi' : 'Bonsoir');

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      child: Column(
        children: [
          Row(
            children: [
              GoldAvatar(initials: initialsOf(kDriverName)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      greeting,
                      style: const TextStyle(
                          color: AppColors.muted, fontSize: 13, height: 1.2),
                    ),
                    const Text(
                      'Mohamed',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: () => showDemoSnack(context, 'Notifications'),
                child: const Glass(
                  radius: 18,
                  padding: EdgeInsets.all(12),
                  child: Icon(Icons.notifications_none_rounded,
                      color: AppColors.text, size: 23),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Glass(
            radius: 24,
            padding: const EdgeInsets.fromLTRB(16, 10, 12, 10),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _online ? AppColors.green : AppColors.muted,
                    boxShadow: _online
                        ? [
                            BoxShadow(
                              color: AppColors.green.withOpacity(0.6),
                              blurRadius: 8,
                            ),
                          ]
                        : const [],
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    _online ? 'En ligne · prêt à rouler' : 'Hors ligne',
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                _OnlineToggle(value: _online, onChanged: _setOnline),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Panneau de statistiques ────────────────────────────────

  Widget _statsPanel() {
    return GoldPanel(
      key: const ValueKey('stats'),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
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
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _stat(
                    'Gains du jour',
                    ValueListenableBuilder<int>(
                      valueListenable: todayEarnings,
                      builder: (context, v, _) => ShaderMask(
                        shaderCallback: (r) =>
                            AppColors.goldGradient.createShader(r),
                        child: Text(
                          '$v $kCurrency',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                  ),
                  _stat(
                    'Courses',
                    ValueListenableBuilder<int>(
                      valueListenable: todayRides,
                      builder: (context, v, _) => Text(
                        '$v',
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 26,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  _stat(
                    'En ligne',
                    const Text(
                      '5 h 20',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 26,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: AppColors.surface2,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.white.withOpacity(0.07)),
                ),
                child: Row(
                  children: [
                    Icon(
                      _online
                          ? Icons.radar_rounded
                          : Icons.power_settings_new_rounded,
                      color: AppColors.gold,
                      size: 22,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        _online
                            ? 'En attente de demandes de course…'
                            : 'Passez en ligne pour recevoir des demandes.',
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(String label, Widget value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(color: AppColors.muted, fontSize: 12.5)),
        const SizedBox(height: 4),
        value,
      ],
    );
  }

  // ── Panneau « nouvelle demande » ───────────────────────────

  Widget _requestPanel(RideRequest r) {
    return GoldPanel(
      key: ValueKey(r.id),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'NOUVELLE DEMANDE',
                          style: TextStyle(
                            color: AppColors.gold,
                            fontSize: 11.5,
                            letterSpacing: 1.4,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        ShaderMask(
                          shaderCallback: (rect) =>
                              AppColors.goldGradient.createShader(rect),
                          child: Text(
                            '${r.price} $kCurrency',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 34,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedBuilder(
                    animation: _countdown,
                    builder: (context, _) {
                      final left = 1 - _countdown.value;
                      final secs = (left * _countdownSeconds).ceil();
                      return SizedBox(
                        width: 56,
                        height: 56,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Positioned.fill(
                              child: CircularProgressIndicator(
                                value: left,
                                strokeWidth: 4.5,
                                color: AppColors.gold,
                                backgroundColor: Colors.white12,
                              ),
                            ),
                            Text(
                              '$secs',
                              style: const TextStyle(
                                color: AppColors.text,
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  GoldAvatar(initials: initialsOf(r.clientName), size: 44),
                  const SizedBox(width: 12),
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
                        Row(
                          children: [
                            const Icon(Icons.star_rounded,
                                color: AppColors.gold, size: 16),
                            const SizedBox(width: 3),
                            Text(
                              '${r.clientRating}',
                              style: const TextStyle(
                                  color: AppColors.muted, fontSize: 12.5),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withOpacity(0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      r.rideType,
                      style: const TextStyle(
                        color: AppColors.goldLight,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _routeBlock(r),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    flex: 2,
                    child: SizedBox(
                      height: 62,
                      child: OutlinedButton(
                        onPressed: _busy ? null : _decline,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.muted,
                          side: BorderSide(color: Colors.white.withOpacity(0.18)),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                        ),
                        child: const Text(
                          'Refuser',
                          style: TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 3,
                    child: ShimmerButton(
                      onTap: _busy ? null : _accept,
                      child: _busy
                          ? const SizedBox(
                              width: 26,
                              height: 26,
                              child: CircularProgressIndicator(
                                strokeWidth: 3,
                                color: kInk,
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(Icons.check_rounded, color: kInk, size: 26),
                                SizedBox(width: 8),
                                Text(
                                  'Accepter',
                                  style: TextStyle(
                                    color: kInk,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _routeBlock(RideRequest r) {
    Widget marker(bool filled) => Container(
          width: 10,
          height: 10,
          decoration: filled
              ? const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppColors.goldGradient,
                )
              : BoxDecoration(
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: AppColors.gold, width: 2),
                ),
        );

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.surface2,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              marker(true),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  r.pickup,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: 2,
                height: 16,
                color: AppColors.gold.withOpacity(0.4),
              ),
            ),
          ),
          Row(
            children: [
              marker(false),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  r.destination,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${r.km} km · ${r.minutes} min',
                style: const TextStyle(
                  color: AppColors.goldLight,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Interrupteur en ligne / hors ligne.
class _OnlineToggle extends StatelessWidget {
  const _OnlineToggle({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        width: 60,
        height: 34,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(17),
          gradient: value ? AppColors.goldGradient : null,
          color: value ? null : Colors.white12,
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 26,
            height: 26,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: value ? kInk : Colors.white70,
            ),
          ),
        ),
      ),
    );
  }
}
