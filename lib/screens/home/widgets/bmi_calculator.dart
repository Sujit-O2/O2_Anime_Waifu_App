import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class BmiCalculator extends StatefulWidget {
  const BmiCalculator({super.key});

  @override
  State<BmiCalculator> createState() => _BmiCalculatorState();
}

class _BmiCalculatorState extends State<BmiCalculator> {
  final _weightController = TextEditingController();
  final _heightController = TextEditingController();
  double? _bmi;
  String _category = '';
  Color _color = Colors.white;

  @override
  void dispose() {
    _weightController.dispose();
    _heightController.dispose();
    super.dispose();
  }

  void _calculate() {
    final weight = double.tryParse(_weightController.text);
    final heightCm = double.tryParse(_heightController.text);
    if (weight == null || heightCm == null || heightCm == 0) return;

    final heightM = heightCm / 100;
    final bmi = weight / (heightM * heightM);

    setState(() {
      _bmi = bmi;
      if (bmi < 18.5) {
        _category = 'Underweight';
        _color = const Color(0xFF00D1FF);
      } else if (bmi < 25) {
        _category = 'Normal';
        _color = const Color(0xFF4CAF50);
      } else if (bmi < 30) {
        _category = 'Overweight';
        _color = const Color(0xFFFF9800);
      } else {
        _category = 'Obese';
        _color = const Color(0xFFFF0057);
      }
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
          color: _color.withValues(alpha: 0.04),
          border: Border.all(color: _color.withValues(alpha: 0.12)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.monitor_weight_rounded,
                  color: _color.withValues(alpha: 0.6), size: 16),
                const SizedBox(width: 8),
                Text(
                  'BMI CALCULATOR',
                  style: GoogleFonts.outfit(
                    fontSize: 11, fontWeight: FontWeight.w600,
                    color: _color.withValues(alpha: 0.7), letterSpacing: 1.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _weightController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _calculate(),
                    style: GoogleFonts.outfit(fontSize: 14, color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Weight (kg)',
                      hintStyle: GoogleFonts.outfit(fontSize: 12, color: Colors.white24),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.04),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _heightController,
                    keyboardType: TextInputType.number,
                    onChanged: (_) => _calculate(),
                    style: GoogleFonts.outfit(fontSize: 14, color: Colors.white),
                    decoration: InputDecoration(
                      hintText: 'Height (cm)',
                      hintStyle: GoogleFonts.outfit(fontSize: 12, color: Colors.white24),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                      filled: true,
                      fillColor: Colors.white.withValues(alpha: 0.04),
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 12),
                    ),
                  ),
                ),
              ],
            ),
            if (_bmi != null) ...[
              const SizedBox(height: 16),
              Center(
                child: Column(
                  children: [
                    Text(
                      _bmi!.toStringAsFixed(1),
                      style: GoogleFonts.orbitron(
                        fontSize: 42, fontWeight: FontWeight.w700, color: _color,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _category,
                      style: GoogleFonts.outfit(
                        fontSize: 16, fontWeight: FontWeight.w600, color: _color,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              // BMI scale
              ClipRRect(
                borderRadius: BorderRadius.circular(4),
                child: LinearProgressIndicator(
                  value: (_bmi! / 40).clamp(0.0, 1.0),
                  minHeight: 8,
                  backgroundColor: Colors.white.withValues(alpha: 0.06),
                  valueColor: AlwaysStoppedAnimation(_color),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _ScaleLabel(label: '15', color: const Color(0xFF00D1FF)),
                  _ScaleLabel(label: '18.5', color: const Color(0xFF4CAF50)),
                  _ScaleLabel(label: '25', color: const Color(0xFFFF9800)),
                  _ScaleLabel(label: '30', color: const Color(0xFFFF0057)),
                  _ScaleLabel(label: '40', color: const Color(0xFF9C27B0)),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ScaleLabel extends StatelessWidget {
  final String label;
  final Color color;
  const _ScaleLabel({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Text(label, style: GoogleFonts.outfit(
      fontSize: 9, color: color.withValues(alpha: 0.6)));
  }
}
