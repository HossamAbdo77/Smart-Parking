import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

class CarAutocomplete extends StatelessWidget {
  const CarAutocomplete({
    super.key,
    required this.controller,
    required this.label,
    this.hint,
    this.onSelected,
  });

  final TextEditingController controller;
  final String label;
  final String? hint;
  final void Function(String)? onSelected;

  static const List<String> _carMakes = [
    'BMW', 'Mercedes', 'Audi', 'Volkswagen', 'Porsche',
    'Toyota', 'Honda', 'Nissan', 'Mitsubishi', 'Mazda',
    'Hyundai', 'Kia', 'SsangYong', 'Chevrolet', 'Ford',
    'Fiat', 'Renault', 'Peugeot', 'Citroen', 'Opel',
    'BYD', 'MG', 'Geely', 'Chery', 'Changan',
    'Suzuki', 'Daihatsu', 'Subaru', 'Lexus', 'Volvo',
    'Jeep', 'Land Rover', 'Jaguar', 'Mini', 'Smart',
  ];

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accentColor = isDark ? AppColors.darkAccent : AppColors.lightAccent;

    return Autocomplete<String>(
      optionsBuilder: (textEditingValue) {
        if (textEditingValue.text.isEmpty) return _carMakes;
        return _carMakes.where((make) =>
            make.toLowerCase().contains(textEditingValue.text.toLowerCase()));
      },
      initialValue: TextEditingValue(text: controller.text),
      onSelected: (selection) {
        controller.text = selection;
        onSelected?.call(selection);
      },
      fieldViewBuilder: (context, textEditingValue, focusNode, onSubmitted) {
        return TextField(
          controller: textEditingValue,
          focusNode: focusNode,
          onSubmitted: (_) => onSubmitted(),
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            prefixIcon: Icon(Icons.directions_car_outlined, color: accentColor, size: 20),
          ),
        );
      },
      optionsViewBuilder: (context, onSelected, options) {
        return Align(
          alignment: Alignment.topLeft,
          child: Material(
            elevation: 4,
            borderRadius: BorderRadius.circular(12),
            color: isDark ? AppColors.darkBg3 : AppColors.lightBg2,
            child: SizedBox(
              width: 300,
              child: ListView.builder(
                padding: EdgeInsets.zero,
                shrinkWrap: true,
                itemCount: options.length,
                itemBuilder: (context, index) {
                  final option = options.elementAt(index);
                  return InkWell(
                    onTap: () => onSelected(option),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      child: Text(
                        option,
                        style: TextStyle(
                          color: isDark ? AppColors.darkText : AppColors.lightText,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}
