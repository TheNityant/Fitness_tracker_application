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
    padding: EdgeInsets.all(22),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      color: glow ? Color(0xFF151F16) : card,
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
    child: FilledButton(
      onPressed: onTap,
      style: FilledButton.styleFrom(
        minimumSize: Size(double.infinity, 54),
        padding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        backgroundColor: accent(context),
        foregroundColor: Color(0xFF101800),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Flexible(
            child: Text(
              text,
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
            ),
          ),
          SizedBox(width: 12),
          Icon(icon, size: 20),
        ],
      ),
    ),
  );
}

/// A dismiss action remains visible while a sheet's form scrolls.
class SheetPage extends StatelessWidget {
  final String label;
  final Widget child;
  const SheetPage({super.key, required this.label, required this.child});
  @override
  Widget build(BuildContext context) => SizedBox(
    height: MediaQuery.sizeOf(context).height * .92,
    child: Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 4),
          child: Row(
            children: [
              IconButton(
                tooltip: 'Back to app',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_rounded),
              ),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
        Expanded(child: child),
      ],
    ),
  );
}

String sentenceLabel(String value) => value.isEmpty
    ? value
    : value[0].toUpperCase() + value.substring(1).toLowerCase();
Widget eyebrow(String text) => Text(
  sentenceLabel(text),
  style: TextStyle(color: muted, fontSize: 12, fontWeight: FontWeight.w600),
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
    Text(text, style: TextStyle(color: muted, height: 1.6, fontSize: 13));
Widget section(String name, String detail) => Padding(
  padding: EdgeInsets.only(top: 28, bottom: 14),
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceBetween,
    children: [
      Expanded(
        child: Text(
          name,
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      SizedBox(width: 12),
      Text(detail, style: TextStyle(color: muted, fontSize: 11)),
    ],
  ),
);
Widget pill(String text, {Color? color}) => Builder(
  builder: (context) {
    final resolved = color ?? accent(context);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: resolved.withValues(alpha: .1),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: resolved.withValues(alpha: .2)),
      ),
      child: Text(
        sentenceLabel(text),
        style: TextStyle(
          color: resolved,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  },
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
        decoration: BoxDecoration(
          gradient: RadialGradient(
            center: Alignment.topCenter,
            radius: 1.4,
            colors: [Color(0xFF1B2A1B), Color(0xFF070A08)],
          ),
        ),
        padding: EdgeInsets.symmetric(vertical: margin),
        child: Container(
          key: ValueKey('phone-frame'),
          width: width,
          height: height,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: ink,
            borderRadius: BorderRadius.circular(framed ? 30 : 0),
            border: framed ? Border.all(color: Colors.white12) : null,
            boxShadow: framed
                ? [BoxShadow(color: Colors.black54, blurRadius: 70)]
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
        : Icon(icon, size: 17, color: selected ? ink : accent(context)),
    selectedColor: accent(context),
    backgroundColor: card,
    labelStyle: TextStyle(
      color: selected ? ink : white,
      fontWeight: FontWeight.w700,
    ),
    side: BorderSide(color: selected ? accent(context) : Colors.white24),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
  );
}

class CustomRhythm extends StatelessWidget {
  final String kind;
  final int minutes;
  final bool movement;
  final void Function(String, int) onChanged;
  const CustomRhythm({
    super.key,
    required this.kind,
    required this.minutes,
    required this.onChanged,
    this.movement = false,
  });
  @override
  Widget build(BuildContext context) => SelectionChip(
    icon: movement ? Icons.edit_outlined : Icons.timer_outlined,
    label: movement
        ? (kinds.contains(kind) ? 'Custom movement' : kind)
        : ([5, 10, 20].contains(minutes) ? 'Custom time' : '$minutes min'),
    selected: movement ? !kinds.contains(kind) : ![5, 10, 20].contains(minutes),
    onSelected: (_) async {
      final value = await showDialog<String>(
        context: context,
        builder: (_) => _CustomValue(
          numeric: !movement,
          initial: movement ? (kinds.contains(kind) ? '' : kind) : '$minutes',
        ),
      );
      if (value != null && context.mounted) {
        onChanged(
          movement ? value : kind,
          movement ? minutes : int.parse(value),
        );
      }
    },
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
        maxLength: widget.numeric ? 10 : 20,
        keyboardType: widget.numeric
            ? TextInputType.number
            : TextInputType.text,
        decoration: InputDecoration(
          labelText: widget.numeric ? 'Minutes' : 'Movement name',
        ),
        validator: (value) {
          if (widget.numeric) {
            final n = int.tryParse(value ?? '');
            return n == null || n < 1 || n > 2147483647
                ? 'Enter a positive whole number of minutes.'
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
        child: Text('Cancel'),
      ),
      TextButton(
        onPressed: () {
          if (form.currentState!.validate()) {
            Navigator.pop(context, text.text.trim());
          }
        },
        child: Text('Use this'),
      ),
    ],
  );
}

Color accent(BuildContext context) => Theme.of(context).colorScheme.primary;
const themeAccents = {
  'lime': lime,
  'pink': Color(0xFFFFA8D2),
  'blue': Color(0xFF8CC8FF),
  'purple': Color(0xFFCAB1FF),
  'mono': white,
};

const warningText = Color(0xFFFFC59A);
Widget errorNotice(String text) => ConstrainedBox(
  constraints: const BoxConstraints(maxHeight: 64),
  child: SingleChildScrollView(
    child: Text(text, style: const TextStyle(color: warningText)),
  ),
);
