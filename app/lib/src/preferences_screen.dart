import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart'
    show UserAttributes, OtpType;
import 'package:url_launcher/url_launcher.dart';

import 'bottle_detail.dart';
import 'shelf_stage.dart';
import 'collection_entry.dart';
import 'collection_store.dart';
import 'collection_tools.dart';
import 'cloud.dart';
import 'locale.dart';
import 'offline_catalogue.dart';
import 'prices.dart';
import 'wardrobe.dart';

Future<void> showPro(
  BuildContext c,
  Cloud? cloud,
) => showModalBottomSheet<void>(
  context: c,
  isScrollControlled: true,
  useSafeArea: true,
  builder: (d) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: ListenableBuilder(
        listenable: cloud ?? const AlwaysStoppedAnimation(0),
        builder: (c, _) {
          final t = c.t;
          Future<void> start(bool restore) async {
            if (cloud == null) return;
            if (cloud.account &&
                !await confirmAction(
                  c,
                  t('Associar à conta?', 'Link to account?'),
                  t(
                    'Esta compra ficará ligada a ${cloud.user!.email} para usar no iPhone e Android.',
                    'Link this purchase to ${cloud.user!.email} for iPhone and Android.',
                  ),
                )) {
              return;
            }
            await cloud.purchase(restore: restore, link: cloud.account);
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Scent Cue Pro',
                      style: TextStyle(fontFamily: 'Newsreader', fontSize: 29),
                    ),
                  ),
                  CloseButton(onPressed: () => Navigator.pop(c)),
                ],
              ),
              Text(
                t(
                  'Compra única · Sem subscrição',
                  'One-time purchase · No subscription',
                ),
              ),
              const SizedBox(height: 12),
              Text(
                t(
                  'Compara três perfumes, cria classificações por ocasião e descobre o custo por uso.',
                  'Compare three fragrances, create occasion tiers and see cost per wear.',
                ),
              ),
              if (Cloud.pricing)
                Text(
                  t(
                    'Até 20 alertas e histórico onde disponível.',
                    'Up to 20 alerts and history where available.',
                  ),
                ),
              const SizedBox(height: 16),
              if (cloud?.pro == true)
                Text(t('Pro ativo', 'Pro active'))
              else if (cloud?.product != null && Cloud.selling)
                FilledButton(
                  onPressed: cloud!.payment == Payment.pending
                      ? null
                      : () => start(false),
                  child: Text(
                    t('Desbloquear · ', 'Unlock · ') + cloud.product!.price,
                  ),
                )
              else
                Text(
                  t(
                    'Compra indisponível neste momento. Podes continuar a usar a versão gratuita.',
                    'Purchases are unavailable. You can keep using the free version.',
                  ),
                ),
              if (cloud != null && cloud.native && cloud.enabled) ...[
                TextButton(
                  onPressed: cloud.payment == Payment.pending
                      ? null
                      : () => start(true),
                  child: Text(t('Restaurar compras', 'Restore purchases')),
                ),
                Text(switch (cloud.payment) {
                  Payment.canceled => t(
                    'Compra cancelada.',
                    'Purchase cancelled.',
                  ),
                  Payment.pending => t(
                    'A aguardar confirmação.',
                    'Awaiting confirmation.',
                  ),
                  Payment.linked => t(
                    'Confirma a conta associada e restaura a compra.',
                    'Check the linked account and restore the purchase.',
                  ),
                  Payment.error => t(
                    'Não foi possível validar. Volta a restaurar.',
                    'Verification failed. Try restoring again.',
                  ),
                  _ => '',
                }),
                if (cloud.payment == Payment.unavailable)
                  TextButton(
                    onPressed: cloud.loadStore,
                    child: Text(t('Tentar novamente', 'Try again')),
                  ),
              ],
              ...links(c, short: true),
            ],
          );
        },
      ),
    ),
  ),
);
List<Widget> links(BuildContext c, {bool short = false}) {
  final t = c.t;
  return [
    for (final item in {
      t('Privacidade', 'Privacy'): t('privacidade', 'privacy'),
      t('Termos', 'Terms'): t('termos', 'terms'),
      if (!short) t('Apoio', 'Support'): t('suporte', 'support'),
      if (!short) t('Licenças', 'Licences'): t('licencas', 'licenses'),
    }.entries)
      ListTile(
        contentPadding: EdgeInsets.zero,
        title: Text(item.key),
        trailing: Icon(
          Cloud.hasSite ? Icons.open_in_new : Icons.chevron_right,
          size: 18,
        ),
        onTap: () async {
          if (!Cloud.hasSite) {
            if (item.value == 'licencas' || item.value == 'licenses') {
              showLicensePage(
                context: c,
                applicationName: 'Scent Cue',
                applicationLegalese: t(
                  'Catálogo sob ODbL 1.0 · Openfume (ODbL) e Scento (CC BY 4.0). Consulta a origem na ficha de cada perfume.',
                  'Catalogue under ODbL 1.0 · Openfume (ODbL) and Scento (CC BY 4.0). Each fragrance links to its source.',
                ),
              );
              return;
            }
            final body = switch (item.value) {
              'privacidade' || 'privacy' => t(
                'Nesta versão local, os registos ficam neste dispositivo. Podes exportá-los ou apagá-los nas definições. Guarda as cópias em privado. Ao abrir uma ligação externa, o site de destino recebe o pedido.',
                'In this local build your collection stays on this device. Export or erase it in Settings. Keep backups private. Following a link sends a request to the external site.',
              ),
              'termos' || 'terms' => t(
                'Versão de teste gratuita para uso pessoal. Os preços pagos e as impressões são os teus próprios registos. As semelhanças de notas são sugestões. Confirma sempre a versão com o vendedor.',
                'Free test build for personal use. Paid prices and impressions are your own records. Shared notes are suggestions. Always check the edition with the seller.',
              ),
              _ => t(
                'Para mudar de dispositivo, guarda uma cópia JSON e restaura-a no novo dispositivo. O CSV serve para consulta. Se a pesquisa não encontrar o perfume, podes adicioná-lo manualmente.',
                'To switch devices, save a JSON backup and restore it on the new device. CSV is for reading. If search finds no match, add the fragrance manually.',
              ),
            };
            await showDialog<void>(
              context: c,
              builder: (d) => AlertDialog(
                scrollable: true,
                title: Text(item.key),
                content: Text(body),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(d),
                    child: Text(t('Fechar', 'Close')),
                  ),
                ],
              ),
            );
            return;
          }
          final uri = Uri.parse(Cloud.site)
              .resolve('/${t("pt-PT", "en")}/${item.value}.html');
          if (!await launchUrl(uri, mode: LaunchMode.externalApplication) &&
              c.mounted) {
            notice(c, t('Não foi possível abrir.', 'Could not open link.'));
          }
        },
      ),
  ];
}

class PreferencesScreen extends StatefulWidget {
  const PreferencesScreen({
    super.key,
    required this.cloud,
    required this.prefs,
    required this.read,
    required this.save,
    required this.reload,
    required this.sync,
    required this.catalogue,
  });
  final Cloud? cloud;
  final Preferences prefs;
  final List<CollectionEntry> Function() read;
  final Future<bool> Function(List<CollectionEntry>) save;
  final Future<void> Function() reload, sync;
  final OfflineCatalogue catalogue;
  @override
  State<PreferencesScreen> createState() => _Settings();
}

class _Settings extends State<PreferencesScreen> {
  bool busy = false;
  final email = TextEditingController(), password = TextEditingController();
  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> run(Future<void> Function() action) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await action();
    } catch (_) {
      if (mounted) {
        notice(
          context,
          context.t(
            'Não foi possível concluir. Confirma os dados e a ligação.',
            'Unable to finish. Check your details and connection.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> export(bool csv) async {
    final rows = widget.read();
    final body = csv ? spreadsheet(rows) : backup(rows);
    await FilePicker.saveFile(
      fileName: 'Scent-Cue.${csv ? "csv" : "json"}',
      bytes: utf8.encode(body),
      mimeType: csv ? 'text/csv' : 'application/json',
    );
  }

  Future<void> import() async {
    final file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (file == null) return;
    if ((await file.length() ?? 0) > 30000000) throw const FormatException();
    final input = restore(utf8.decode(await file.readAsBytes()));
    final merged = mergeBackup(widget.read(), input);
    if (!mounted) return;
    final n = input.length, k = merged.conflicts;
    if (await confirmAction(
      context,
      context.t('Restaurar cópia?', 'Restore backup?'),
      context.t(
        'Registos na cópia · $n. Versões a arquivar · $k. Manténs a versão local e os registos iguais ficam uma vez.',
        'Records in backup · $n. Versions to archive · $k. Local edits are kept and identical records stay once.',
      ),
    )) {
      if (await widget.save(merged.entries) && mounted) {
        notice(context, context.t('Cópia restaurada.', 'Backup restored.'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.t, cloud = widget.cloud, p = widget.prefs;
    final emailValue = email.text.trim();
    Widget section(String title) => Padding(
      padding: const EdgeInsets.only(top: 25, bottom: 9),
      child: Text(
        title,
        style: const TextStyle(fontFamily: 'Newsreader', fontSize: 27),
      ),
    );
    Widget option(String name, IconData icon, Future<void> Function() action) =>
        ListTile(
          leading: Icon(icon),
          contentPadding: EdgeInsets.zero,
          title: Text(name),
          onTap: () => run(action),
        );
    return Scaffold(
      appBar: AppBar(title: Text(t('Definições', 'Settings'))),
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: busy,
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 12),
            children: [
              if (busy) const LinearProgressIndicator(),
              Text(t('Idioma', 'Language')),
              Wrap(
                spacing: 6,
                children: [
                  for (final v in {
                    'system': t('Sistema', 'System'),
                    'pt': 'Português',
                    'en': 'English',
                  }.entries)
                    ChoiceChip(
                      label: Text(v.value),
                      selected: p.language == v.key,
                      onSelected: (_) => run(() => p.update(lang: v.key)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(t('Aspeto', 'Appearance')),
              Wrap(
                spacing: 6,
                children: [
                  for (final v in {
                    'system': t('Sistema', 'System'),
                    'day': t('Dia', 'Light'),
                    'night': t('Noite', 'Dark'),
                  }.entries)
                    ChoiceChip(
                      label: Text(v.value),
                      selected: p.mode == v.key,
                      onSelected: (_) => run(() => p.update(theme: v.key)),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Text(t('Movimento', 'Motion')),
              Wrap(
                spacing: 6,
                children: [
                  for (final v in {
                    'system': t('Sistema', 'System'),
                    'full': t('Completo', 'Full'),
                    'reduced': t('Reduzido', 'Reduced'),
                  }.entries)
                    ChoiceChip(
                      label: Text(v.value),
                      selected: p.motion == v.key,
                      onSelected: (_) => run(() => p.update(movement: v.key)),
                    ),
                ],
              ),
              option(
                'Scent Cue Pro',
                Icons.diamond_outlined,
                () => showPro(context, cloud),
              ),
              section(t('Conta e sincronização', 'Account and sync')),
              if (cloud == null || !cloud.enabled)
                Text(
                  t(
                    'Modo local. A sincronização não está configurada nesta versão. Faz uma cópia antes de mudar de dispositivo.',
                    'Local mode. Sync is not configured in this build. Back up before changing devices.',
                  ),
                )
              else if (!cloud.account) ...[
                Text(
                  t(
                    'Conta opcional. Entra para sincronizar ou restaurar o Pro noutra plataforma.',
                    'Account optional. Sign in to sync or use Pro across platforms.',
                  ),
                ),
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(labelText: 'Email'),
                ),
                TextField(
                  controller: password,
                  obscureText: true,
                  decoration: InputDecoration(
                    labelText: t('Palavra-passe', 'Password'),
                  ),
                ),
                Wrap(
                  spacing: 12,
                  children: [
                    FilledButton(
                      onPressed: () => run(() async {
                        await cloud.detachGuestDevice();
                        await cloud.api.auth.signInWithPassword(
                          email: emailValue,
                          password: password.text,
                        );
                        password.clear();
                        await cloud.refresh();
                        await widget.sync();
                      }),
                      child: Text(t('Entrar', 'Sign in')),
                    ),
                    TextButton(
                      onPressed: () => run(() async {
                        await cloud.api.auth.signUp(
                          email: emailValue,
                          password: password.text,
                          data: {'locale': t('pt-PT', 'en')},
                        );
                        password.clear();
                        if (context.mounted) {
                          notice(
                            context,
                            t(
                              'Confirma o teu email para entrar.',
                              'Confirm your email to sign in.',
                            ),
                          );
                        }
                      }),
                      child: Text(t('Criar conta', 'Create account')),
                    ),
                    TextButton(
                      onPressed: () => run(() async {
                        await cloud.api.auth.resetPasswordForEmail(emailValue);
                        if (!context.mounted) return;
                        var code = '', next = '';
                        final apply = await showDialog<bool>(
                          context: context,
                          builder: (d) => AlertDialog(
                            title: Text(
                              t('Consulta o teu email', 'Check your email'),
                            ),
                            content: SingleChildScrollView(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  TextField(
                                    onChanged: (v) => code = v.trim(),
                                    keyboardType: TextInputType.number,
                                    decoration: InputDecoration(
                                      labelText: t(
                                        'Código de recuperação',
                                        'Recovery code',
                                      ),
                                    ),
                                  ),
                                  TextField(
                                    onChanged: (v) => next = v,
                                    obscureText: true,
                                    decoration: InputDecoration(
                                      labelText: t(
                                        'Nova palavra-passe',
                                        'New password',
                                      ),
                                    ),
                                  ),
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
                                child: Text(t('Confirmar', 'Confirm')),
                              ),
                            ],
                          ),
                        );
                        if (apply == true) {
                          await cloud.detachGuestDevice();
                          await cloud.api.auth.verifyOTP(
                            email: emailValue,
                            token: code,
                            type: OtpType.recovery,
                          );
                          await cloud.api.auth.updateUser(
                            UserAttributes(password: next),
                          );
                          password.clear();
                          await cloud.refresh();
                        }
                      }),
                      child: Text(
                        t('Recuperar palavra-passe', 'Reset password'),
                      ),
                    ),
                  ],
                ),
              ] else ...[
                Text(cloud.user!.email ?? ''),
                Text(
                  !cloud.syncing
                      ? t('Dados locais separados', 'Local data kept separate')
                      : cloud.pending
                      ? t('Alterações pendentes', 'Changes pending')
                      : t('Sincronização ativa', 'Sync on'),
                ),
                option(
                  t('Sincronizar agora', 'Sync now'),
                  Icons.sync,
                  widget.sync,
                ),
                option(
                  t('Alterar palavra-passe', 'Change password'),
                  Icons.key,
                  () async {
                    password.clear();
                    final ok = await showDialog<bool>(
                      context: context,
                      builder: (d) => AlertDialog(
                        title: Text(t('Nova palavra-passe', 'New password')),
                        content: TextField(
                          controller: password,
                          obscureText: true,
                        ),
                        actions: [
                          FilledButton(
                            onPressed: () => Navigator.pop(d, true),
                            child: Text(t('Guardar', 'Save')),
                          ),
                        ],
                      ),
                    );
                    if (ok == true) {
                      await cloud.api.auth.updateUser(
                        UserAttributes(password: password.text),
                      );
                    }
                    password.clear();
                  },
                ),
                option(t('Sair', 'Sign out'), Icons.logout, () async {
                  if (cloud.pending) await widget.sync();
                  await cloud.disconnect();
                  await widget.reload();
                }),
                option(
                  t('Eliminar conta', 'Delete account'),
                  Icons.person_remove_outlined,
                  () async {
                    if (await confirmAction(
                      context,
                      t('Eliminar conta e dados?', 'Delete account and data?'),
                      t(
                        'A coleção sincronizada e os alertas serão apagados. Exporta antes de continuar.',
                        'Your synced collection and alerts will be erased. Export first.',
                      ),
                    )) {
                      await cloud.disconnect(delete: true);
                      await widget.reload();
                    }
                  },
                ),
              ],
              if (cloud != null && cloud.enabled && Cloud.pricing)
                option(
                  t('Preços e alertas', 'Prices and alerts'),
                  Icons.notifications_none,
                  () async => openPrices(context, cloud, widget.catalogue),
                ),
              section(t('Os teus dados', 'Your data')),
              option(
                t('Guardar cópia JSON', 'Save JSON backup'),
                Icons.file_download_outlined,
                () => export(false),
              ),
              option(
                t('Restaurar cópia JSON', 'Restore JSON backup'),
                Icons.restore,
                import,
              ),
              option(
                t('Exportar CSV', 'Export CSV'),
                Icons.table_rows_outlined,
                () => export(true),
              ),
              if (cloud?.syncing != true)
                option(
                  t('Apagar coleção local', 'Clear local collection'),
                  Icons.delete_outline,
                  () async {
                    if (await confirmAction(
                      context,
                      t(
                        'Apagar deste dispositivo?',
                        'Delete from this device?',
                      ),
                      t(
                        'Inclui desejos e histórico. Guarda uma cópia primeiro.',
                        'Includes wishlist and history. Make a backup first.',
                      ),
                    )) {
                      if (cloud != null) {
                        await cloud.local.clear('guest');
                        await widget.reload();
                      } else {
                        await widget.save([]);
                      }
                    }
                  },
                ),
              section(t('Sobre', 'About')),
              option(
                t('Ver coleção de exemplo', 'View example collection'),
                Icons.visibility_outlined,
                () async {
                  final title = t('Exemplos', 'Examples');
                  final samples = [
                    for (final entry in exampleEntries)
                      entry.resolve(widget.catalogue.byId[entry.catalogId]),
                  ];
                  await Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (c) => Scaffold(
                        appBar: AppBar(title: Text(title)),
                        body: SafeArea(
                          child: ListView(
                            padding: const EdgeInsets.all(20),
                            children: [
                              Text(
                                t(
                                  'Só para explorar. Estes perfumes ficam de fora da tua coleção e do diário.',
                                  'For browsing only. These fragrances stay out of your collection and diary.',
                                ),
                              ),
                              for (var i = 0; i < samples.length; i += 2)
                                Padding(
                                  padding: const EdgeInsets.only(top: 24),
                                  child: ShelfStage(
                                    entries: samples.skip(i).take(2).toList(),
                                    row: i ~/ 2,
                                    selected: null,
                                    onOpen: (e) => Navigator.push(
                                      c,
                                      MaterialPageRoute<void>(
                                        builder: (_) => BottleDetail(
                                          returnLabel: title,
                                          heroTag: e.id,
                                          entry: e,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              ...links(context),
              const SizedBox(height: 22),
            ],
          ),
        ),
      ),
    );
  }
}
