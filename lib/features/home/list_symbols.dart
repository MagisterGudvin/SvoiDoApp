import 'package:material_ui/material_ui.dart';
import 'package:svoido/app/glass.dart';
import 'package:svoido/app/design.dart';
import 'package:svoido/l10n/strings.dart';

typedef _Entry = ({
  String id,
  IconData glyph,
  String emoji,
  String label,
  int group,
});

// Share the immutable catalogue across visible rows in the same locale.
final _catalogue = Expando<List<_Entry>>();
List<_Entry> _entries(Strings s) => _catalogue[s] ??= [
  (
    id: 'home',
    glyph: Icons.home_outlined,
    emoji: '🏠',
    label: s.glyphHome,
    group: 0,
  ),
  (
    id: 'kitchen',
    glyph: Icons.restaurant_rounded,
    emoji: '🍴',
    label: s.glyphKitchen,
    group: 0,
  ),
  (
    id: 'pet',
    glyph: Icons.pets_outlined,
    emoji: '🐾',
    label: s.glyphPet,
    group: 0,
  ),
  (
    id: 'plants',
    glyph: Icons.eco_outlined,
    emoji: '🌿',
    label: s.glyphPlants,
    group: 0,
  ),
  (
    id: 'family',
    glyph: Icons.groups_outlined,
    emoji: '👪',
    label: s.glyphFamily,
    group: 0,
  ),
  (
    id: 'clean',
    glyph: Icons.cleaning_services_outlined,
    emoji: '🧹',
    label: s.glyphClean,
    group: 0,
  ),
  (
    id: 'work',
    glyph: Icons.work_outline_rounded,
    emoji: '💼',
    label: s.glyphWork,
    group: 1,
  ),
  (
    id: 'rocket',
    glyph: Icons.rocket_launch_outlined,
    emoji: '🚀',
    label: s.glyphRocket,
    group: 1,
  ),
  (
    id: 'school',
    glyph: Icons.school_outlined,
    emoji: '🎒',
    label: s.glyphSchool,
    group: 1,
  ),
  (
    id: 'books',
    glyph: Icons.menu_book_rounded,
    emoji: '📚',
    label: s.glyphBooks,
    group: 1,
  ),
  (
    id: 'code',
    glyph: Icons.code_rounded,
    emoji: '💻',
    label: s.glyphCode,
    group: 1,
  ),
  (
    id: 'idea',
    glyph: Icons.lightbulb_outline_rounded,
    emoji: '💡',
    label: s.glyphIdea,
    group: 1,
  ),
  (
    id: 'cart',
    glyph: Icons.shopping_cart_outlined,
    emoji: '🛒',
    label: s.glyphCart,
    group: 2,
  ),
  (
    id: 'bill',
    glyph: Icons.receipt_long_outlined,
    emoji: '🧾',
    label: s.glyphBill,
    group: 2,
  ),
  (
    id: 'gift',
    glyph: Icons.card_giftcard_rounded,
    emoji: '🎁',
    label: s.glyphGift,
    group: 2,
  ),
  (
    id: 'wallet',
    glyph: Icons.account_balance_wallet_outlined,
    emoji: '💳',
    label: s.glyphWallet,
    group: 2,
  ),
  (
    id: 'food',
    glyph: Icons.local_grocery_store_outlined,
    emoji: '🍎',
    label: s.glyphFood,
    group: 2,
  ),
  (
    id: 'bank',
    glyph: Icons.account_balance_outlined,
    emoji: '🏦',
    label: s.glyphBank,
    group: 2,
  ),
  (
    id: 'travel',
    glyph: Icons.flight_takeoff_rounded,
    emoji: '✈️',
    label: s.glyphTravel,
    group: 3,
  ),
  (
    id: 'car',
    glyph: Icons.directions_car_outlined,
    emoji: '🚗',
    label: s.glyphCar,
    group: 3,
  ),
  (
    id: 'bike',
    glyph: Icons.directions_bike_rounded,
    emoji: '🚲',
    label: s.glyphBike,
    group: 3,
  ),
  (
    id: 'camp',
    glyph: Icons.landscape_outlined,
    emoji: '🏕️',
    label: s.glyphCamp,
    group: 3,
  ),
  (
    id: 'beach',
    glyph: Icons.beach_access_outlined,
    emoji: '🏖️',
    label: s.glyphBeach,
    group: 3,
  ),
  (
    id: 'train',
    glyph: Icons.train_outlined,
    emoji: '🚆',
    label: s.glyphTrain,
    group: 3,
  ),
  (
    id: 'sport',
    glyph: Icons.fitness_center_rounded,
    emoji: '🏋️',
    label: s.glyphSport,
    group: 4,
  ),
  (
    id: 'health',
    glyph: Icons.favorite_border_rounded,
    emoji: '❤️',
    label: s.glyphHealth,
    group: 4,
  ),
  (
    id: 'star',
    glyph: Icons.star_border_rounded,
    emoji: '⭐',
    label: s.glyphStar,
    group: 4,
  ),
  (
    id: 'music',
    glyph: Icons.music_note_outlined,
    emoji: '🎵',
    label: s.glyphMusic,
    group: 4,
  ),
  (
    id: 'art',
    glyph: Icons.palette_outlined,
    emoji: '🎨',
    label: s.glyphArt,
    group: 4,
  ),
  (
    id: 'games',
    glyph: Icons.sports_esports_outlined,
    emoji: '🎮',
    label: s.glyphGames,
    group: 4,
  ),
];

const _prefix = 'icon:';
String listIcon(String id, [int tone = -1]) => '$_prefix$id:$tone';
int _tone(String symbol) {
  if (!symbol.startsWith(_prefix)) return -1;
  final v = int.tryParse(symbol.split(':').last) ?? -1;
  return v >= 0 && v < SvoiDoDesign.accents.length ? v : -1;
}

Color _colour(BuildContext context, int tone) {
  final theme = Theme.of(context);
  if (tone < 0) return theme.colorScheme.primary;
  return (theme.brightness == Brightness.dark
      ? SvoiDoDesign.accents
      : SvoiDoDesign.lightAccents)[tone];
}

Color symbolColor(BuildContext context, String symbol) =>
    _colour(context, _tone(symbol));

class ListSymbol extends StatelessWidget {
  const ListSymbol(this.symbol, {this.size = 23, super.key});
  final String symbol;
  final double size;
  @override
  Widget build(BuildContext context) {
    if (symbol.isNotEmpty && !symbol.startsWith(_prefix)) {
      return FittedBox(
        fit: BoxFit.scaleDown,
        child: Text(
          symbol,
          textScaler: TextScaler.noScaling,
          style: TextStyle(
            fontSize: size,
            fontFamilyFallback: const ['Noto Color Emoji'],
          ),
        ),
      );
    }
    final id = symbol.split(':').elementAtOrNull(1);
    final glyph = id == null
        ? null
        : _entries(context.words).where((e) => e.id == id).firstOrNull?.glyph;
    return Icon(
      glyph ?? Icons.folder_outlined,
      color: symbolColor(context, symbol),
      size: size,
    );
  }
}

Future<String?> chooseSymbol(BuildContext context, String current) {
  FocusScope.of(context).unfocus();
  return Navigator.push<String>(
    context,
    MaterialPageRoute(builder: (_) => _Picker(current)),
  );
}

class _Picker extends StatefulWidget {
  const _Picker(this.current);
  final String current;
  @override
  State<_Picker> createState() => _PickerState();
}

class _PickerState extends State<_Picker> {
  late bool emoji =
      widget.current.isNotEmpty && !widget.current.startsWith(_prefix);
  late int tone = _tone(widget.current);
  int group = -1;
  String query = '';
  final controller = TextEditingController();
  final viewKey = GlobalKey();
  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void filter(VoidCallback update) {
    final scroll = PrimaryScrollController.of(viewKey.currentContext!);
    if (scroll.hasClients) scroll.jumpTo(0);
    setState(update);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.words,
        theme = Theme.of(context),
        colors = theme.colorScheme;
    final groups = [
      s.iconHomeGroup,
      s.iconWorkGroup,
      s.iconShopGroup,
      s.iconTripGroup,
      s.iconLifeGroup,
    ];
    final tones = [
      s.accent,
      s.lavender,
      s.blue,
      s.mint,
      s.amber,
      s.coral,
      s.orchid,
    ];
    final raw = query.trim();
    final key = raw.toLowerCase().replaceAll('ё', 'е');
    final own =
        raw.characters.length == 1 &&
        RegExp(
          r'[\u{1F000}-\u{1FAFF}\u2600-\u27BF\u20E3]',
          unicode: true,
        ).hasMatch(raw);
    final items = _entries(s)
        .where(
          (e) =>
              (group < 0 || group == e.group) &&
              '${e.label} ${e.id} ${e.emoji} ${groups[e.group]}'
                  .toLowerCase()
                  .replaceAll('ё', 'е')
                  .contains(key),
        )
        .toList();
    return GlassScaffold(
      appBar: SvoiDoDesign.pageBar(
        context,
        s.chooseIcon,
        actions: [
          IconButton(
            tooltip: s.iconDefault,
            icon: const Icon(Icons.restart_alt),
            onPressed: () => Navigator.pop(context, ''),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        bottom: false,
        child: CustomScrollView(
          key: viewKey,
          keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
          slivers: glassSlivers([
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              sliver: SliverList.list(
                children: [
                  TextField(
                    controller: controller,
                    decoration: InputDecoration(
                      hintText: s.iconSearch,
                      prefixIcon: const Icon(Icons.search),
                      suffixIcon: query.isEmpty
                          ? null
                          : IconButton(
                              tooltip: s.close,
                              icon: const Icon(Icons.close),
                              onPressed: () => filter(() {
                                controller.clear();
                                query = '';
                              }),
                            ),
                    ),
                    onChanged: (value) => filter(() => query = value),
                  ),
                  if (own)
                    ListTile(
                      leading: ListSymbol(raw),
                      title: Text(s.iconUseEmoji),
                      onTap: () => Navigator.pop(context, raw),
                    ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: SvoiDoDesign.compactGap,
                    runSpacing: SvoiDoDesign.compactGap,
                    children: [
                      for (final value in [false, true])
                        ChoiceChip(
                          label: Text(value ? s.emojiSet : s.iconSet),
                          selected: value == emoji,
                          showCheckmark: false,
                          onSelected: (_) => filter(() => emoji = value),
                        ),
                    ],
                  ),
                  if (!emoji) ...[
                    const SizedBox(height: 8),
                    Text(s.iconTint, style: theme.textTheme.labelLarge),
                    Wrap(
                      children: [
                        for (var i = -1; i < SvoiDoDesign.accents.length; i++)
                          Semantics(
                            selected: tone == i,
                            child: IconButton(
                              tooltip: tones[i + 1],
                              onPressed: () => setState(() => tone = i),
                              icon: CircleAvatar(
                                radius: 15,
                                backgroundColor: _colour(context, i),
                                child: Icon(
                                  tone == i
                                      ? Icons.check
                                      : i == -1
                                      ? Icons.auto_awesome
                                      : null,
                                  color: theme.brightness == Brightness.dark
                                      ? Colors.black
                                      : Colors.white,
                                  size: 18,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                  const Divider(),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (var i = -1; i < groups.length; i++)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(end: 8),
                            child: ChoiceChip(
                              label: Text(i < 0 ? s.iconAll : groups[i]),
                              selected: group == i,
                              showCheckmark: false,
                              onSelected: (_) => filter(() => group = i),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (items.isEmpty && !own)
              SliverToBoxAdapter(child: Center(child: Text(s.noResults))),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
              sliver: SliverGrid.builder(
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                  maxCrossAxisExtent: 82,
                  mainAxisExtent: 68,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: items.length,
                itemBuilder: (context, index) {
                  final item = items[index];
                  final symbol = emoji ? item.emoji : listIcon(item.id, tone);
                  final selected = symbol == widget.current;
                  return Semantics(
                    button: true,
                    selected: selected,
                    label: item.label,
                    child: Tooltip(
                      message: item.label,
                      excludeFromSemantics: true,
                      child: Material(
                        color: selected
                            ? colors.primaryContainer
                            : colors.surfaceContainer,
                        borderRadius: SvoiDoDesign.controlRadius,
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          borderRadius: SvoiDoDesign.controlRadius,
                          onTap: () => Navigator.pop(context, symbol),
                          child: Center(
                            child: ExcludeSemantics(
                              child: ListSymbol(symbol, size: 29),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ]),
        ),
      ),
    );
  }
}
