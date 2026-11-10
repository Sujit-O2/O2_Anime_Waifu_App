import 'dart:math' as math;
import 'package:anime_waifu/config/app_palette.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';

class SocialFeaturesPage extends StatefulWidget {
  const SocialFeaturesPage({super.key});

  @override
  State<SocialFeaturesPage> createState() => _SocialFeaturesPageState();
}

class _SocialFeaturesPageState extends State<SocialFeaturesPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _ringCtrl;
  late Animation<double> _ringAnim;

  static const double _socialScore = 742;
  static const double _maxScore = 1000;

  List<_Friend> _friends(AppDesignTokens tokens) => [
    _Friend('Sakura M.', 'Anime & Manga', 94, tokens.glowColor),
    const _Friend('Hiro T.', 'Gaming & Tech', 87, Colors.blue),
    const _Friend('Yuki A.', 'Music & Art', 81, Colors.purple),
    const _Friend('Ren K.', 'Fitness & Health', 76, Colors.green),
    const _Friend('Mia S.', 'Travel & Food', 71, Colors.orange),
  ];

  List<_Activity> _feed(AppDesignTokens tokens) => [
    const _Activity(
      Icons.star,
      'Earned "Social Butterfly" badge',
      '2m ago',
      Colors.amber,
    ),
    const _Activity(
      Icons.people,
      'Connected with 3 new friends',
      '1h ago',
      Colors.blue,
    ),
    const _Activity(
      Icons.emoji_events,
      'Reached Level 8 Social Score',
      '3h ago',
      Colors.purple,
    ),
    const _Activity(
      Icons.chat_bubble,
      'Completed 50 conversations',
      '1d ago',
      Colors.teal,
    ),
    _Activity(
      Icons.favorite,
      'Received 12 reactions today',
      '1d ago',
      tokens.glowColor,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _ringCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    );
    _ringAnim = CurvedAnimation(parent: _ringCtrl, curve: Curves.easeOutCubic);
    _ringCtrl.forward();
  }

  @override
  void dispose() {
    _ringCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tokens = context.appTokens;
    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 120,
            pinned: true,
            flexibleSpace: FlexibleSpaceBar(
              title: Text(
                'Social Features',
                style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
              ),
              background: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppPalette.cFF1565C0, cs.primary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _ScoreCard(
                    score: _socialScore,
                    max: _maxScore,
                    anim: _ringAnim,
                    cs: cs,
                  ),
                  const SizedBox(height: 16),
                  _StatsRow(cs: cs),
                  const SizedBox(height: 20),
                  Text(
                    'Friend Suggestions',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._friends(
                    tokens,
                  ).map((f) => _FriendCard(friend: f, cs: cs)),
                  const SizedBox(height: 20),
                  Text(
                    'Activity Feed',
                    style: GoogleFonts.outfit(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 10),
                  ..._feed(
                    tokens,
                  ).map((a) => _ActivityTile(activity: a, cs: cs)),
                  const SizedBox(height: 80),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Score Card with animated ring ─────────────────────────────────────────
class _ScoreCard extends StatelessWidget {
  const _ScoreCard({
    required this.score,
    required this.max,
    required this.anim,
    required this.cs,
  });
  final double score;
  final double max;
  final Animation<double> anim;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Your social score is ${score.round()} out of ${max.round()}',
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              SizedBox(
                width: 100,
                height: 100,
                // AA2: Static size hoisted outside AnimatedBuilder so only
                // CustomPaint + score Text rebuild at 60fps.
                child: AnimatedBuilder(
                  animation: anim,
                  // AA2: Static 'pts' label passed as child to skip rebuild.
                  child: Text(
                    'pts',
                    style: GoogleFonts.outfit(
                      fontSize: 11,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  builder: (_, child) => CustomPaint(
                    painter: _RingPainter(
                      progress: (score / max) * anim.value,
                      color: cs.primary,
                      bg: cs.surfaceContainerHighest,
                    ),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '${(score * anim.value).round()}',
                            style: GoogleFonts.outfit(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: cs.primary,
                            ),
                          ),
                          ?child,
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Social Score',
                      style: GoogleFonts.outfit(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Level 8 — Social Butterfly',
                      style: GoogleFonts.outfit(
                        fontSize: 13,
                        color: cs.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${(max - score).round()} pts to Level 9',
                      style: GoogleFonts.outfit(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: score / max,
                      backgroundColor: cs.surfaceContainerHighest,
                      color: cs.primary,
                      borderRadius: BorderRadius.circular(4),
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
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.progress, required this.color, required this.bg})
    : _bgPaint = Paint()
        ..strokeWidth = 8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..color = bg,
      _progressPaint = Paint()
        ..strokeWidth = 8
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..color = color;

  final double progress;
  final Color color;
  final Color bg;
  final Paint _bgPaint;
  final Paint _progressPaint;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;

    canvas.drawCircle(center, radius, _bgPaint);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * progress,
      false,
      _progressPaint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.progress != progress || old.color != color || old.bg != bg;
}

// ── Stats Row ──────────────────────────────────────────────────────────────
class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.cs});
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    final stats = [
      ('Friends', '24', Icons.people_outline),
      ('Reactions', '156', Icons.favorite_outline),
      ('Streak', '12d', Icons.local_fire_department_outlined),
      ('Badges', '8', Icons.emoji_events_outlined),
    ];
    return Row(
      children: stats
          .map(
            (s) => Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    vertical: 12,
                    horizontal: 8,
                  ),
                  child: Column(
                    children: [
                      Icon(s.$3, color: cs.primary, size: 22),
                      const SizedBox(height: 4),
                      Text(
                        s.$2,
                        style: GoogleFonts.outfit(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        s.$1,
                        style: GoogleFonts.outfit(
                          fontSize: 11,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

// ── Friend Card ────────────────────────────────────────────────────────────
class _FriendCard extends StatefulWidget {
  const _FriendCard({required this.friend, required this.cs});
  final _Friend friend;
  final ColorScheme cs;

  @override
  State<_FriendCard> createState() => _FriendCardState();
}

class _FriendCardState extends State<_FriendCard> {
  // AA3: Track pressed state so Add disables visually after tap.
  bool _added = false;

  @override
  Widget build(BuildContext context) {
    final friend = widget.friend;
    final cs = widget.cs;
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          // AA4: Theme-aware background (was friend.color.withAlpha(40)).
          backgroundColor: cs.primaryContainer,
          child: Text(
            friend.name[0],
            style: GoogleFonts.outfit(
              fontWeight: FontWeight.w700,
              color: friend.color,
            ),
          ),
        ),
        title: Text(
          friend.name,
          style: GoogleFonts.outfit(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          friend.interests,
          style: GoogleFonts.outfit(fontSize: 12, color: cs.onSurfaceVariant),
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${friend.compatibility}%',
              style: GoogleFonts.outfit(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: Colors.green,
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonal(
              // AA3: null disables button with disabled styling once added.
              onPressed: _added
                  ? null
                  : () {
                      setState(() => _added = true);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Added ${friend.name} as friend'),
                        ),
                      );
                    },
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 4,
                ),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: Text(
                _added ? 'Added ✓' : 'Add',
                style: GoogleFonts.outfit(fontSize: 12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Activity Tile ──────────────────────────────────────────────────────────
class _ActivityTile extends StatelessWidget {
  const _ActivityTile({required this.activity, required this.cs});
  final _Activity activity;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          // AA4: Theme-aware background (was activity.color.withAlpha(30)).
          backgroundColor: cs.secondaryContainer,
          child: Icon(activity.icon, color: activity.color, size: 20),
        ),
        title: Text(activity.text, style: GoogleFonts.outfit(fontSize: 13)),
        trailing: Text(
          activity.time,
          style: GoogleFonts.outfit(fontSize: 11, color: cs.onSurfaceVariant),
        ),
      ),
    );
  }
}

// ── Data classes ───────────────────────────────────────────────────────────
class _Friend {
  const _Friend(this.name, this.interests, this.compatibility, this.color);
  final String name;
  final String interests;
  final int compatibility;
  final Color color;
}

class _Activity {
  const _Activity(this.icon, this.text, this.time, this.color);
  final IconData icon;
  final String text;
  final String time;
  final Color color;
}
