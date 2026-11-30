import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'theme.dart';

Widget _title(String text) {
  return ShaderMask(
    shaderCallback: (r) => AppColors.goldGradient.createShader(r),
    child: Text(
      text,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 30,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
    ),
  );
}

BoxDecoration _card() {
  return BoxDecoration(
    color: AppColors.surface2,
    borderRadius: BorderRadius.circular(24),
    border: Border.all(color: Colors.white.withOpacity(0.07)),
  );
}

// ─────────────────────────────────────────────────────────────
//  GAINS (données de démonstration)
// ─────────────────────────────────────────────────────────────

class EarningsTab extends StatelessWidget {
  const EarningsTab({super.key});

  static const List<int> _week = [3200, 4100, 2800, 5200, 4850, 3900, 2400];
  static const List<String> _days = ['L', 'M', 'M', 'J', 'V', 'S', 'D'];

  static const List<(String, String, int)> _recent = [
    ('Marché Capitale', 'Hier · 18:42', 180),
    ('Aéroport international Oumtounsy', 'Hier · 15:10', 400),
    ('Hôpital Cheikh Zayed', 'Hier · 11:25', 120),
    ('Plage de Nouakchott', 'Lun. · 20:05', 320),
  ];

  @override
  Widget build(BuildContext context) {
    final maxV = _week.reduce((a, b) => a > b ? a : b);
    final total = _week.fold<int>(0, (a, b) => a + b);

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          _title('Gains'),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(24),
              gradient: AppColors.goldGradient,
              boxShadow: [
                BoxShadow(
                  color: AppColors.gold.withOpacity(0.3),
                  blurRadius: 28,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Aujourd\'hui',
                  style: TextStyle(
                    color: kInk,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                ValueListenableBuilder<int>(
                  valueListenable: todayEarnings,
                  builder: (context, v, _) => Text(
                    '$v $kCurrency',
                    style: const TextStyle(
                      color: kInk,
                      fontSize: 38,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 4),
                ValueListenableBuilder<int>(
                  valueListenable: todayRides,
                  builder: (context, v, _) => Text(
                    '$v courses terminées',
                    style: const TextStyle(
                      color: kInk,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: _card(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Cette semaine',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '$total $kCurrency',
                      style: const TextStyle(
                        color: AppColors.goldLight,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 150,
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      for (int i = 0; i < _week.length; i++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                Container(
                                  height: 110 * _week[i] / maxV,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(8),
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: i == 4
                                          ? const [
                                              AppColors.goldLight,
                                              AppColors.goldDark,
                                            ]
                                          : [
                                              AppColors.gold.withOpacity(0.55),
                                              AppColors.gold.withOpacity(0.18),
                                            ],
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _days[i],
                                  style: TextStyle(
                                    color: i == 4
                                        ? AppColors.goldLight
                                        : AppColors.muted,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'Dernières courses',
            style: TextStyle(
              color: AppColors.text,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          for (final (dest, date, price) in _recent)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.surface2,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white.withOpacity(0.07)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: AppColors.gold.withOpacity(0.12),
                    ),
                    child: const Icon(Icons.local_taxi_rounded,
                        color: AppColors.gold, size: 22),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          dest,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: AppColors.text,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          date,
                          style: const TextStyle(
                              color: AppColors.muted, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  Text(
                    '+$price',
                    style: const TextStyle(
                      color: AppColors.goldLight,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────
//  PROFIL (données de démonstration)
// ─────────────────────────────────────────────────────────────

class ProfileTab extends StatelessWidget {
  const ProfileTab({super.key});

  @override
  Widget build(BuildContext context) {
    Widget docTile(String label) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const Icon(Icons.verified_rounded, color: AppColors.green, size: 20),
              const SizedBox(width: 6),
              const Text('Validé',
                  style: TextStyle(color: AppColors.green, fontSize: 12.5)),
            ],
          ),
        );

    Widget settingTile(IconData icon, String label) => GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            showDemoSnack(context, label);
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surface2,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.07)),
            ),
            child: Row(
              children: [
                Icon(icon, color: AppColors.gold, size: 22),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.text,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.muted, size: 22),
              ],
            ),
          ),
        );

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        children: [
          _title('Profil'),
          const SizedBox(height: 18),
          Center(
            child: Column(
              children: [
                GoldAvatar(initials: initialsOf(kDriverName), size: 92),
                const SizedBox(height: 12),
                const Text(
                  kDriverName,
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.star_rounded, color: AppColors.gold, size: 18),
                    SizedBox(width: 4),
                    Text(
                      '4.9 · 1 284 courses',
                      style: TextStyle(color: AppColors.muted, fontSize: 13.5),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: _card(),
            child: Row(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    gradient: AppColors.goldGradient,
                  ),
                  child: const Icon(Icons.directions_car_filled_rounded,
                      color: kInk, size: 28),
                ),
                const SizedBox(width: 14),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Toyota Camry · Noir',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        'Confort · 4 places',
                        style: TextStyle(color: AppColors.muted, fontSize: 13),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                  decoration: BoxDecoration(
                    color: AppColors.bg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: AppColors.gold.withOpacity(0.6)),
                  ),
                  child: const Text(
                    '1234 AB 00',
                    style: TextStyle(
                      color: AppColors.goldLight,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            decoration: _card(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Documents',
                  style: TextStyle(
                    color: AppColors.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                docTile('Permis de conduire'),
                docTile('Carte grise'),
                docTile('Assurance'),
              ],
            ),
          ),
          const SizedBox(height: 18),
          settingTile(Icons.notifications_rounded, 'Notifications'),
          settingTile(Icons.language_rounded, 'Langue'),
          settingTile(Icons.help_outline_rounded, 'Aide et assistance'),
          settingTile(Icons.logout_rounded, 'Se déconnecter'),
        ],
      ),
    );
  }
}
