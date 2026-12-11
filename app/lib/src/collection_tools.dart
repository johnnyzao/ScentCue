import 'package:material_ui/material_ui.dart';

import 'cloud.dart';
import 'atelier.dart';
import 'editorial_gallery.dart';
import 'bottle_photo.dart';
import 'motion_cues.dart';
import 'navigation_motion.dart';
import 'collection_entry.dart';
import 'fragrance.dart';
import 'locale.dart';
import 'note_names.dart';
import 'offline_catalogue.dart';
import 'prices.dart';
import 'preferences_screen.dart';
import 'steel_theme.dart';
import 'wardrobe.dart';
import 'bottle_viewer.dart';

void notice(BuildContext c, String text, {VoidCallback? undo}) {
  ScaffoldMessenger.of(c)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        backgroundColor: SteelPalette.of(c).ink,
        content: Text(text, style: TextStyle(color: SteelPalette.of(c).canvas)),
        action: undo == null
            ? null
            : SnackBarAction(
                textColor: SteelPalette.of(c).canvas,
                label: c.t('Desfazer', 'Undo'),
                onPressed: undo,
              ),
      ),
    );
}

Future<bool> confirmAction(BuildContext c, String title, String body) async =>
    await showDialog<bool>(
      context: c,
      builder: (d) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: Text(d.t('Cancelar', 'Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(d.t('Confirmar', 'Confirm')),
          ),
        ],
      ),
    ) ??
    false;

String personalLabel(BuildContext c, CollectionEntry e) => [
  if (e.archived)
    c.t('Arquivo', 'Archived')
  else if (e.destination == Destination.collection)
    switch (e.kind) {
      'sample' => c.t('Amostra', 'Sample'),
      'decant' => 'Decant',
      _ => c.t('Coleção', 'Collection'),
    }
  else
    switch (e.intent) {
      'buy' => c.t('Comprar', 'Buy'),
      'tested' => c.t('Testei', 'Tried'),
      _ => c.t('Desejos', 'Wishlist'),
    },
  if (e.decision.isNotEmpty)
    switch (e.decision) {
      'yes' => c.t('Compraria', 'Would buy'),
      'no' => c.t('Não compraria', 'Would skip'),
      _ => c.t('Voltar a testar', 'Try again'),
    },
  if (e.note.isNotEmpty) e.note,
].join(' · ');

class EmptyShelf extends StatelessWidget {
  const EmptyShelf({
    super.key,
    required this.collection,
    required this.add,
    required this.explore,
    required this.byNote,
    required this.catalogue,
    required this.open,
  });
  final bool collection;
  final VoidCallback add, explore;
  final ValueChanged<String> byNote;
  final OfflineCatalogue catalogue;
  final void Function(Fragrance, String) open;
  @override
  Widget build(BuildContext context) {
    final t = context.t, p = SteelPalette.of(context);
    const notes = ['Rosa', 'Baunilha', 'Bergamota', 'Cedro', 'Jasmim'];
    final items = covers(catalogue);
    final picks = [
      for (final id in [ckOneId, coolWaterId, millionId])
        if (catalogue.byId[id] case final f?)
          if (f.photo?.depiction == PhotoDepiction.bottle) f,
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (items.isNotEmpty) ...[
          EditorialGallery(
            items: items,
            open: (f) => open(f, 'cover-${f.id}'),
            wishlist: !collection,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(13, 20, 13, 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final (i, n) in notes.indexed)
                  Expanded(
                    child: MotionBeat(
                      duration: const Duration(milliseconds: 950),
                      builder: (c, x, child) {
                        final phase = motionPhase(
                          x,
                          .22 + .08 * i,
                          .65 + .08 * i,
                        );
                        return Transform.scale(
                          scale: .8 + .2 * Curves.easeOutBack.transform(phase),
                          child: Opacity(
                            opacity: motionEase(phase, 0, .7),
                            child: child,
                          ),
                        );
                      },
                      child: InkWell(
                        onTap: () => byNote(n),
                        borderRadius: BorderRadius.circular(26),
                        child: Column(
                          children: [
                            FractionallySizedBox(
                              widthFactor: .80,
                              child: Container(
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(color: p.shelf),
                                ),
                                padding: const EdgeInsets.all(3),
                                child: ClipOval(
                                  child: Image.asset(
                                    'assets/notes/${n.toLowerCase()}.webp',
                                    fit: BoxFit.cover,
                                    excludeFromSemantics: true,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                noteName(n, context.english),
                                style: editorial(
                                  p.ink,
                                  15,
                                ).copyWith(letterSpacing: 0),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: p.line, indent: 20, endIndent: 20),
        ],
        if (picks.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 10, 9),
            child: Row(
              children: [
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: collection
                              ? t('Em ', 'In ')
                              : t('Para ', 'To '),
                        ),
                        TextSpan(
                          text: collection
                              ? t('destaque', 'focus')
                              : t('experimentar', 'try'),
                          style: const TextStyle(fontStyle: FontStyle.italic),
                        ),
                      ],
                    ),
                    style: editorial(p.ink, 29),
                  ),
                ),
                TextButton(
                  onPressed: explore,
                  child: Text(t('Ver todos  →', 'View all  →')),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              spacing: 10,
              children: [
                for (final f in (collection ? picks : picks.reversed))
                  Expanded(
                    child: InkWell(
                      onTap: () => open(f, 'pick-${f.id}'),
                      child: Column(
                        children: [
                          AspectRatio(
                            aspectRatio: .77,
                            child: PerfumeArch(f, tag: 'pick-${f.id}'),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            f.house.toUpperCase(),
                            style: indexLabel(p.accent)
                                .copyWith(fontSize: 9, letterSpacing: 1.05),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 5),
                          Text(
                            campaignName(f),
                            style: editorial(p.ink, 17),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
        Padding(
          padding: const EdgeInsets.fromLTRB(22, 28, 22, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                collection
                    ? t('A tua prateleira', 'Your shelf')
                    : t('Os teus desejos', 'Your wishlist'),
                style: editorial(
                  p.ink,
                  30,
                ).copyWith(fontStyle: FontStyle.italic),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 7),
              Text(
                collection
                    ? t(
                        'Ainda não tens perfumes na coleção.',
                        'Your collection is empty.',
                      )
                    : t(
                        'Guarda aqui os perfumes que queres experimentar.',
                        'Save fragrances you want to try here.',
                      ),
                style: TextStyle(color: p.muted, fontSize: 13),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                icon: const Icon(Icons.add, size: 20),
                onPressed: add,
                label: Text(
                  collection
                      ? t(
                          'Adicionar o primeiro perfume',
                          'Add your first fragrance',
                        )
                      : t('Adicionar um desejo', 'Add a wish'),
                  textAlign: TextAlign.center,
                ),
              ),
              TextButton.icon(
                iconAlignment: IconAlignment.end,
                icon: const Icon(Icons.arrow_forward, size: 17),
                onPressed: explore,
                label: Text(t('Explorar o catálogo', 'Browse the catalogue')),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class Today extends StatelessWidget {
  const Today({
    super.key,
    required this.entry,
    required this.wear,
    required this.open,
    required this.swap,
    required this.occasion,
    required this.choose,
  });
  final CollectionEntry entry;
  final VoidCallback wear, open;
  final VoidCallback? swap, choose;
  final String occasion;
  @override
  Widget build(BuildContext context) {
    final t = context.t, p = SteelPalette.of(context), e = entry;
    final days = e.lastWear == null
        ? null
        : DateTime.now().difference(e.lastWear!).inDays;
    final why = days == null
        ? t('Ainda sem usos registados.', 'No wears logged yet.')
        : days <= 0
        ? t('Usaste nas últimas 24 horas.', 'Worn in the last 24 hours.')
        : days == 1
        ? t('Usaste ontem.', 'Last worn yesterday.')
        : t('Último uso há $days dias.', 'Last worn $days days ago.');
    final image = e.fragrance?.photo;
    final photo = image?.depiction == PhotoDepiction.bottle ? image : null;
    final campaign =
        photo != null &&
        [...coverIds, ckOneId, millionId].contains(e.fragrance?.id);
    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: ColoredBox(
        color: p.stage,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            InkWell(
              onTap: open,
              child: MotionBeat(
                key: ValueKey(e.id),
                duration: const Duration(milliseconds: 540),
                builder: (c, x, child) => Transform.translate(
                  offset: Offset(0, 9 * (1 - motionEase(x, 0, 1))),
                  child: Opacity(
                    opacity: .35 + .65 * motionEase(x, 0, .7),
                    child: child,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (campaign)
                      EditorialGallery(
                        items: [e.fragrance!],
                        open: (_) => open(),
                        wishlist: false,
                        heroTag: 'today-${e.id}',
                      )
                    else if (photo != null)
                      SizedBox(
                        height: 210,
                        child: Center(
                          child: AspectRatio(
                            aspectRatio: .86,
                            child: PerfumeArch(
                              e.fragrance!,
                              tag: 'today-${e.id}',
                            ),
                          ),
                        ),
                      ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(19, 18, 19, 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  t('PARA HOJE', 'FOR TODAY'),
                                  style: indexLabel(p.accent),
                                ),
                              ),
                              Icon(Icons.north_east, size: 17, color: p.muted),
                            ],
                          ),
                          if (!campaign) ...[
                            const SizedBox(height: 14),
                            if (e.house.isNotEmpty)
                              Text(
                                [
                                  e.house.toUpperCase(),
                                  e.strength,
                                ].where((s) => s.isNotEmpty).join('   /   '),
                                style: indexLabel(p.muted),
                              ),
                            const SizedBox(height: 6),
                            Text.rich(
                              TextSpan(text: e.name),
                              style: editorial(p.ink, 34),
                              maxLines: 3,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                          const SizedBox(height: 8),
                          Text(
                            [
                              if (e.favorite) t('Favorito', 'Favourite'),
                              if (occasion.isNotEmpty && e.occasion == occasion)
                                occasion,
                              why,
                            ].join(' · '),
                            style: TextStyle(fontSize: 13, color: p.muted),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 16, 16),
              child: Wrap(
                spacing: 5,
                children: [
                  FilledButton.icon(
                    onPressed: wear,
                    icon: const Icon(Icons.done, size: 19),
                    label: Text(t('Usei hoje', 'Wore today')),
                  ),
                  if (swap != null)
                    IconButton(
                      icon: const Icon(Icons.shuffle),
                      tooltip: t('Trocar', 'Shuffle'),
                      onPressed: swap,
                    ),
                  if (choose != null)
                    IconButton(
                      icon: const Icon(Icons.tune),
                      tooltip: t('Ocasião', 'Occasion'),
                      onPressed: choose,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

void chooseOccasion(
  BuildContext c,
  List<CollectionEntry> entries,
  ValueChanged<String> select,
) {
  showModalBottomSheet<void>(
    context: c,
    builder: (d) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final s in {'', ...entries.map((e) => e.occasion)})
            ListTile(
              title: Text(
                s.isEmpty ? d.t('Qualquer ocasião', 'Any occasion') : s,
              ),
              onTap: () {
                select(s);
                Navigator.pop(d);
              },
            ),
        ],
      ),
    ),
  );
}

void showArchive(
  BuildContext c,
  List<CollectionEntry> all,
  Future<bool> Function(CollectionEntry) change,
) {
  showModalBottomSheet<void>(
    context: c,
    builder: (d) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          for (final e in all.where((e) => e.archived))
            ListTile(
              title: Text(e.name),
              subtitle: Text(e.note),
              trailing: IconButton(
                tooltip: d.t('Recuperar', 'Restore'),
                icon: const Icon(Icons.unarchive_outlined),
                onPressed: () async {
                  if (await change(e.change({'archived': false})) &&
                      d.mounted) {
                    Navigator.pop(d);
                  }
                },
              ),
            ),
        ],
      ),
    ),
  );
}

class DiaryScreen extends StatefulWidget {
  const DiaryScreen({
    super.key,
    required this.read,
    required this.change,
    required this.events,
    required this.cloud,
  });
  final List<CollectionEntry> Function() read;
  final Future<bool> Function(CollectionEntry) change;
  final Listenable events;
  final Cloud? cloud;
  @override
  State<DiaryScreen> createState() => _DiaryState();
}

class _DiaryState extends State<DiaryScreen> {
  DateTime? day;
  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.events,
    builder: (c, _) {
      final t = c.t, p = SteelPalette.of(c);
      final entries = widget.read().where((e) => !e.example).toList()
        ..sort((a, b) => b.wears.length.compareTo(a.wears.length));
      final events = [
        for (final e in entries)
          for (final w in e.wears.entries)
            (e, w.key, DateTime.parse(w.value).toLocal()),
      ]..sort((a, b) => b.$3.compareTo(a.$3));
      final selected = events.any((v) => DateUtils.isSameDay(v.$3, day))
          ? day
          : null;
      final groups = {
        for (final e in entries.where((e) => !e.archived)) ...e.tiers.keys,
      }.toList()..sort();
      return Scaffold(
        appBar: AppBar(title: Text(t('Diário', 'Diary'))),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(18),
            children: [
              Text(
                events.length == 1
                    ? t('1 uso registado', '1 wear logged')
                    : t(
                        '${events.length} usos registados',
                        '${events.length} wears logged',
                      ),
                style: editorial(p.ink, 31),
              ),
              if (events.isEmpty)
                Text(
                  t(
                    'Regista o primeiro uso na prateleira.',
                    'Log your first wear from the shelf.',
                  ),
                ),
              if (events.isNotEmpty) ...[
                CalendarDatePicker(
                  key: ValueKey(selected),
                  initialDate: selected ?? DateUtils.dateOnly(events.first.$3),
                  firstDate: DateUtils.dateOnly(events.last.$3),
                  lastDate: DateUtils.dateOnly(events.first.$3),
                  selectableDayPredicate: (d) =>
                      events.any((v) => DateUtils.isSameDay(v.$3, d)),
                  onDateChanged: (v) => setState(() => day = v),
                ),
                if (selected != null)
                  TextButton(
                    onPressed: () => setState(() => day = null),
                    child: Text(t('Todos os dias', 'All days')),
                  ),
              ],
              if (widget.cloud?.pro == true && groups.isNotEmpty)
                ExpansionTile(
                  title: Text(
                    t('Classificações por ocasião', 'Occasion tiers'),
                  ),
                  children: [
                    for (final group in groups)
                      for (final tier in const ['S', 'A', 'B', 'C', 'D'])
                        if (entries.any(
                          (e) => !e.archived && e.tiers[group] == tier,
                        ))
                          ListTile(
                            leading: Text(tier, style: editorial(p.ink, 24)),
                            title: Text(
                              group == '★' ? t('Geral', 'Overall') : group,
                            ),
                            subtitle: Text(
                              entries
                                  .where(
                                    (e) =>
                                        !e.archived && e.tiers[group] == tier,
                                  )
                                  .map((e) => e.name)
                                  .join(' · '),
                            ),
                          ),
                  ],
                ),
              if (widget.cloud?.pro == true)
                ExpansionTile(
                  title: Text(t('Utilização e custo', 'Usage and cost')),
                  children: [
                    for (final e in entries.where(
                      (e) => e.destination == Destination.collection,
                    ))
                      ListTile(
                        title: Text(e.name),
                        subtitle: Text(
                          '${e.wears.length} × · ${e.costPerWear == null ? t("Ainda sem dados", "No data yet") : "${e.costPerWear!.toStringAsFixed(2)} ${e.currency} / ${t("uso", "wear")}"}',
                        ),
                      ),
                  ],
                )
              else
                ListTile(
                  leading: const Icon(Icons.insights),
                  title: Text(
                    t(
                      'Estatísticas e custo por uso · Pro',
                      'Stats and cost per wear · Pro',
                    ),
                  ),
                  onTap: () => showPro(c, widget.cloud),
                ),
              for (final (e, k, d) in events)
                if (selected == null || DateUtils.isSameDay(d, selected))
                  ListTile(
                    title: Text(e.name),
                    subtitle: Text(
                      '${dayKey(d)} · ${TimeOfDay.fromDateTime(d).format(c)}',
                    ),
                    onTap: () async {
                      final next = await showDatePicker(
                        context: c,
                        initialDate: d,
                        firstDate: DateTime(1900),
                        lastDate: DateTime.now(),
                      );
                      if (next != null) {
                        await widget.change(
                          e.change({
                            'wears': {
                              ...e.wears,
                              k: DateTime(
                                next.year,
                                next.month,
                                next.day,
                                d.hour,
                                d.minute,
                              ).toUtc().toIso8601String(),
                            },
                          }),
                        );
                        if (mounted) setState(() => day = null);
                      }
                    },
                    trailing: IconButton(
                      tooltip: t('Apagar uso', 'Delete wear'),
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () async {
                        if (await confirmAction(
                          c,
                          t('Apagar uso?', 'Delete wear?'),
                          e.name,
                        )) {
                          await widget.change(
                            e.change({
                              'wears': {...e.wears}..remove(k),
                            }),
                          );
                          if (mounted) setState(() => day = null);
                        }
                      },
                    ),
                  ),
            ],
          ),
        ),
      );
    },
  );
}

class DetailTools extends StatelessWidget {
  const DetailTools({
    super.key,
    required this.entry,
    required this.fragrance,
    required this.all,
    required this.catalogue,
    required this.cloud,
    required this.onAction,
    required this.change,
  });
  final CollectionEntry? entry;
  final Fragrance? fragrance;
  final List<CollectionEntry> all;
  final OfflineCatalogue catalogue;
  final Cloud? cloud;
  final ValueChanged<String> onAction;
  final Future<bool> Function(CollectionEntry) change;
  @override
  Widget build(BuildContext context) {
    final t = context.t, e = entry, f = fragrance;
    return PopupMenuButton<String>(
      tooltip: t('Ações do perfume', 'Fragrance actions'),
      onSelected: (key) async {
        if (key == 'compare' && f != null) {
          await Navigator.push(
            context,
            MaterialPageRoute<void>(
              builder: (_) => Comparison(
                first: f,
                catalogue: catalogue,
                all: all,
                cloud: cloud,
                entry: e,
                save: change,
              ),
            ),
          );
        } else if (key == 'offers' && f != null) {
          openPrices(context, cloud!, catalogue, f: f, entry: e);
        } else if (key == 'tier' && e != null) {
          if (cloud?.pro != true) {
            showPro(context, cloud);
            return;
          }
          var group = e.occasion, level = 'S';
          final ok = await showDialog<bool>(
            context: context,
            builder: (d) => StatefulBuilder(
              builder: (d, update) => AlertDialog(
                title: Text(e.name),
                content: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        initialValue: group,
                        decoration: InputDecoration(
                          labelText: t('Ocasião', 'Occasion'),
                        ),
                        onChanged: (v) => group = v.trim(),
                      ),
                      Wrap(
                        children: [
                          for (final k in ['S', 'A', 'B', 'C', 'D'])
                            ChoiceChip(
                              label: Text(k),
                              selected: level == k,
                              onSelected: (_) => update(() => level = k),
                            ),
                        ],
                      ),
                      for (final kv in e.tiers.entries)
                        Text('${kv.key} · ${kv.value}'),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(d),
                    child: Text(t('Cancelar', 'Cancel')),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(d, true),
                    child: Text(t('Guardar', 'Save')),
                  ),
                ],
              ),
            ),
          );
          if (ok == true) {
            await change(
              e.change({
                'tiers': {...e.tiers, group.isEmpty ? '★' : group: level},
              }),
            );
          }
        } else {
          onAction(key);
        }
      },
      itemBuilder: (c) => [
        if (e != null) ...[
          if (e.available)
            PopupMenuItem(
              value: 'wear',
              child: Text(t('Usei hoje', 'Wore today')),
            ),
          PopupMenuItem(
            value: 'edit',
            child: Text(t('Editar perfume', 'Edit fragrance')),
          ),
          if (!e.example)
            PopupMenuItem(
              value: 'tier',
              child: Text(
                t('Classificar por ocasião · Pro', 'Occasion tiers · Pro'),
              ),
            ),
        ],
        if (f != null)
          PopupMenuItem(
            value: 'compare',
            child: Text(
              t('Comparar e ver alternativas', 'Compare and find alternatives'),
            ),
          ),
        if (f != null && Cloud.pricing && cloud?.enabled == true)
          PopupMenuItem(
            value: 'offers',
            child: Text(t('Preços e alertas', 'Prices and alerts')),
          ),
        if (e != null) ...[
          PopupMenuItem(
            value: 'archive',
            child: Text(t('Arquivar', 'Archive')),
          ),
          PopupMenuItem(value: 'delete', child: Text(t('Eliminar', 'Delete'))),
        ],
      ],
    );
  }
}

class Comparison extends StatefulWidget {
  const Comparison({
    super.key,
    required this.first,
    required this.catalogue,
    required this.all,
    required this.cloud,
    required this.entry,
    required this.save,
  });
  final Fragrance first;
  final OfflineCatalogue catalogue;
  final List<CollectionEntry> all;
  final Cloud? cloud;
  final CollectionEntry? entry;
  final Future<bool> Function(CollectionEntry) save;
  @override
  State<Comparison> createState() => _CompareState();
}

class _CompareState extends State<Comparison> {
  late final picks = <Fragrance>[widget.first];
  late CollectionEntry? current = widget.entry;
  String query = '';
  Set<String> notes(Fragrance f) =>
      f.notes.map((v) => noteName(v, false)).toSet();
  late final base = notes(widget.first);
  late final suggestions = () {
    final scores = {
      for (final f in widget.catalogue.perfumes)
        f: base.intersection(notes(f)).length,
    };
    return scores.keys.where((f) => scores[f]! > 0).toList()
      ..sort((a, b) => scores[b]!.compareTo(scores[a]!));
  }();
  @override
  Widget build(BuildContext context) {
    final t = context.t;
    final matches =
        (query.isEmpty ? suggestions : widget.catalogue.search(query))
            .where((f) => !picks.contains(f))
            .take(25);
    final common = picks.map(notes).reduce((a, b) => a.intersection(b));
    String labels(Set<String> names) =>
        names.map((n) => noteName(n, context.english)).join(', ');
    final entry = current;
    return Scaffold(
      appBar: AppBar(title: Text(t('Comparar', 'Compare'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(
              t(
                'Apenas notas documentadas. A semelhança na pele pode variar.',
                'Documented notes only. They may smell different on skin.',
              ),
            ),
            if (picks.length > 1)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  t('Em comum · ', 'Shared · ') +
                      (common.isEmpty
                          ? t(
                              'Sem coincidências documentadas',
                              'No documented overlap',
                            )
                          : labels(common)),
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                for (final f in picks)
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (f.photo?.depiction == PhotoDepiction.bottle)
                            SizedBox(
                              height: 100,
                              child: Center(
                                child: BottlePicture(
                                  assetId: null,
                                  bottlePhoto: f.photo,
                                ),
                              ),
                            ),
                          Text(
                            f.name,
                            style: editorial(SteelPalette.of(context).ink, 21),
                          ),
                          Text('${f.house} · ${f.concentration}'),
                          if (f.notes.isEmpty)
                            Text(t('Sem notas', 'No notes'))
                          else
                            Text(
                              labels(
                                picks.length == 1
                                    ? notes(f)
                                    : notes(f).difference(common),
                              ),
                            ),
                          for (final e in widget.all.where(
                            (e) => e.catalogId == f.id && !e.example,
                          ))
                            Text(
                              [
                                e.note,
                                e.duration,
                                e.projection,
                                if (e.priceCents != null)
                                  '${e.currency == 'EUR' ? money(e.priceCents!, english: context.english) : "${(e.priceCents! / 100).toStringAsFixed(2)} ${e.currency}"} · ${e.volume ?? "—"} ml',
                                if (e.priceCents != null &&
                                    e.volume != null &&
                                    e.volume! > 0)
                                  '${(e.priceCents! / 100 / e.volume!).toStringAsFixed(2).replaceAll('.', context.english ? '.' : ',')} ${e.currency}/ml',
                              ].where((v) => v.isNotEmpty).join(' · '),
                            ),
                          if (f != widget.first) ...[
                            IconButton(
                              icon: const Icon(Icons.remove_circle_outline),
                              tooltip: t('Retirar', 'Remove'),
                              onPressed: () => setState(() => picks.remove(f)),
                            ),
                            if (entry != null)
                              TextButton(
                                onPressed: () async {
                                  final links = {...entry.alternatives};
                                  if (!links.remove(f.id)) links.add(f.id);
                                  final next = entry.change({
                                    'alternatives': links.toList(),
                                  });
                                  if (await widget.save(next) && mounted) {
                                    setState(() => current = next);
                                  }
                                },
                                child: Text(
                                  entry.alternatives.contains(f.id)
                                      ? t('Desassociar', 'Unlink')
                                      : t(
                                          'Ligar alternativa',
                                          'Link alternative',
                                        ),
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
              ],
            ),
            if (picks.length < 3) ...[
              if (entry != null)
                for (final id in entry.alternatives)
                  if (widget.catalogue.byId[id] case final f?)
                    if (!picks.contains(f))
                      ListTile(
                        leading: const Icon(Icons.link),
                        title: Text(f.name),
                        onTap: () => _select(f),
                      ),
              TextField(
                decoration: InputDecoration(
                  labelText: t(
                    'Procurar outro perfume',
                    'Find another fragrance',
                  ),
                ),
                onChanged: (v) => setState(() => query = v.trim()),
              ),
              if (query.isEmpty)
                Text(
                  t(
                    'Sugestões por notas em comum',
                    'Suggestions by shared notes',
                  ),
                ),
              if (matches.isEmpty)
                Text(
                  t(
                    'Sem resultados. Experimenta outro nome.',
                    'No matches. Try another name.',
                  ),
                ),
              for (final f in matches)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(f.name),
                  subtitle: Text('${f.house} · ${f.concentration}'),
                  trailing: const Icon(Icons.add),
                  onTap: () => _select(f),
                ),
            ],
          ],
        ),
      ),
    );
  }

  void _select(Fragrance f) {
    if (picks.length == 2 && widget.cloud?.pro != true) {
      showPro(context, widget.cloud);
      return;
    }
    setState(() => picks.add(f));
  }
}
