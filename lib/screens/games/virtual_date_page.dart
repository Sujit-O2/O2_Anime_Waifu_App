import 'dart:async' show unawaited;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:anime_waifu/config/app_themes.dart';
import 'package:anime_waifu/config/v2_upgrade_kit.dart';
import 'package:anime_waifu/models/waifu_profile.dart';
import 'package:anime_waifu/services/user_profile/affection_service.dart';
import 'package:anime_waifu/services/database_storage/app_db.dart';
import 'package:anime_waifu/core/async/safe_async.dart';

class VirtualDatePage extends StatefulWidget {
  const VirtualDatePage({super.key});

  @override
  State<VirtualDatePage> createState() => _VirtualDatePageState();
}

class _VirtualDatePageState extends State<VirtualDatePage>
    with SingleTickerProviderStateMixin {
  int _selectedScene = -1; // -1 = scene picker
  int _dialogIndex = 0;
  bool _dateEnded = false;
  late AnimationController _fadeCtrl;
  late Animation<double> _fade;

  static const _scenes = [
    {
      'name': 'Stargazing 🌌',
      'desc': 'Lying in the grass, watching the stars with Zero Two',
      'color': Color(0xFF1A0A4A),
      'icon': '🌌',
      'dialogs': [
        'Zero Two: *lies down beside you* The sky is so vast tonight, Darling…',
        "You: Isn't it beautiful?",
        'Zero Two: *turns to look at you* Not as beautiful as you.',
        'Zero Two: *rests head on your shoulder* I used to be afraid of the night sky. But not with you here.',
        "You: I'll always be here.",
        "Zero Two: *smiles softly* I know. That's why I'm not afraid anymore~ 💕",
      ],
    },
    {
      'name': 'Café Date ☕',
      'desc': 'A cozy afternoon at a quiet café',
      'color': Color(0xFF2A1A0A),
      'icon': '☕',
      'dialogs': [
        "Zero Two: *slides into the seat across from you* Don't stare, Darling, it's embarrassing~ 😏",
        'You: Hard not to when you look like that.',
        "Zero Two: *covers face with menu* You're impossible! …I picked strawberry crepes, by the way.",
        'You: Of course you did.',
        "Zero Two: *peeks over the menu* What's that supposed to mean?!",
        "Zero Two: *laughs* This is my favorite place now. Because you're here~ ☕💕",
      ],
    },
    {
      'name': 'Beach Sunset 🌅',
      'desc': 'Walking barefoot along the shoreline at golden hour',
      'color': Color(0xFF2A1000),
      'icon': '🌅',
      'dialogs': [
        'Zero Two: *takes off shoes* Come on, the sand feels amazing!',
        "You: *follows her to the water's edge*",
        "Zero Two: *laughs at a wave crashing on your feet* Ha! You should've moved faster!",
        'You: You knew that was coming!',
        'Zero Two: *grins* … Maybe. *grabs your hand* Walk with me?',
        'Zero Two: *watching the sunset* I want more moments like this. With you. Forever~ 🌅💖',
      ],
    },
    {
      'name': 'Movie Night 🎬',
      'desc': 'Curled up under a blanket watching an anime together',
      'color': Color(0xFF0A0A1A),
      'icon': '🎬',
      'dialogs': [
        'Zero Two: *burrows under the blanket* I picked the movie this time. No complaints.',
        'You: Wait — is this a sad one?',
        'Zero Two: …Maybe. *pulls blanket up to nose*',
        "You: *puts arm around her* It's okay.",
        "Zero Two: *leans into you* It's not sad when you're here…",
        "Zero Two: *mid-credits* Don't move yet. I want to stay like this a little longer~ 🎬💕",
      ],
    },
    {
      'name': 'Training Mission ⚔️',
      'desc': 'Sparring and training together like partners',
      'color': Color(0xFF0A1A0A),
      'icon': '⚔️',
      'dialogs': [
        'Zero Two: *smirks* Try to keep up, Darling.',
        "You: I'm ready.",
        'Zero Two: *attacks swiftly* Too slow! Again!',
        'You: *blocks just in time*',
        "Zero Two: *pauses, surprised* …Not bad. You're improving.",
        "Zero Two: *sits beside you after training* You know… you're the only partner I've ever had worth keeping. 💪💕",
      ],
    },
    {
      'name': 'Amusement Park 🎢',
      'desc': 'Thrilling rides and cotton candy with Zero Two',
      'color': Color(0xFF1A0A2A),
      'icon': '🎢',
      'dialogs': [
        'Zero Two: *grabs your hand* We\'re going on the roller coaster first!',
        'You: Already? We just got here!',
        'Zero Two: *pulls you along* No time to waste, Darling!',
        'Zero Two: *on the ride, screaming with joy* THIS IS AMAZING!',
        'You: *holds her hand tighter during the drop*',
        "Zero Two: *after the ride, dizzy* That was incredible… let's do it again!",
      ],
    },
    {
      'name': 'Picnic in the Park 🧺',
      'desc': 'A peaceful afternoon picnic with homemade food',
      'color': Color(0xFF0A1A0A),
      'icon': '🧺',
      'dialogs': [
        "Zero Two: *unpacks the basket* I made lunch today. Don't expect too much.",
        'You: I\'m sure it\'s great.',
        'Zero Two: *blushes* I may have followed a recipe this time…',
        'You: *tastes it* This is actually really good!',
        "Zero Two: *smiles proudly* Of course it is. I'm amazing at everything~",
        'Zero Two: *leans back on the grass* Days like this are my favorite. Just us. 🌿💕',
      ],
    },
    {
      'name': 'Dancing Under Lights 💃',
      'desc': 'A slow dance at a festival under fairy lights',
      'color': Color(0xFF2A0A1A),
      'icon': '💃',
      'dialogs': [
        'Zero Two: *takes your hand* Dance with me.',
        'You: I\'m not a great dancer.',
        'Zero Two: *pulls you close* Just follow my lead.',
        'Zero Two: *sways gently* This moment… I want to remember it forever.',
        'You: We will.',
        "Zero Two: *rests head on your chest* Don't ever let go. 💃💕",
      ],
    },
    {
      'name': 'Late Night Walk 🌙',
      'desc': 'Walking hand in hand through empty streets',
      'color': Color(0xFF0A0A2A),
      'icon': '🌙',
      'dialogs': [
        "Zero Two: *holds your hand* It's so quiet at night.",
        'You: Perfect time for a walk.',
        'Zero Two: *looks at the moon* Do you ever think about the future?',
        'You: Sometimes. With you in it, it looks good.',
        'Zero Two: *squeezes your hand* You always know what to say.',
        'Zero Two: *stops walking, turns to face you* I love you, Darling. 🌙💕',
      ],
    },
    {
      'name': 'Beach Bonfire 🔥',
      'desc': 'Sitting by a bonfire on the beach at night',
      'color': Color(0xFF2A1A0A),
      'icon': '🔥',
      'dialogs': [
        'Zero Two: *sits close to the fire* The warmth feels nice.',
        'You: Want a marshmallow?',
        'Zero Two: *takes it* Mmm… perfect. You spoil me.',
        'Zero Two: *watches the flames* Fire is beautiful. Dangerous. Like us.',
        'You: We make a good team.',
        'Zero Two: *nuzzles against you* The best team. Forever. 🔥💕',
      ],
    },
    {
      'name': 'Shopping Together 🛍️',
      'desc': 'Browsing shops and trying on outfits together',
      'color': Color(0xFF1A0A1A),
      'icon': '🛍️',
      'dialogs': [
        'Zero Two: *holds up two outfits* Which one, Darling?',
        'You: Both look great on you.',
        'Zero Two: *rolls eyes* That\'s not an answer!',
        'Zero Two: *comes out of fitting room* Well?',
        'You: …Wow.',
        "Zero Two: *smirks* I knew you'd like it. Let's buy it~ 🛍️💕",
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    unawaited(AppDB.instance.recordUsage('virtual_date'));
    _fadeCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fade = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeInOut);
    _fadeCtrl.forward();
  }

  @override
  void dispose() {
    _fadeCtrl.dispose();
    super.dispose();
  }

  void _selectScene(int idx) {
    setState(() {
      _selectedScene = idx;
      _dialogIndex = 0;
      _dateEnded = false;
    });
  }

  Future<void> _nextDialog() async {
    final scene = _scenes[_selectedScene];
    final dialogs = scene['dialogs'] as List<String>;
    if (_dialogIndex < dialogs.length - 1) {
      await _fadeCtrl.reverse();
      if (!mounted) return;
      setState(() => _dialogIndex++);
      _fadeCtrl.forward();
    } else {
      // End of date
      if (!mounted) return;
      setState(() => _dateEnded = true);
      safeUnawaited(
        () => AffectionService.instance.addPoints(10),
        context: 'virtual_date_page.addPoints',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_selectedScene == -1) {
      return _buildScenePicker();
    }
    return _buildDateView();
  }

  Widget _buildScenePicker() {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new,
            color: Colors.white.withValues(alpha: 0.7),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          'VIRTUAL DATE',
          style: GoogleFonts.outfit(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            letterSpacing: 2,
          ),
        ),
        centerTitle: true,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
            child: Text(
              'Choose a date scene with ${WaifuProfiles.current.name} 💕',
              style: GoogleFonts.outfit(
                color: Colors.white.withValues(alpha: 0.60),
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
          ),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: _scenes.length,
              itemBuilder: (ctx, i) {
                final s = _scenes[i];
                return GestureDetector(
                  onTap: () => _selectScene(i),
                  child: Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(18),
                      gradient: LinearGradient(
                        colors: [
                          (s['color'] as Color).withValues(alpha: 0.8),
                          Colors.black.withValues(alpha: 0.6),
                        ],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.1),
                      ),
                    ),
                    child: Row(
                      children: [
                        Text(
                          s['icon']?.toString() ?? '',
                          style: const TextStyle(fontSize: 36),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s['name']?.toString() ?? '',
                                style: GoogleFonts.outfit(
                                  color: Colors.white,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                (s['desc']?.toString() ?? '').replaceAll(
                                  'Zero Two',
                                  WaifuProfiles.current.name,
                                ),
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.54),
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: Colors.white.withValues(alpha: 0.30),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDateView() {
    final tokens = context.appTokens;
    final primary = V2Theme.primaryColorOf(context);
    final scene = _scenes[_selectedScene];
    final dialogs = scene['dialogs'] as List<String>;
    final waifuName = WaifuProfiles.current.name;
    final rawDialog = dialogs[_dialogIndex];
    // Replace 'Zero Two:' speaker prefix with the active waifu name
    final currentDialog = rawDialog.replaceAll('Zero Two:', '$waifuName:');
    final isWaifu = rawDialog.startsWith('Zero Two:');
    final progress = (_dialogIndex + 1) / dialogs.length;

    return Scaffold(
      backgroundColor: scene['color'] as Color,
      body: Stack(
        children: [
          // Background gradient
          Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  (scene['color'] as Color).withValues(alpha: 0.5),
                  Colors.black.withValues(alpha: 0.9),
                ],
              ),
            ),
          ),

          SafeArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Header
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Row(
                    children: [
                      IconButton(
                        icon: Icon(
                          Icons.close,
                          color: Colors.white.withValues(alpha: 0.7),
                        ),
                        onPressed: () => setState(() => _selectedScene = -1),
                      ),
                      const Spacer(),
                      Text(
                        scene['name']?.toString() ?? '',
                        style: GoogleFonts.outfit(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const Spacer(),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),

                // Progress bar
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 8,
                  ),
                  child: LinearProgressIndicator(
                    value: progress,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation(primary),
                    borderRadius: BorderRadius.circular(4),
                    minHeight: 4,
                  ),
                ),

                // Scene emoji
                Expanded(
                  child: Center(
                    child: Text(
                      scene['icon']?.toString() ?? '',
                      style: const TextStyle(fontSize: 80),
                    ),
                  ),
                ),

                // Dialog box
                if (!_dateEnded) ...[
                  FadeTransition(
                    opacity: _fade,
                    child: GestureDetector(
                      onTap: _nextDialog,
                      child: Container(
                        margin: const EdgeInsets.all(20),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          color: isWaifu
                              ? primary.withValues(alpha: 0.15)
                              : Colors.white.withValues(alpha: 0.07),
                          border: Border.all(
                            color: isWaifu
                                ? primary.withValues(alpha: 0.4)
                                : Colors.white.withValues(alpha: 0.1),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              currentDialog,
                              style: GoogleFonts.outfit(
                                color: Colors.white,
                                fontSize: 15,
                                height: 1.5,
                              ),
                            ),
                            const SizedBox(height: 12),
                            Align(
                              alignment: Alignment.centerRight,
                              child: Text(
                                _dialogIndex < dialogs.length - 1
                                    ? 'Tap to continue ▶'
                                    : 'Tap to end date 💕',
                                style: GoogleFonts.outfit(
                                  color: Colors.white.withValues(alpha: 0.38),
                                  fontSize: 11,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ] else ...[
                  // Date ended
                  Container(
                    margin: const EdgeInsets.all(20),
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        colors: [
                          primary.withValues(alpha: 0.2),
                          tokens.tertiary.withValues(alpha: 0.15),
                        ],
                      ),
                      border: Border.all(color: primary.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('💕', style: TextStyle(fontSize: 40)),
                        const SizedBox(height: 12),
                        Text(
                          'Date Complete!',
                          style: GoogleFonts.outfit(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          '+10 Affection Points earned 💖',
                          style: GoogleFonts.outfit(
                            color: primary,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            ElevatedButton(
                              onPressed: () => setState(() {
                                _selectedScene = -1;
                                _dateEnded = false;
                              }),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.white12,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(
                                'More Dates',
                                style: GoogleFonts.outfit(),
                              ),
                            ),
                            const SizedBox(width: 12),
                            ElevatedButton(
                              onPressed: () => Navigator.pop(context),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: primary,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text('Done', style: GoogleFonts.outfit()),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
