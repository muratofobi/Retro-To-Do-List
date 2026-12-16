import 'package:flutter/material.dart';

class LanguageOptions extends StatelessWidget {
  const LanguageOptions({super.key, required this.selected, this.onSelected});

  final Locale? selected;
  final ValueChanged<Locale>? onSelected;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 12,
      runSpacing: 8,
      children: [
        for (final (code, flag, name) in [
          ('tr', '🇹🇷', 'Türkçe'),
          ('en', '🇬🇧', 'English'),
        ])
          ChoiceChip(
            avatar: ExcludeSemantics(child: Text(flag)),
            label: Text(name),
            selected: selected?.languageCode == code,
            selectedColor: const Color(0xFFE5A96A),
            backgroundColor: const Color(0xFF141526),
            labelStyle: TextStyle(
              color: selected?.languageCode == code
                  ? const Color(0xFF282A45)
                  : Colors.white,
            ),
            onSelected: onSelected == null
                ? null
                : (_) => onSelected!(Locale(code)),
          ),
      ],
    );
  }
}
