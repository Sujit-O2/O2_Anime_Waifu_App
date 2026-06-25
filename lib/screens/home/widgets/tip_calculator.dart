import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

class TipCalculator extends StatefulWidget {
  const TipCalculator({super.key});

  @override
  State<TipCalculator> createState() => _TipCalculatorState();
}

class _TipCalculatorState extends State<TipCalculator> {
  final _amountController = TextEditingController();
  double _tipPercent = 15;
  int _splitBy = 1;

  double get _amount => double.tryParse(_amountController.text) ?? 0;
  double get _tip => _amount * _tipPercent / 100;
  double get _total => _amount + _tip;
  double get _perPerson => _splitBy > 0 ? _total / _splitBy : _total;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          color: const Color(0xFF4CAF50).withValues(alpha: 0.06),
          border: Border.all(
            color: const Color(0xFF4CAF50).withValues(alpha: 0.15),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.receipt_rounded,
                  color: const Color(0xFF4CAF50).withValues(alpha: 0.6),
                  size: 16,
                ),
                const SizedBox(width: 8),
                Text(
                  'TIP CALCULATOR',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF4CAF50).withValues(alpha: 0.7),
                    letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            // Amount input
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              style: GoogleFonts.orbitron(
                fontSize: 28,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
              decoration: InputDecoration(
                prefixText: '\$ ',
                prefixStyle: GoogleFonts.orbitron(
                  fontSize: 28,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF4CAF50),
                ),
                hintText: '0.00',
                hintStyle: GoogleFonts.orbitron(
                  fontSize: 28,
                  color: Colors.white.withValues(alpha: 0.15),
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
            const SizedBox(height: 14),
            // Tip percentage
            Text(
              'TIP: ${_tipPercent.toInt()}%',
              style: GoogleFonts.outfit(
                fontSize: 11,
                color: Colors.white.withValues(alpha: 0.5),
              ),
            ),
            Slider(
              value: _tipPercent,
              min: 0,
              max: 30,
              divisions: 30,
              activeColor: const Color(0xFF4CAF50),
              inactiveColor: Colors.white.withValues(alpha: 0.08),
              onChanged: (v) => setState(() => _tipPercent = v),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [0, 10, 15, 20, 25].map((p) {
                final isSelected = _tipPercent.toInt() == p;
                return GestureDetector(
                  onTap: () => setState(() => _tipPercent = p),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      color: isSelected
                          ? const Color(0xFF4CAF50).withValues(alpha: 0.2)
                          : Colors.transparent,
                    ),
                    child: Text(
                      '$p%',
                      style: GoogleFonts.outfit(
                        fontSize: 11,
                        color: isSelected
                            ? const Color(0xFF4CAF50)
                            : Colors.white.withValues(alpha: 0.4),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            // Split
            Row(
              children: [
                Text(
                  'SPLIT',
                  style: GoogleFonts.outfit(
                    fontSize: 11,
                    color: Colors.white.withValues(alpha: 0.5),
                  ),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    if (_splitBy > 1) setState(() => _splitBy--);
                  },
                  child: _SplitButton(icon: Icons.remove_rounded),
                ),
                const SizedBox(width: 12),
                Text(
                  '$_splitBy',
                  style: GoogleFonts.orbitron(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => setState(() => _splitBy++),
                  child: _SplitButton(icon: Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 14),
            const Divider(color: Colors.white10, height: 1),
            const SizedBox(height: 14),
            // Results
            _ResultRow(
              label: 'Tip',
              value: '\$${_tip.toStringAsFixed(2)}',
              color: const Color(0xFFFF9800),
            ),
            const SizedBox(height: 8),
            _ResultRow(
              label: 'Total',
              value: '\$${_total.toStringAsFixed(2)}',
              color: Colors.white,
            ),
            if (_splitBy > 1) ...[
              const SizedBox(height: 8),
              _ResultRow(
                label: 'Per person',
                value: '\$${_perPerson.toStringAsFixed(2)}',
                color: const Color(0xFF4CAF50),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SplitButton extends StatelessWidget {
  final IconData icon;
  const _SplitButton({required this.icon});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.06),
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.1),
        ),
      ),
      child: Icon(icon, color: Colors.white54, size: 18),
    );
  }
}

class _ResultRow extends StatelessWidget {
  final String label;
  final String value;
  final Color color;

  const _ResultRow({
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.outfit(
            fontSize: 13,
            color: Colors.white.withValues(alpha: 0.5),
          ),
        ),
        Text(
          value,
          style: GoogleFonts.orbitron(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: color,
          ),
        ),
      ],
    );
  }
}
