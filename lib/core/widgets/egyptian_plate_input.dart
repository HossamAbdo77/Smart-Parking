import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class EgyptianPlateInput extends StatefulWidget {
  final Function(String) onChanged;
  final String? initialValue;

  const EgyptianPlateInput({
    super.key,
    required this.onChanged,
    this.initialValue,
  });

  @override
  State<EgyptianPlateInput> createState() => _EgyptianPlateInputState();
}

class _EgyptianPlateInputState extends State<EgyptianPlateInput> {
  final List<TextEditingController> _letterControllers = List.generate(3, (_) => TextEditingController());
  final TextEditingController _numberController = TextEditingController();
  final List<FocusNode> _focusNodes = List.generate(4, (_) => FocusNode());

  @override
  void initState() {
    super.initState();
    if (widget.initialValue != null && widget.initialValue!.isNotEmpty) {
      _parseInitialValue(widget.initialValue!);
    }
  }

  void _parseInitialValue(String value) {
    // Example: "A B C 1234" or "ABC 1234"
    final parts = value.split(' ');
    if (parts.length >= 2) {
      final letters = parts[0];
      final numbers = parts.last;
      
      for (int i = 0; i < letters.length && i < 3; i++) {
        _letterControllers[i].text = letters[i];
      }
      _numberController.text = numbers;
    }
  }

  @override
  void dispose() {
    for (var c in _letterControllers) {
      c.dispose();
    }
    _numberController.dispose();
    for (var f in _focusNodes) {
      f.dispose();
    }
    super.dispose();
  }

  void _onChanged() {
    final letters = _letterControllers.map((c) => c.text.trim()).where((s) => s.isNotEmpty).join(' ');
    final numbers = _numberController.text.trim();
    if (letters.isEmpty && numbers.isEmpty) {
      widget.onChanged('');
    } else {
      widget.onChanged('$letters $numbers'.trim());
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    
    return Row(
      children: [
        // 3 Circles for letters
        ...List.generate(3, (index) {
          return Container(
            width: 48,
            height: 48,
            margin: const EdgeInsets.only(right: 8),
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              shape: BoxShape.circle,
              border: Border.all(
                color: _focusNodes[index].hasFocus 
                    ? theme.primaryColor 
                    : theme.colorScheme.onSurface.withValues(alpha: 0.15),
                width: 2,
              ),
            ),
            child: Center(
              child: TextField(
                controller: _letterControllers[index],
                focusNode: _focusNodes[index],
                textAlign: TextAlign.center,
                maxLength: 1,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                decoration: const InputDecoration(
                  counterText: '',
                  border: InputBorder.none,
                  hintText: 'أ',
                  hintStyle: TextStyle(color: Colors.grey, fontWeight: FontWeight.normal),
                ),
                onChanged: (value) {
                  if (value.isNotEmpty && index < 2) {
                    _focusNodes[index + 1].requestFocus();
                  } else if (value.isNotEmpty && index == 2) {
                    _focusNodes[3].requestFocus();
                  }
                  _onChanged();
                },
              ),
            ),
          );
        }),
        
        const SizedBox(width: 4),
        
        // Numbers field
        Expanded(
          child: Container(
            height: 48,
            decoration: BoxDecoration(
              color: theme.colorScheme.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _focusNodes[3].hasFocus 
                    ? theme.primaryColor 
                    : theme.colorScheme.onSurface.withValues(alpha: 0.15),
                width: 2,
              ),
            ),
            child: TextField(
              controller: _numberController,
              focusNode: _focusNodes[3],
              textAlign: TextAlign.center,
              keyboardType: TextInputType.number,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              maxLength: 4,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, letterSpacing: 4),
              decoration: const InputDecoration(
                counterText: '',
                border: InputBorder.none,
                hintText: '1234',
                hintStyle: TextStyle(color: Colors.grey, fontWeight: FontWeight.normal, letterSpacing: 1),
              ),
              onChanged: (_) => _onChanged(),
            ),
          ),
        ),
      ],
    );
  }
}
