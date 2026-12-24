import 'package:flutter/material.dart';

const ink = Color(0xFF050706),
    card = Color(0xFF101811),
    lime = Color(0xFFB7FF00);
const muted = Color(0xFFA4AEA5), white = Color(0xFFF4F7F2);
const kinds = ['Walk', 'Mobility', 'Strength'];
IconData kindIcon(String kind) => switch (kind) {
  'Walk' => Icons.directions_walk_rounded,
  'Mobility' => Icons.self_improvement_rounded,
  'Strength' => Icons.fitness_center_rounded,
  _ => Icons.sports_rounded,
};

class Panel extends StatelessWidget {
  final Widget child;
  final bool glow;
  const Panel({super.key, required this.child, this.glow = false});
  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: glow
            ? [const Color(0xFF263D18), const Color(0xFF101B10)]
            : [const Color(0xFF151F16), const Color(0xFF0E1410)],
      ),
      border: Border.all(color: Colors.white.withValues(alpha: .09)),
    ),
    child: child,
  );
}

class Primary extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  final IconData icon;
  const Primary(
    this.text, {
    super.key,
    required this.onTap,
    this.icon = Icons.arrow_forward_rounded,
  });
  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: 54,
    child: FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        backgroundColor: lime,
        foregroundColor: const Color(0xFF101800),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              text,
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
          ),
          const SizedBox(width: 12),
          Icon(icon, size: 20),
        ],
      ),
    ),
  );
}

Widget eyebrow(String text) => Text(
  text.toUpperCase(),
  style: const TextStyle(
    color: muted,
    fontSize: 10,
    fontWeight: FontWeight.w800,
    letterSpacing: 2,
  ),
);
Widget title(String text, {double size = 28}) => Text(
  text,
  style: TextStyle(
    fontSize: size,
    height: 1.1,
    fontWeight: FontWeight.w800,
    letterSpacing: -1,
  ),
);
Widget body(String text) =>
    Text(text, style: const TextStyle(color: muted, height: 1.6, fontSize: 13));
Widget section(String name, String detail) => Padding(
  padding: const EdgeInsets.only(top: 28, bottom: 14),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(
        child: Text(
          name,
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      const SizedBox(width: 12),
      Text(detail, style: const TextStyle(color: muted, fontSize: 11)),
    ],
  ),
);
Widget pill(String text, {Color color = lime}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  decoration: BoxDecoration(
    color: color.withValues(alpha: .1),
    borderRadius: BorderRadius.circular(30),
    border: Border.all(color: color.withValues(alpha: .2)),
  ),
  child: Text(
    text,
    style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
  ),
);
void message(BuildContext context, String text) =>
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
Future<void> attempt(
  BuildContext context,
  Future<void> Function() action,
) async {
  try {
    await action();
  } catch (e) {
    if (context.mounted) message(context, e.toString());
  }
}

/// Constrain the Navigator itself so pushed routes and overlays share the frame.
class PhoneFrame extends StatelessWidget {
  final Widget child;
  const PhoneFrame({super.key, required this.child});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final framed = constraints.maxWidth > 500;
      final margin = framed ? 20.0 : 0.0;
      final width = constraints.maxWidth.clamp(0.0, 440.0);
      final height = (constraints.maxHeight - margin * 2).clamp(
        0.0,
        double.infinity,
      );
      return Container(
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topCenter,
            radius: 1.4,
            colors: [Color(0xFF1B2A1B), Color(0xFF070A08)],
          ),
        ),
        padding: EdgeInsets.symmetric(vertical: margin),
        child: Container(
          key: const ValueKey('phone-frame'),
          width: width,
          height: height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: ink,
            borderRadius: BorderRadius.circular(framed ? 30 : 0),
            border: framed ? Border.all(color: Colors.white12) : null,
            boxShadow: framed
                ? [const BoxShadow(color: Colors.black54, blurRadius: 70)]
                : null,
          ),
          child: MediaQuery(
            data: MediaQuery.of(context).copyWith(size: Size(width, height)),
            child: child,
          ),
        ),
      );
    },
  );
}

class SelectionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final ValueChanged<bool>? onSelected;
  final IconData? icon;
  const SelectionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.icon,
  });

  @override
  Widget build(BuildContext context) => ChoiceChip(
    label: Text(label),
    selected: selected,
    onSelected: onSelected,
    showCheckmark: icon == null,
    checkmarkColor: ink,
    avatar: icon == null
        ? null
        : Icon(icon, size: 17, color: selected ? ink : lime),
    selectedColor: lime,
    backgroundColor: card,
    labelStyle: TextStyle(
      color: selected ? ink : white,
      fontWeight: FontWeight.w700,
    ),
    side: BorderSide(color: selected ? lime : Colors.white24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  );
}

class CustomRhythm extends StatelessWidget {
  final String kind;
  final int minutes;
  final void Function(String, int) onChanged;
  const CustomRhythm({
    super.key,
    required this.kind,
    required this.minutes,
    required this.onChanged,
  });
  @override
  Widget build(BuildContext context) => Wrap(
    spacing: 8,
    children: [
      OutlinedButton.icon(
        icon: const Icon(Icons.edit_outlined, size: 17),
        label: Text(kinds.contains(kind) ? 'Custom movement' : kind),
        onPressed: () async {
          final value = await showDialog<String>(
            context: context,
            builder: (_) => _CustomValue(
              numeric: false,
              initial: kinds.contains(kind) ? '' : kind,
            ),
          );
          if (value != null && context.mounted) onChanged(value, minutes);
        },
      ),
      OutlinedButton.icon(
        icon: const Icon(Icons.timer_outlined, size: 17),
        label: Text(
          [5, 10, 20].contains(minutes)
              ? 'Custom time'
              : '$minutes min · custom',
        ),
        onPressed: () async {
          final value = await showDialog<String>(
            context: context,
            builder: (_) => _CustomValue(numeric: true, initial: '$minutes'),
          );
          if (value != null && context.mounted) {
            onChanged(kind, int.parse(value));
          }
        },
      ),
    ],
  );
}

class _CustomValue extends StatefulWidget {
  final bool numeric;
  final String initial;
  const _CustomValue({required this.numeric, required this.initial});
  @override
  State<_CustomValue> createState() => _CustomValueState();
}

class _CustomValueState extends State<_CustomValue> {
  final form = GlobalKey<FormState>();
  late final text = TextEditingController(text: widget.initial);
  @override
  void dispose() {
    text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.numeric ? 'Your time, your pace' : 'Make it your move'),
    content: Form(
      key: form,
      child: TextFormField(
        controller: text,
        autofocus: true,
        maxLength: widget.numeric ? 2 : 20,
        keyboardType: widget.numeric
            ? TextInputType.number
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: widget.numeric ? 'Minutes · 2 to 60' : 'Movement name',
        ),
        validator: (value) {
          if (widget.numeric) {
            final n = int.tryParse(value ?? '');
            return n == null || n < 2 || n > 60
                ? 'Choose 2 to 60 minutes.'
                : null;
          }
          return value == null || value.trim().isEmpty
              ? 'Give your move a name.'
              : null;
        },
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      TextButton(
        onPressed: () {
          if (form.currentState!.validate()) {
            Navigator.pop(context, text.text.trim());
          }
        },
        child: const Text('Use this'),
      ),
    ],
  );
}
