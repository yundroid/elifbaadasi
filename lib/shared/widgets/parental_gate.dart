import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';

/// Ebeveyn kilidi: çocuğun çözemeyeceği bir çarpma işlemi sorar.
/// Doğru cevapta `true` döner.
Future<bool> showParentalGate(BuildContext context) async {
  final ok = await showDialog<bool>(
    context: context,
    barrierDismissible: true,
    builder: (_) => const ParentalGateDialog(),
  );
  return ok ?? false;
}

class ParentalGateDialog extends StatefulWidget {
  const ParentalGateDialog({super.key, this.random});

  final math.Random? random;

  @override
  State<ParentalGateDialog> createState() => _ParentalGateDialogState();
}

class _ParentalGateDialogState extends State<ParentalGateDialog> {
  late math.Random _rnd;
  late int _a;
  late int _b;
  String _input = '';
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _rnd = widget.random ?? math.Random();
    _newQuestion();
  }

  void _newQuestion() {
    _a = 6 + _rnd.nextInt(4); // 6..9
    _b = 6 + _rnd.nextInt(4);
    _input = '';
  }

  void _press(String key) {
    setState(() {
      _error = false;
      if (key == '⌫') {
        if (_input.isNotEmpty) _input = _input.substring(0, _input.length - 1);
      } else if (_input.length < 3) {
        _input += key;
      }
    });
  }

  void _submit() {
    if (int.tryParse(_input) == _a * _b) {
      Navigator.of(context).pop(true);
    } else {
      setState(() {
        _error = true;
        _newQuestion();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    const keys = ['1', '2', '3', '4', '5', '6', '7', '8', '9', '⌫', '0', '✓'];
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_rounded, color: AppColors.wood, size: 40),
            const SizedBox(height: 6),
            const Text(
              'Ebeveyn Kontrolü',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 4),
            const Text(
              'Devam etmek için işlemi çözün.',
              style: TextStyle(fontSize: 15),
            ),
            const SizedBox(height: 14),
            Text(
              '$_a × $_b = ${_input.isEmpty ? '?' : _input}',
              key: const Key('parental_question'),
              style: TextStyle(
                fontSize: 34,
                fontWeight: FontWeight.w900,
                color: _error ? AppColors.error : AppColors.oceanDeep,
              ),
            ),
            if (_error)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Yanlış cevap, yeni soru geldi.',
                  style: TextStyle(color: AppColors.error),
                ),
              ),
            const SizedBox(height: 12),
            SizedBox(
              width: 260,
              child: GridView.count(
                crossAxisCount: 3,
                shrinkWrap: true,
                mainAxisSpacing: 8,
                crossAxisSpacing: 8,
                childAspectRatio: 1.6,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  for (final k in keys)
                    _Key(
                      label: k,
                      highlight: k == '✓',
                      onTap: k == '✓' ? _submit : () => _press(k),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Vazgeç'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Key extends StatelessWidget {
  const _Key({
    required this.label,
    required this.onTap,
    this.highlight = false,
  });
  final String label;
  final VoidCallback onTap;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: highlight ? AppColors.success : Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: highlight ? Colors.white : AppColors.ink,
            ),
          ),
        ),
      ),
    );
  }
}
