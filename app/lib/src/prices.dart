import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import 'cloud.dart';
import 'collection_entry.dart';
import 'collection_tools.dart';
import 'fragrance.dart';
import 'locale.dart';
import 'offline_catalogue.dart';
import 'wardrobe.dart';

List<Json> rows(dynamic data) => (data as List).cast<Json>();
Future<void> closeMatchingAlerts(Cloud c, CollectionEntry e) async {
  if (c.user == null || e.volume == null || e.catalogId == null) return;
  for (final rule in rows(await c.api.rpc('get_price_alerts'))) {
    if (rule['catalogId'] == e.catalogId &&
        rule['volumeMl'] == e.volume &&
        rule['format'] == e.kind) {
      await c.api.rpc(
        'save_price_alert',
        params: {
          'p_rule': {...rule, 'platform': c.platform, 'active': false},
        },
      );
    }
  }
}

void openPrices(
  BuildContext context,
  Cloud cloud,
  OfflineCatalogue catalogue, {
  Fragrance? f,
  CollectionEntry? entry,
  Json? event,
}) {
  Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => Prices(
        cloud: cloud,
        catalogue: catalogue,
        f: f,
        entry: entry,
        event: event,
      ),
    ),
  );
}

class Prices extends StatefulWidget {
  const Prices({
    super.key,
    required this.cloud,
    required this.catalogue,
    this.f,
    this.entry,
    this.event,
  });
  final Cloud cloud;
  final OfflineCatalogue catalogue;
  final Fragrance? f;
  final CollectionEntry? entry;
  final Json? event;
  @override
  State<Prices> createState() => _PricesState();
}

class _PricesState extends State<Prices> {
  Cloud get cloud => widget.cloud;
  late String region = widget.event?['region'] ?? 'mainland';
  List<Json> offers = [], rules = [], events = [];
  bool loading = false, error = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load([Future<void> Function()? task]) async {
    if (loading) return;
    setState(() {
      loading = true;
      error = false;
    });
    try {
      if (task != null) await task();
      if (widget.f != null) {
        offers = rows(
          await cloud.api.rpc(
            'get_offers',
            params: {
              'p_catalog_id': widget.f!.id,
              'p_region': region,
              'p_volume_ml': widget.event?['volumeMl'] ?? widget.entry?.volume,
            },
          ),
        );
        if (widget.entry != null) {
          offers = offers
              .where((o) => o['format'] == widget.entry!.kind)
              .toList();
        }
        if (widget.event != null) {
          offers = offers
              .where((o) => o['format'] == widget.event!['format'])
              .toList();
        }
      }
      if (cloud.user != null) {
        rules = rows(await cloud.api.rpc('get_price_alerts'));
        events = rows(await cloud.api.rpc('get_price_events'));
      }
    } catch (e) {
      error = true;
      if (mounted && e.toString().contains('alert_limit')) {
        notice(
          context,
          context.t(
            'Limite de alertas atingido. Desativa um alerta.',
            'Alert limit reached. Disable one alert.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  String price(int value) => money(value, english: context.english);
  String name(Json item) {
    final f = widget.catalogue.byId[item['catalogId']];
    return '${f?.name ?? item["catalogId"]} · ${f?.concentration ?? ""} · ${item["volumeMl"]} ml';
  }

  Future<void> edit(Json item, {bool existing = false}) async {
    final t = context.t;
    var amount = item['targetCents'] ?? widget.entry?.targetCents;
    var value = amount == null ? '' : (amount / 100).toStringAsFixed(2);
    bool drop = item['mode'] == 'drop',
        total = item['basis'] != 'item',
        shop = existing && item['merchant'] != null;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, update) => AlertDialog(
          title: Text(name(item)),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  t(
                    'Portugal · EUR. Guardamos esta regra no servidor para acompanhar a oferta.',
                    'Portugal · EUR. This rule is saved on the server to track the offer.',
                  ),
                ),
                SwitchListTile(
                  title: Text(t('Qualquer descida', 'Any drop')),
                  value: drop,
                  onChanged: (v) => update(() => drop = v),
                ),
                if (!drop)
                  TextFormField(
                    initialValue: value,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: t('Preço-alvo (€)', 'Target (€)'),
                    ),
                    onChanged: (v) => update(() => value = v),
                  ),
                SwitchListTile(
                  title: Text(t('Incluir portes', 'Include shipping')),
                  value: total,
                  onChanged: (v) => update(() => total = v),
                ),
                if (cloud.pro && item['merchant'] != null)
                  SwitchListTile(
                    title: Text(item['merchant']),
                    value: shop,
                    onChanged: (v) => update(() => shop = v),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(t('Cancelar', 'Cancel')),
            ),
            FilledButton(
              onPressed: drop || (cents(value) ?? 0) > 0
                  ? () => Navigator.pop(c, true)
                  : null,
              child: Text(t('Guardar', 'Save')),
            ),
          ],
        ),
      ),
    );
    if (ok != true || !mounted) return;
    await load(() async {
      await cloud.guest();
      final saved = await cloud.api.rpc(
        'save_price_alert',
        params: {
          'p_rule': {
            if (existing) 'id': item['id'],
            'catalogId': item['catalogId'],
            'volumeMl': item['volumeMl'],
            'format': item['format'],
            'region': item['region'],
            'platform': cloud.platform,
            'mode': drop ? 'drop' : 'target',
            'basis': total ? 'total' : 'item',
            'merchant': shop ? item['merchant'] : null,
            'targetCents': drop ? null : cents(value),
            'active': item['active'] ?? true,
            'muted': item['muted'] ?? false,
          },
        },
      );
      if (mounted) {
        notice(
          context,
          saved['conditionMet'] == true
              ? t('O preço-alvo já foi atingido.', 'Target already reached.')
              : t('Alerta guardado.', 'Alert saved.'),
        );
      }
    });
  }

  Future<void> push(bool active) async {
    final locale = context.t('pt-PT', 'en');
    if (active &&
        !await confirmAction(
          context,
          context.t('Receber alertas de preço?', 'Receive price alerts?'),
          context.t(
            'Só para os teus alertas. Podes desativar aqui a qualquer momento.',
            'Only for your alerts. You can turn these off here.',
          ),
        )) {
      return;
    }
    await load(() async {
      await cloud.guest();
      await cloud.initializePush();
      final messaging = FirebaseMessaging.instance;
      if (active) {
        final permission = await messaging.requestPermission();
        if (permission.authorizationStatus != AuthorizationStatus.authorized) {
          if (mounted) {
            notice(
              context,
              context.t(
                'Sem permissão. Os alertas continuam aqui.',
                'Permission denied. Alerts remain here.',
              ),
            );
          }
          return;
        }
      }
      final key = 'device.${cloud.user!.id}';
      String? token = await Vault.storage.read(key: key);
      if (active) {
        final registration = messaging.onRegistered.first.timeout(
          const Duration(seconds: 25),
        );
        await messaging.register();
        token = await registration;
        await Vault.storage.write(key: key, value: token);
      }
      if (token == null) throw StateError('token');
      await cloud.api.rpc(
        'set_push_device',
        params: {'p_token': token, 'p_locale': locale, 'p_active': active},
      );
      if (active) {
        await Vault.storage.write(
          key: 'locale.${cloud.user!.id}',
          value: locale,
        );
      }
      if (!active) {
        await messaging.unregister();
        await Vault.storage.delete(key: key);
      }
      if (mounted) {
        notice(
          context,
          context.t('Preferências atualizadas.', 'Preferences updated.'),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, f = widget.f, ev = widget.event;
    final diff = ev == null
        ? false
        : !offers.any(
            (o) =>
                o['id'] == ev['offerId'] &&
                o['inStock'] == true &&
                o[ev['basis'] == 'item' ? 'priceCents' : 'totalCents'] ==
                    ev['priceCents'],
          );
    return Scaffold(
      appBar: AppBar(title: Text(t('Preços e alertas', 'Prices and alerts'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (loading)
              const LinearProgressIndicator()
            else if (error)
              TextButton(
                onPressed: load,
                child: Text(
                  t(
                    'Falha ao atualizar. Tentar de novo',
                    'Update failed. Retry',
                  ),
                ),
              )
            else ...[
              if (f != null) ...[
                Text('${f.house} · ${f.name} ${f.concentration}'),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final v in {
                      'mainland': t('Continente', 'Mainland'),
                      'azores': t('Açores', 'Azores'),
                      'madeira': 'Madeira',
                    }.entries)
                      ChoiceChip(
                        label: Text(v.value),
                        selected: region == v.key,
                        onSelected: (_) {
                          region = v.key;
                          load();
                        },
                      ),
                  ],
                ),
                if (diff)
                  Text(
                    t(
                      'A oferta mudou ou já não está disponível.',
                      'This offer has changed or expired.',
                    ),
                  ),
                if (offers.isEmpty)
                  Text(
                    t(
                      'Sem ofertas atuais para esta versão.',
                      'No current offers for this version.',
                    ),
                  ),
                for (final o in offers)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${o["merchant"]} · ${o["volumeMl"]} ml · ${o["format"]}',
                          ),
                          Text(
                            '${price(o["priceCents"])} · ${(o["priceCents"] / 100 / o["volumeMl"]).toStringAsFixed(2)} €/ml',
                          ),
                          Text(
                            o['shippingCents'] == null
                                ? t('Portes desconhecidos', 'Shipping unknown')
                                : t(
                                    'Portes ${price(o["shippingCents"])} · Total ${price(o["totalCents"])}',
                                    'Shipping ${price(o["shippingCents"])} · Total ${price(o["totalCents"])}',
                                  ),
                          ),
                          Text(o['verifiedAt']),
                          if (o['affiliate'] == true)
                            Text(t('Ligação de afiliado', 'Affiliate link')),
                          if (o['inStock'] != true)
                            Text(t('Esgotado', 'Out of stock')),
                          Wrap(
                            children: [
                              if (o['alertsAvailable'] == true)
                                TextButton(
                                  onPressed: () => edit(o),
                                  child: Text(
                                    t('Criar alerta', 'Create alert'),
                                  ),
                                ),
                              if (Uri.tryParse(o['url'])?.scheme == 'https')
                                TextButton(
                                  onPressed: () => launchUrl(
                                    Uri.parse(o['url']),
                                    mode: LaunchMode.externalApplication,
                                  ),
                                  child: Text(t('Ver na loja', 'View store')),
                                ),
                              if (cloud.pro)
                                TextButton(
                                  onPressed: () => load(() async {
                                    final h = rows(
                                      await cloud.api.rpc(
                                        'get_price_history',
                                        params: {
                                          'p_offer_id': o['id'],
                                          'p_platform': cloud.platform,
                                        },
                                      ),
                                    );
                                    if (context.mounted) {
                                      await showDialog<void>(
                                        context: context,
                                        builder: (c) => AlertDialog(
                                          title: Text(
                                            t('Histórico', 'Price history'),
                                          ),
                                          content: SingleChildScrollView(
                                            child: Text(
                                              h.isEmpty
                                                  ? t(
                                                      'Sem histórico disponível',
                                                      'History unavailable',
                                                    )
                                                  : h
                                                        .map(
                                                          (x) =>
                                                              '${x["verifiedAt"]} · ${price(x["priceCents"])}',
                                                        )
                                                        .join('\n'),
                                            ),
                                          ),
                                        ),
                                      );
                                    }
                                  }),
                                  child: Text(t('Histórico', 'History')),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
              const Divider(),
              Text(t('Os teus alertas', 'Your alerts')),
              if (rules.isEmpty)
                Text(
                  t(
                    'Abre uma oferta para criar um alerta.',
                    'Open an offer to create an alert.',
                  ),
                ),
              for (final a in rules)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(name(a)),
                  subtitle: Text(
                    [
                      a['region'],
                      a['targetCents'] == null
                          ? t('Descida', 'Drop')
                          : price(a['targetCents']),
                      if (a['muted']) t('Silenciado', 'Muted'),
                      if (!a['active']) t('Pausado', 'Paused'),
                    ].join(' · '),
                  ),
                  onTap: () => edit(a, existing: true),
                  trailing: PopupMenuButton<String>(
                    itemBuilder: (c) => [
                      PopupMenuItem(
                        value: 'muted',
                        child: Text(
                          a['muted']
                              ? t('Repor som', 'Unmute')
                              : t('Silenciar', 'Mute'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'active',
                        child: Text(
                          a['active']
                              ? t('Pausar', 'Pause')
                              : t('Ativar', 'Enable'),
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Text(t('Eliminar', 'Delete')),
                      ),
                    ],
                    onSelected: (key) => load(() async {
                      if (key == 'delete') {
                        await cloud.api.rpc(
                          'delete_price_alert',
                          params: {'p_id': a['id']},
                        );
                      } else {
                        await cloud.api.rpc(
                          'save_price_alert',
                          params: {
                            'p_rule': {
                              ...a,
                              'platform': cloud.platform,
                              key: !a[key],
                            },
                          },
                        );
                      }
                    }),
                  ),
                ),
              if (cloud.native && const bool.fromEnvironment('SCENT_PUSH'))
                Wrap(
                  children: [
                    for (final b in [true, false])
                      TextButton(
                        onPressed: () => push(b),
                        child: Text(
                          b
                              ? t('Ativar notificações', 'Enable notifications')
                              : t(
                                  'Desativar notificações',
                                  'Disable notifications',
                                ),
                        ),
                      ),
                  ],
                ),
              for (final event in events)
                ListTile(
                  title: Text(name(event)),
                  subtitle: Text(
                    '${price(event["priceCents"])} · ${event["verifiedAt"]}',
                  ),
                  onTap: () => openPrices(
                    context,
                    cloud,
                    widget.catalogue,
                    f: widget.catalogue.byId[event['catalogId']],
                    event: event,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}
