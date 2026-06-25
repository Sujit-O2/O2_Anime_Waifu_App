import 'dart:async';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class AiGreeting extends StatefulWidget {
  final String? userName;

  const AiGreeting({super.key, this.userName});

  @override
  State<AiGreeting> createState() => _AiGreetingState();
}

class _AiGreetingState extends State<AiGreeting> {
  late Timer _timer;
  String _message = '';
  String _subtext = '';
  int _currentIndex = 0;

  static const _greetings = [
    _GreetingPair(
      main: "Hey there, beautiful soul",
      sub: "Ready to conquer today?",
      hour: 7,
    ),
    _GreetingPair(
      main: "Good morning, sunshine",
      sub: "What shall we create today?",
      hour: 12,
    ),
    _GreetingPair(
      main: "Afternoon vibes",
      sub: "Taking a break or pushing through?",
      hour: 17,
    ),
    _GreetingPair(
      main: "Good evening, genius",
      sub: "Time to unwind or keep hustling?",
      hour: 21,
    ),
    _GreetingPair(
      main: "Late night coding?",
      sub: "Don't forget to rest those eyes",
      hour: 24,
    ),
  ];

  static const _funFacts = [
    "Did you know? Octopuses have three hearts.",
    "Fun fact: Honey never spoils.",
    "The sun is 93 million miles away.",
    "Bananas are berries, but strawberries aren't.",
    "A group of flamingos is called a flamboyance.",
    "Octopi have three hearts and blue blood.",
    "The Eiffel Tower can grow 6 inches in summer.",
    "A jiffy is 1/100th of a second.",
  ];

  @override
  void initState() {
    super.initState();
    _updateGreeting();
    _timer = Timer.periodic(const Duration(minutes: 5), (_) => _updateGreeting());
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  void _updateGreeting() {
    final hour = DateTime.now().hour;
    final name = widget.userName ?? '';

    String main;
    String sub;

    if (hour < 12) {
      main = 'Good morning${name.isNotEmpty ? ', $name' : ''}';
      sub = _funFacts[hour % _funFacts.length];
    } else if (hour < 17) {
      main = 'Good afternoon${name.isNotEmpty ? ', $name' : ''}';
      sub = _funFacts[hour % _funFacts.length];
    } else if (hour < 21) {
      main = 'Good evening${name.isNotEmpty ? ', $name' : ''}';
      sub = _funFacts[hour % _funFacts.length];
    } else {
      main = 'Burning the midnight oil?';
      sub = _funFacts[hour % _funFacts.length];
    }

    if (mounted) {
      setState(() {
        _message = main;
        _subtext = sub;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _message,
            style: GoogleFonts.outfit(
              fontSize: 22,
              fontWeight: FontWeight.w300,
              color: Colors.white.withValues(alpha: 0.85),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _subtext,
            style: GoogleFonts.outfit(
              fontSize: 13,
              fontWeight: FontWeight.w400,
              color: Colors.white.withValues(alpha: 0.4),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }
}

class _GreetingPair {
  final String main;
  final String sub;
  final int hour;

  const _GreetingPair({
    required this.main,
    required this.sub,
    required this.hour,
  });
}
