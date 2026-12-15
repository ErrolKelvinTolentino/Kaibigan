import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/constants/app_colors.dart';
import '../../core/constants/app_typography.dart';
import '../../core/utils/language_helper.dart';
import '../settings/user_provider.dart';
import 'support_contacts.dart';

/// Opens the phone's dialer for [number]. When the device can't place calls
/// (web, desktop, a tablet), copies the number and says so, so a tap never
/// silently does nothing.
Future<void> dialSupportNumber(
  BuildContext context, {
  required String dial,
  required String display,
}) async {
  final language = context.read<UserProvider?>()?.language ?? 'english';
  final messenger = ScaffoldMessenger.maybeOf(context);
  var opened = false;
  try {
    opened = await launchUrl(Uri(scheme: 'tel', path: dial));
  } catch (_) {
    opened = false;
  }
  if (opened) return;
  await Clipboard.setData(ClipboardData(text: display));
  messenger?.showSnackBar(
    SnackBar(
      content: Text(
        LanguageHelper.pick(
          language,
          english: "Couldn't open the dialer. $display is copied, so you can "
              'call it from your phone.',
          filipino: 'Hindi mabuksan ang dialer. Nakopya na ang $display para '
              'matawagan mo sa phone mo.',
          taglish: "Hindi ma-open ang dialer. Copied na ang $display, so you "
              'can call it from your phone.',
        ),
      ),
      behavior: SnackBarBehavior.floating,
    ),
  );
}

class AkbaySafetySheet extends StatefulWidget {
  const AkbaySafetySheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const AkbaySafetySheet(),
    );
  }

  @override
  State<AkbaySafetySheet> createState() => _AkbaySafetySheetState();
}

class _AkbaySafetySheetState extends State<AkbaySafetySheet> {
  TrustedContact? _contact;
  bool _loaded = false;

  @override
  void initState() {
    super.initState();
    TrustedContactStore.load().then((contact) {
      if (!mounted) return;
      setState(() {
        _contact = contact;
        _loaded = true;
      });
    });
  }

  String _language = 'english';

  String _copy(String english, String filipino, [String? taglish]) =>
      LanguageHelper.pick(_language,
          english: english, filipino: filipino, taglish: taglish);

  Future<void> _editContact() async {
    final updated = await showDialog<_ContactEditResult>(
      context: context,
      builder: (_) => _TrustedContactDialog(initial: _contact),
    );
    if (updated == null || !mounted) return;
    if (updated.remove) {
      await TrustedContactStore.clear();
      if (mounted) setState(() => _contact = null);
      return;
    }
    final contact = updated.contact;
    if (contact == null) return;
    final saved = await TrustedContactStore.save(contact);
    if (saved && mounted) setState(() => _contact = contact);
  }

  @override
  Widget build(BuildContext context) {
    _language = context.watch<UserProvider?>()?.language ?? 'english';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final secondary =
        isDark ? AppColors.textSecondaryDark : AppColors.textSecondaryLight;

    return Container(
      key: const ValueKey('akbay-safety-sheet'),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCard : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      padding: EdgeInsets.only(
        top: 14,
        left: 22,
        right: 22,
        bottom: MediaQuery.viewInsetsOf(context).bottom + 24,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.softRose.withValues(alpha: 0.16),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.favorite_rounded,
                      color: AppColors.softRose, size: 26),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          'Akbay Safety Net',
                          style:
                              AppTypography.titleLarge(context, isDark: isDark),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _copy(
                          "You don't have to carry this alone.",
                          'Hindi mo kailangang pasanin ito nang mag-isa.',
                          'Hindi mo kailangang i-carry ito nang mag-isa.',
                        ),
                        style: TextStyle(fontSize: 13, color: secondary),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              _copy(
                'Free, confidential help is available 24/7. Tap a number to call.',
                'May libre at kumpidensyal na tulong 24/7. I-tap ang numero para tumawag.',
                'May free at confidential na help 24/7. I-tap ang number para tumawag.',
              ),
              style: TextStyle(fontSize: 13.5, height: 1.4, color: secondary),
            ),
            const SizedBox(height: 14),
            for (final hotline in SupportHotlines.all) ...[
              _HotlineCard(hotline: hotline, isDark: isDark, copy: _copy),
              const SizedBox(height: 10),
            ],
            const SizedBox(height: 10),
            Text(
              _copy('Someone you trust', 'Taong pinagkakatiwalaan mo',
                  'Someone na pinagkakatiwalaan mo'),
              style: AppTypography.titleSmall(context, isDark: isDark),
            ),
            const SizedBox(height: 8),
            if (_loaded)
              _TrustedContactCard(
                contact: _contact,
                isDark: isDark,
                copy: _copy,
                onEdit: _editContact,
              ),
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(_copy('Close', 'Isara')),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

typedef _Copy = String Function(String english, String filipino,
    [String? taglish]);

class _HotlineCard extends StatelessWidget {
  const _HotlineCard({
    required this.hotline,
    required this.isDark,
    required this.copy,
  });

  final Hotline hotline;
  final bool isDark;
  final _Copy copy;

  @override
  Widget build(BuildContext context) {
    final isEmergency = hotline.id == SupportHotlines.emergency.id;
    final accent = isEmergency ? AppColors.roseStrong : AppColors.sageGreen;
    return Container(
      key: ValueKey('hotline-${hotline.id}'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkCardBorder : const Color(0xFFF6F4ED),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            copy(hotline.nameEnglish, hotline.nameFilipino),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
          ),
          const SizedBox(height: 2),
          Text(
            copy(hotline.noteEnglish, hotline.noteFilipino),
            style: TextStyle(
              fontSize: 12,
              color: isDark
                  ? AppColors.textSecondaryDark
                  : AppColors.textSecondaryLight,
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final number in hotline.numbers)
                Semantics(
                  button: true,
                  label: copy('Call ${hotline.nameEnglish}, ${number.display}',
                      'Tawagan ang ${hotline.nameFilipino}, ${number.display}'),
                  excludeSemantics: true,
                  child: FilledButton.icon(
                    key: ValueKey('call-${number.dial}'),
                    onPressed: () => dialSupportNumber(
                      context,
                      dial: number.dial,
                      display: number.display,
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: accent,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(48, 44),
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    icon: const Icon(Icons.call_rounded, size: 18),
                    label: Text(
                      number.display,
                      style: const TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrustedContactCard extends StatelessWidget {
  const _TrustedContactCard({
    required this.contact,
    required this.isDark,
    required this.copy,
    required this.onEdit,
  });

  final TrustedContact? contact;
  final bool isDark;
  final _Copy copy;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final saved = contact;
    final border = isDark ? AppColors.darkCardBorder : AppColors.honeyBorder;
    if (saved == null) {
      return OutlinedButton.icon(
        key: const ValueKey('add-trusted-contact'),
        onPressed: onEdit,
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(double.infinity, 52),
          side: BorderSide(color: border),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(copy(
          'Add a trusted person (saved on this phone only)',
          'Magdagdag ng taong pinagkakatiwalaan (sa phone lang na ito)',
          'Add a trusted person (sa phone lang na ito)',
        )),
      );
    }
    return Container(
      key: const ValueKey('trusted-contact-card'),
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(saved.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w800, fontSize: 14)),
                Text(saved.phone, style: const TextStyle(fontSize: 12.5)),
              ],
            ),
          ),
          IconButton(
            key: const ValueKey('edit-trusted-contact'),
            tooltip: copy('Edit', 'I-edit'),
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined),
          ),
          FilledButton.icon(
            key: const ValueKey('call-trusted-contact'),
            onPressed: () => dialSupportNumber(
              context,
              dial: saved.dial,
              display: saved.phone,
            ),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.honeyGold,
              foregroundColor: AppColors.onHoney,
              minimumSize: const Size(48, 44),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.call_rounded, size: 18),
            label: Text(copy('Call', 'Tawagan')),
          ),
        ],
      ),
    );
  }
}

class _ContactEditResult {
  const _ContactEditResult.save(this.contact) : remove = false;
  const _ContactEditResult.remove()
      : contact = null,
        remove = true;

  final TrustedContact? contact;
  final bool remove;
}

class _TrustedContactDialog extends StatefulWidget {
  const _TrustedContactDialog({this.initial});

  final TrustedContact? initial;

  @override
  State<_TrustedContactDialog> createState() => _TrustedContactDialogState();
}

class _TrustedContactDialogState extends State<_TrustedContactDialog> {
  late final TextEditingController _name =
      TextEditingController(text: widget.initial?.name ?? '');
  late final TextEditingController _phone =
      TextEditingController(text: widget.initial?.phone ?? '');
  bool _showError = false;

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final language = context.watch<UserProvider?>()?.language ?? 'english';
    String copy(String english, String filipino, [String? taglish]) =>
        LanguageHelper.pick(language,
            english: english, filipino: filipino, taglish: taglish);
    final candidate = TrustedContact(name: _name.text, phone: _phone.text);

    return AlertDialog(
      title: Text(
          copy('Trusted person', 'Taong pinagkakatiwalaan', 'Trusted person')),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            copy(
              'Saved only on this phone. Kaibigan never contacts them for you.',
              'Sa phone lang na ito naka-save. Hindi sila kokontakin ng Kaibigan para sa iyo.',
              'Sa phone lang na ito naka-save. Hindi sila kokontakin ng Kaibigan for you.',
            ),
            style: const TextStyle(fontSize: 12.5, height: 1.4),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('trusted-contact-name'),
            controller: _name,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(labelText: copy('Name', 'Pangalan')),
            onChanged: (_) => setState(() {}),
          ),
          const SizedBox(height: 8),
          TextField(
            key: const ValueKey('trusted-contact-phone'),
            controller: _phone,
            keyboardType: TextInputType.phone,
            decoration: InputDecoration(
              labelText:
                  copy('Phone number', 'Numero ng telepono', 'Phone number'),
              errorText: _showError && !candidate.isValid
                  ? copy('Add a name and a phone number.',
                      'Lagyan ng pangalan at numero.')
                  : null,
            ),
            onChanged: (_) => setState(() {}),
          ),
        ],
      ),
      actions: [
        if (widget.initial != null)
          TextButton(
            key: const ValueKey('remove-trusted-contact'),
            onPressed: () =>
                Navigator.pop(context, const _ContactEditResult.remove()),
            child: Text(copy('Remove', 'Alisin')),
          ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(copy('Cancel', 'Kanselahin', 'Cancel')),
        ),
        FilledButton(
          key: const ValueKey('save-trusted-contact'),
          onPressed: () {
            if (!candidate.isValid) {
              setState(() => _showError = true);
              return;
            }
            Navigator.pop(context, _ContactEditResult.save(candidate));
          },
          child: Text(copy('Save', 'I-save')),
        ),
      ],
    );
  }
}
