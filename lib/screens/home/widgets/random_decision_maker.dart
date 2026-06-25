import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class RandomDecisionMaker extends StatefulWidget {
  const RandomDecisionMaker({super.key});

  @override
  State<RandomDecisionMaker> createState() => _RandomDecisionMakerState();
}

class _RandomDecisionMakerState extends State<RandomDecisionMaker>
    with SingleTickerProviderStateMixin {
  String _result = '';
  String _resultLabel = '';
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  int _selectedTab = 0; // 0=dice, 1=coin, 2=picker

  final _pickerItems = ['Yes', 'No', 'Maybe', 'Ask again', 'Definitely', 'No way'];
  final _controller2 = TextEditingController();
  List<String> _customItems = [];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _scaleAnimation = Tween<double>(begin: 1, end: 1.2).animate(
      CurvedAnimation(parent: _controller, curve: Curves.elasticOut),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    _controller2.dispose();
    super.dispose();
  }

  void _roll() {
    HapticFeedback.mediumImpact();
    _controller.forward(from: 0);
    final r = Random();

    setState(() {
      if (_selectedTab == 0) {
        _result = '${r.nextInt(6) + 1}';
        _resultLabel = 'dice';
      } else if (_selectedTab == 1) {
        _result = r.nextBool() ? 'HEADS' : 'TAILS';
        _resultLabel = 'coin';
      } else {
        final items = _customItems.isNotEmpty ? _customItems : _pickerItems;
        _result = items[r.nextInt(items.length)];
        _resultLabel = 'picker';
      }
    });
  }

  void _addCustomItem() {
    if (_controller2.text.trim().isEmpty) return;
    setState(() {
      _customItems.add(_controller2.text.trim());
      _controller2.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              const Color(0xFFFF0057).withValues(alpha: 0.06),
              const Color(0xFFAA00FF).withValues(alpha: 0.03),
            ],
          ),
          border: Border.all(
            color: const Color(0xFFFF0057).withValues(alpha: 0.12),
          ),
        ),
        child: Column(
          children: [
            Row(
              children: [
                Icon(
                  Icons.casino_rounded,
                  color: const Color(0xFFFF0057).withValues(alpha: 0.5),
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  'DECISION MAKER',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFFFF0057).withValues(alpha: 0.6),
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Tab selector
            Row(
              children: [
                _TabButton(
                  label: 'Dice',
                  isSelected: _selectedTab == 0,
                  onTap: () => setState(() => _selectedTab = 0),
                ),
                const SizedBox(width: 8),
                _TabButton(
                  label: 'Coin',
                  isSelected: _selectedTab == 1,
                  onTap: () => setState(() => _selectedTab = 1),
                ),
                const SizedBox(width: 8),
                _TabButton(
                  label: 'Picker',
                  isSelected: _selectedTab == 2,
                  onTap: () => setState(() => _selectedTab = 2),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Result display
            ScaleTransition(
              scale: _scaleAnimation,
              child: GestureDetector(
                onTap: _roll,
                child: Container(
                  width: 100,
                  height: 100,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFFFF0057).withValues(alpha: 0.1),
                    border: Border.all(
                      color: const Color(0xFFFF0057).withValues(alpha: 0.25),
                      width: 2,
                    ),
                  ),
                  child: Center(
                    child: _result.isEmpty
                        ? Icon(
                            _selectedTab == 0
                                ? Icons.casino_rounded
                                : _selectedTab == 1
                                    ? Icons.monetization_on_rounded
                                    : Icons.quiz_rounded,
                            color: const Color(0xFFFF0057).withValues(alpha: 0.5),
                            size: 36,
                          )
                        : Text(
                            _result,
                            style: GoogleFonts.orbitron(
                              fontSize: _result.length > 2 ? 24 : 36,
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFFFF0057),
                            ),
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            GestureDetector(
              onTap: _roll,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 24, vertical: 10),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: const Color(0xFFFF0057).withValues(alpha: 0.15),
                ),
                child: Text(
                  _result.isEmpty ? 'Tap to roll' : 'Roll again',
                  style: GoogleFonts.outfit(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFFFF0057),
                  ),
                ),
              ),
            ),
            // Custom picker input
            if (_selectedTab == 2) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _controller2,
                      style: GoogleFonts.outfit(
                        fontSize: 12, color: Colors.white70),
                      decoration: InputDecoration(
                        hintText: 'Add custom option...',
                        hintStyle: GoogleFonts.outfit(
                          fontSize: 12, color: Colors.white24),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.04),
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      ),
                      onSubmitted: (_) => _addCustomItem(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _addCustomItem,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        color: const Color(0xFF00D1FF).withValues(alpha: 0.15),
                      ),
                      child: Icon(Icons.add_rounded,
                        color: const Color(0xFF00D1FF), size: 18),
                    ),
                  ),
                ],
              ),
              if (_customItems.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _customItems.asMap().entries.map((e) {
                    return GestureDetector(
                      onLongPress: () =>
                        setState(() => _customItems.removeAt(e.key)),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          color: Colors.white.withValues(alpha: 0.06),
                        ),
                        child: Text(
                          e.value,
                          style: GoogleFonts.outfit(
                            fontSize: 10,
                            color: Colors.white54,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ],
          ],
        ),
      ),
    );
  }
}

class _TabButton extends StatelessWidget {
  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  const _TabButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          color: isSelected
              ? const Color(0xFFFF0057).withValues(alpha: 0.15)
              : Colors.transparent,
          border: Border.all(
            color: isSelected
                ? const Color(0xFFFF0057).withValues(alpha: 0.3)
                : Colors.white.withValues(alpha: 0.08),
          ),
        ),
        child: Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: isSelected
                ? const Color(0xFFFF0057)
                : Colors.white.withValues(alpha: 0.4),
          ),
        ),
      ),
    );
  }
}
