import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'models.dart';
import 'storage.dart';

class C {
  static const cream = Color(0xFFF6EDDA);
  static const forest = Color(0xFF2F4A43);
  static const sage = Color(0xFF6E927F);
  static const sky = Color(0xFF7BA7BC);
  static const rust = Color(0xFFC4472E);
  static const muted = Color(0xFF4A5C54);
  static const line = Color(0xFFE8DEC8);
}

TextStyle head(double s, {Color c = C.forest}) =>
    GoogleFonts.fraunces(fontSize: s, fontWeight: FontWeight.w800, color: c);
TextStyle body(double s, {Color c = C.muted, FontWeight w = FontWeight.w400}) =>
    GoogleFonts.dmSans(fontSize: s, color: c, fontWeight: w);

class Box extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;
  final VoidCallback? onTap;
  final Color color;
  final Color? border;
  final double radius;
  const Box({super.key, required this.child, this.padding = const EdgeInsets.all(16),
    this.onTap, this.color = Colors.white, this.border, this.radius = 22});
  @override
  Widget build(BuildContext context) => Material(
    color: color,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(radius),
        side: BorderSide(color: border ?? C.line)),
    child: InkWell(
        borderRadius: BorderRadius.circular(radius),
        onTap: onTap,
        hoverColor: const Color(0x246E927F),
        splashColor: const Color(0x406E927F),
        highlightColor: const Color(0x2E6E927F),
        child: Padding(padding: padding, child: child)),
  );
}

class Tag extends StatelessWidget {
  final String text;
  final Color bg, fg;
  const Tag(this.text, this.bg, this.fg, {super.key});
  @override
  Widget build(BuildContext context) => Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(20)),
      child: Text(text, style: body(13, c: fg, w: FontWeight.w700)));
}

class PlaceThumb extends StatelessWidget {
  final List<Color> colors;
  final double size;
  const PlaceThumb(this.colors, {super.key, this.size = 62});
  @override
  Widget build(BuildContext context) => Container(
      width: size, height: size,
      decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
              begin: Alignment.topLeft, end: Alignment.bottomRight, colors: colors)));
}

class Btn extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  final Color? bg, fg;
  final bool outlined;
  final IconData? icon;
  const Btn(this.label, this.onTap, {super.key, this.bg, this.fg, this.outlined = false, this.icon});
  @override
  Widget build(BuildContext context) {
    final b = bg ?? C.forest;
    final f = fg ?? (outlined ? C.forest : C.cream);
    final dark = b == C.forest || b == C.rust;
    return SizedBox(
      height: 54,
      child: outlined
          ? OutlinedButton(
          onPressed: onTap,
          style: OutlinedButton.styleFrom(foregroundColor: f, side: BorderSide(color: f, width: 1.5), shape: const StadiumBorder())
              .copyWith(overlayColor: appOverlay),
          child: Text(label, style: body(16, c: f, w: FontWeight.w700)))
          : ElevatedButton.icon(
          onPressed: onTap,
          icon: Icon(icon, size: icon == null ? 0 : 20, color: f),
          style: ElevatedButton.styleFrom(backgroundColor: b, elevation: 0, shape: const StadiumBorder())
              .copyWith(overlayColor: dark ? lightOverlay : appOverlay),
          label: Text(label, style: body(16, c: f, w: FontWeight.w700))),
    );
  }
}

class Bar extends StatelessWidget {
  final double v;
  final Color color, track;
  const Bar(this.v, {super.key, this.color = C.sage, this.track = const Color(0xFFEDE3CC)});
  @override
  Widget build(BuildContext context) => ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: LinearProgressIndicator(
          value: v.clamp(0, 1), minHeight: 10, color: color, backgroundColor: track));
}

class BackDot extends StatelessWidget {
  final VoidCallback? onTap;
  const BackDot({super.key, this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
      onTap: onTap ?? () => Navigator.maybePop(context),
      customBorder: const CircleBorder(),
      child: Container(
          width: 48, height: 48,
          decoration: BoxDecoration(
              color: Colors.white, shape: BoxShape.circle, border: Border.all(color: C.line)),
          child: const Icon(Icons.chevron_left, color: C.forest, size: 28)));
}

class SubPage extends StatelessWidget {
  final String title;
  final String? sub;
  final Widget child;
  final Widget? bottom;
  const SubPage(this.title, {super.key, this.sub, required this.child, this.bottom});
  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: C.cream,
    body: SafeArea(
        child: Column(children: [
          Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 22, 12),
              child: Row(children: [
                const BackDot(),
                const SizedBox(width: 14),
                Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(title, style: head(26)),
                      if (sub != null) Text(sub!, style: body(14)),
                    ])),
              ])),
          Expanded(child: child),
          if (bottom != null)
            Padding(padding: const EdgeInsets.fromLTRB(22, 8, 22, 16), child: bottom),
        ])),
  );
}

// ---------------- PLACE - matches destinations.json exactly, NO MOCK DATA ----------------
class Hotel {
  final String name, area, type, priceLabel;
  final double rating;
  final int pricePkr;
  const Hotel({required this.name, required this.area, required this.type, required this.priceLabel, required this.rating, required this.pricePkr});
  factory Hotel.fromMap(Map<String, dynamic> j) => Hotel(
    name: '${j['name'] ?? ''}',
    area: '${j['area'] ?? ''}',
    type: '${j['type'] ?? ''}',
    priceLabel: '${j['price_label'] ?? (j['price_pkr'] != null ? 'PKR ${j['price_pkr']}' : '')}',
    rating: (j['rating'] as num?)?.toDouble() ?? 0,
    pricePkr: (j['price_pkr'] as num?)?.toInt() ?? 0,
  );
}

class Restaurant {
  final String name, area, specialty, priceLabel;
  final double rating;
  const Restaurant({required this.name, required this.area, required this.specialty, required this.priceLabel, required this.rating});
  factory Restaurant.fromMap(Map<String, dynamic> j) => Restaurant(
    name: '${j['name'] ?? ''}',
    area: '${j['area'] ?? ''}',
    specialty: '${j['specialty'] ?? j['cuisine'] ?? ''}',
    priceLabel: '${j['price_label'] ?? ''}',
    rating: (j['rating'] as num?)?.toDouble() ?? 0,
  );
}

class Spot {
  final String name, details, duration, difficulty;
  const Spot({required this.name, required this.details, required this.duration, required this.difficulty});
  factory Spot.fromMap(Map<String, dynamic> j) => Spot(
    name: '${j['name'] ?? ''}',
    details: '${j['details'] ?? ''}',
    duration: '${j['duration'] ?? ''}',
    difficulty: '${j['difficulty'] ?? ''}',
  );
}

class Review {
  final String author, initial, source, date, comment;
  final double rating;
  const Review({required this.author, required this.initial, required this.source, required this.date, required this.comment, required this.rating});
  factory Review.fromMap(Map<String, dynamic> j) => Review(
    author: '${j['author'] ?? ''}',
    initial: '${j['initial'] ?? (j['author'] != null && '${j['author']}'.isNotEmpty ? '${j['author']}'[0] : '?')}',
    source: '${j['source'] ?? ''}',
    date: '${j['date'] ?? ''}',
    comment: '${j['comment'] ?? j['text'] ?? ''}',
    rating: (j['rating'] as num?)?.toDouble() ?? 0,
  );
}

class Place {
  final String id, name, searchName, district, province, category, about;
  final String suggestedStay, vehicleRequired, nearestAirport;
  final double rating;
  final List<Color> colors;
  final double lat, lng;
  final int elevationM;
  final List<String> bestMonths, highlights;
  final List<Hotel> hotels;
  final List<Restaurant> restaurants;
  final List<Spot> spots;
  final List<Review> reviews;

  const Place({
    required this.id, required this.name, required this.searchName,
    required this.district, required this.province, required this.category,
    required this.about, required this.suggestedStay, required this.vehicleRequired,
    required this.nearestAirport, required this.rating, required this.colors,
    required this.lat, required this.lng, required this.elevationM,
    required this.bestMonths, required this.highlights,
    required this.hotels, required this.restaurants, required this.spots, required this.reviews,
  });

  String get region => '$district, $province';
  String get bestTime => bestMonths.join(' • ');
  String get altitude => '${elevationM.toString().replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (_) => ',')} m';

  factory Place.fromMap(String id, Map<String, dynamic> j) {
    List<Color> parseColors(dynamic c) {
      if (c == null) return [const Color(0xFFCFE3DC), const Color(0xFF2F4A43)];
      return (c as List).map((h) {
        final s = '$h'.replaceAll('#', '');
        return Color(int.parse('FF$s', radix: 16));
      }).toList();
    }
    List<T> parseList<T>(dynamic v, T Function(Map<String, dynamic>) f) {
      if (v == null) return [];
      return (v as List).map((e) {
        if (e is Map<String, dynamic>) return f(e);
        if (e is Map) return f(Map<String, dynamic>.from(e));
        if (e is String) return f({'name': e});
        return f({});
      }).toList();
    }
    final loc = j['location'] as Map<String, dynamic>? ?? {};
    return Place(
      id: id,
      name: j['name'] ?? '',
      searchName: j['search_name'] ?? (j['name'] ?? '').toString().toLowerCase(),
      district: j['district'] ?? '',
      province: j['province'] ?? '',
      category: j['category'] ?? '',
      about: j['about'] ?? '',
      suggestedStay: j['suggested_stay'] ?? '',
      vehicleRequired: j['vehicle_required'] ?? '',
      nearestAirport: j['nearest_airport'] ?? '',
      rating: (j['rating'] as num?)?.toDouble() ?? 0,
      colors: parseColors(j['colors']),
      lat: (loc['lat'] as num?)?.toDouble() ?? 0,
      lng: (loc['lng'] as num?)?.toDouble() ?? 0,
      elevationM: j['elevation_m'] is num
          ? (j['elevation_m'] as num).toInt()
          : int.tryParse('${j['elevation'] ?? ''}'.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,      bestMonths: (j['best_months'] as List?)?.map((e) => '$e').toList() ?? [],
      highlights: (j['highlights'] as List?)?.map((e) => '$e').toList() ?? [],
      hotels: parseList(j['hotels'], Hotel.fromMap),
      restaurants: parseList(j['restaurants'], Restaurant.fromMap),
      spots: parseList(j['spots'], Spot.fromMap),
      reviews: parseList(j['reviews'], Review.fromMap),
    );
  }
}

// ---------------- USER PROFILE (shared, editable) ----------------
class UserStore {
  static final name = ValueNotifier<String>('');
  static final email = ValueNotifier<String>('');
  static final photo = ValueNotifier<String?>(null);
  static String? _uid;
  static bool _hooked = false;

  static void load({required String uid, String? displayName, String? email}) {
    _uid = uid;
    final mail = email ?? '';
    name.value = (displayName != null && displayName.trim().isNotEmpty) ? displayName.trim() : mail.split('@').first;
    UserStore.email.value = mail;
    final p = Store.localGet('photo_$uid');
    photo.value = (p != null && File(p).existsSync()) ? p : null;
    if (!_hooked) {
      _hooked = true;
      photo.addListener(() {
        final id = _uid;
        if (id != null) Store.localSet('photo_$id', photo.value);
      });
    }
  }

  static void reset() {
    _uid = null;
    name.value = '';
    email.value = '';
    photo.value = null;
  }
}

class Avatar extends StatelessWidget {
  final double radius, fontSize;
  const Avatar({super.key, this.radius = 28, this.fontSize = 22});
  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([UserStore.name, UserStore.photo]),
    builder: (_, __) {
      final path = UserStore.photo.value;
      final n = UserStore.name.value.trim();
      return CircleAvatar(
        radius: radius,
        backgroundColor: C.forest,
        backgroundImage: path != null ? FileImage(File(path)) : null,
        child: path != null
            ? null
            : Text(n.isEmpty ? 'Y' : n[0].toUpperCase(),
            style: head(fontSize, c: C.cream)),
      );
    },
  );
}

// ---------------- INTERACTION HELPERS ----------------
final emailRx = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

final appOverlay = WidgetStateProperty.resolveWith<Color?>((s) {
  if (s.contains(WidgetState.pressed)) return const Color(0x382F4A43);
  if (s.contains(WidgetState.hovered)) return const Color(0x1F2F4A43);
  return null;
});

final lightOverlay = WidgetStateProperty.resolveWith<Color?>((s) {
  if (s.contains(WidgetState.pressed)) return const Color(0x40FFFFFF);
  if (s.contains(WidgetState.hovered)) return const Color(0x26FFFFFF);
  return null;
});

class Tap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double radius;
  const Tap({super.key, required this.child, this.onTap, this.radius = 16});
  @override
  State<Tap> createState() => _TapState();
}

class _TapState extends State<Tap> {
  bool hover = false, down = false;
  @override
  Widget build(BuildContext context) => MouseRegion(
    cursor: widget.onTap == null ? MouseCursor.defer : SystemMouseCursors.click,
    onEnter: (_) => setState(() => hover = true),
    onExit: (_) => setState(() => hover = false),
    child: GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => down = true),
      onTapUp: (_) => setState(() => down = false),
      onTapCancel: () => setState(() => down = false),
      onTap: widget.onTap,
      child: Stack(fit: StackFit.passthrough, children: [
        widget.child,
        Positioned.fill(
            child: IgnorePointer(
                child: AnimatedContainer(
                    duration: const Duration(milliseconds: 120),
                    decoration: BoxDecoration(
                        color: down ? const Color(0x476E927F) : (hover ? const Color(0x266E927F) : Colors.transparent),
                        borderRadius: BorderRadius.circular(widget.radius))))),
      ]),
    ),
  );
}

class TabNav {
  static final index = ValueNotifier<int>(0);
}

class EditDelete extends StatelessWidget {
  final VoidCallback onEdit, onDelete;
  const EditDelete({super.key, required this.onEdit, required this.onDelete});
  Widget _b(IconData i, Color c, Color bg, String tip, VoidCallback f) => Tooltip(
      message: tip,
      child: Tap(
          radius: 22, onTap: f,
          child: Container(
              width: 42, height: 42,
              decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
              child: Icon(i, size: 21, color: c))));
  @override
  Widget build(BuildContext context) => Row(mainAxisSize: MainAxisSize.min, children: [
    _b(Icons.edit_outlined, C.forest, const Color(0x266E927F), 'Edit', onEdit),
    Container(margin: const EdgeInsets.symmetric(horizontal: 12), width: 1, height: 30, color: C.line),
    _b(Icons.delete_outline, C.rust, const Color(0x1FC4472E), 'Delete', onDelete),
  ]);
}

Future<bool> confirmDelete(BuildContext context, String what) async =>
    await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Delete this?'),
          content: Text('"$what" will be removed. You can undo right after.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: TextButton.styleFrom(foregroundColor: C.rust),
                child: const Text('Delete')),
          ],
        )) ??
        false;

class AppField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool password;
  final String? error;
  final bool enabled;
  final int maxLines;
  final TextInputType? type;
  final ValueChanged<String>? onChanged, onSubmit;
  final TextInputAction? action;
  const AppField(this.controller, this.label, this.icon,
      {super.key, this.password = false, this.error, this.enabled = true, this.maxLines = 1, this.type, this.onChanged, this.onSubmit, this.action});
  @override
  State<AppField> createState() => _AppFieldState();
}

class _AppFieldState extends State<AppField> {
  bool hide = true;
  OutlineInputBorder _b(Color c) => OutlineInputBorder(borderRadius: BorderRadius.circular(26), borderSide: BorderSide(color: c, width: 1.4));
  @override
  Widget build(BuildContext context) => TextField(
    controller: widget.controller,
    enabled: widget.enabled,
    maxLines: widget.password ? 1 : widget.maxLines,
    obscureText: widget.password && hide,
    keyboardType: widget.type,
    textInputAction: widget.action,
    onChanged: widget.onChanged,
    onSubmitted: widget.onSubmit,
    autocorrect: !widget.password,
    enableSuggestions: !widget.password,
    decoration: InputDecoration(
      labelText: widget.label, errorText: widget.error, filled: true, fillColor: Colors.white,
      prefixIcon: Icon(widget.icon, color: C.sage),
      suffixIcon: widget.password
          ? IconButton(
          tooltip: hide ? 'Show password' : 'Hide password',
          icon: Icon(hide ? Icons.visibility_outlined : Icons.visibility_off_outlined, color: C.muted),
          onPressed: () => setState(() => hide = !hide))
          : null,
      contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
      border: _b(C.line), enabledBorder: _b(C.line), focusedBorder: _b(C.forest),
      errorBorder: _b(C.rust), focusedErrorBorder: _b(C.rust),
    ),
  );
}

Future<DateTime?> pickDate(BuildContext c, DateTime initial, {DateTime? first}) =>
    showDatePicker(context: c, initialDate: initial, firstDate: first ?? DateTime(2020), lastDate: DateTime(2100));

class DateTile extends StatelessWidget {
  final String label, empty;
  final DateTime? value;
  final VoidCallback onTap;
  const DateTile(this.label, this.value, this.onTap, {super.key, this.empty = 'Choose a date'});
  @override
  Widget build(BuildContext context) => Box(
      onTap: onTap, radius: 22, padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      child: Row(children: [
        const Icon(Icons.calendar_month_outlined, color: C.sage),
        const SizedBox(width: 12),
        Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: body(12)),
              Text(value == null ? empty : '${fmtWeekday(value!)}, ${fmtDate(value!, year: true)}',
                  style: body(15, c: value == null ? C.muted : C.forest, w: FontWeight.w700)),
            ])),
      ]));
}

class ChipRow extends StatelessWidget {
  final List<String> options;
  final String selected;
  final ValueChanged<String> onSelect;
  const ChipRow(this.options, this.selected, this.onSelect, {super.key});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
    for (final o in options)
      ChoiceChip(
        label: Text(o),
        selected: o == selected,
        onSelected: (_) => onSelect(o),
        selectedColor: C.forest,
        backgroundColor: Colors.white,
        labelStyle: TextStyle(color: o == selected ? C.cream : C.forest, fontWeight: FontWeight.w700),
        shape: const StadiumBorder(side: BorderSide(color: C.line)),
        showCheckmark: false,
      ),
  ]);
}

class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title, text;
  final Widget? action;
  const EmptyState(this.icon, this.title, this.text, {super.key, this.action});
  @override
  Widget build(BuildContext context) => Center(
      child: Padding(
          padding: const EdgeInsets.all(28),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, size: 54, color: C.sage),
            const SizedBox(height: 12),
            Text(title, style: head(22), textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(text, style: body(15), textAlign: TextAlign.center),
            if (action != null) ...[const SizedBox(height: 18), action!],
          ])));
}

Tag statusTag(String s) {
  switch (s) {
    case 'Upcoming':
      return const Tag('Upcoming', Color(0xFFD7E6EE), Color(0xFF356A8A));
    case 'Ongoing':
    case 'Confirmed':
      return Tag(s, const Color(0xFFD9EBDD), const Color(0xFF2A6B3C));
    default:
      return Tag(s, const Color(0xFFE6E2D6), C.muted);
  }
}

void showUndoSnack(BuildContext context, String text, VoidCallback onUndo) {
  final m = ScaffoldMessenger.of(context)..clearSnackBars();
  var closed = false;
  final c = m.showSnackBar(SnackBar(
      content: Text(text),
      duration: const Duration(seconds: 5),
      action: SnackBarAction(label: 'Undo', onPressed: onUndo)));
  c.closed.then((_) => closed = true);
  Timer(const Duration(seconds: 5), () {
    if (!closed) c.close();
  });
}