import 'package:flutter/material.dart';
import 'package:moonlight/core/config/support_phone.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/failure_messages.dart';
import '../../../core/format/phone_format.dart';
import '../../../core/network/failure.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/l10n/locale_controller.dart';

import 'package:url_launcher/url_launcher.dart';

import '../../../core/config/brand.g.dart';
import '../../../core/network/paged.dart';
import '../../appointments/data/appointments_repository.dart';
import '../../appointments/domain/appointment.dart';
import '../../auth/domain/app_user.dart';
import '../../auth/presentation/auth_controller.dart';
import '../../clinic_config/presentation/features_controller.dart';
import '../../family/domain/family_member.dart';
import '../../records/presentation/records_screen.dart';
import '../../waiting_list/presentation/waiting_list_providers.dart';
import '../data/places_repository.dart';
import '../data/profile_repository.dart';
import '../domain/place.dart';
import 'language_switcher.dart';

/// Name, language and logout (or a sign-in prompt for guests).
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    final user = ref.watch(authControllerProvider).value;
    final language = ref.watch(localeProvider).languageCode;
    final features = ref.watch(featuresProvider);
    final englishEnabled = features.englishLanguage;
    // The medical file and the waiting list belong to the clinic the patient
    // goes to, and a clinic override is invisible in the deployment switches.
    // Each entry therefore follows its endpoint: it is offered when the call
    // answers, and left out when the API refuses the feature.
    final recordsOn = user != null && ref.watch(recordsProvider(null)).hasValue;
    final waitingOn = user != null && ref.watch(waitingListProvider).hasValue;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.settingsTitle)),
      body: ListView(
        padding: const EdgeInsetsDirectional.all(16),
        children: [
          Text(l10n.accountSection, style: theme.textTheme.titleSmall),
          const SizedBox(height: 8),
          if (user == null)
            Card(
              child: Padding(
                padding: const EdgeInsetsDirectional.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(l10n.guestSettingsPrompt),
                    const SizedBox(height: 12),
                    FilledButton(
                      key: const Key('settingsSignIn'),
                      onPressed: () => context.push('/login?from=/settings'),
                      child: Text(l10n.signIn),
                    ),
                  ],
                ),
              ),
            )
          else
            _AccountCard(user: user),
          if (user != null &&
              (features.familyAccounts || waitingOn || recordsOn)) ...[
            const SizedBox(height: 24),
            Text(l10n.sectionMyHealth, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  if (features.familyAccounts)
                    _NavTile(
                      key: const Key('openFamily'),
                      icon: Icons.family_restroom_outlined,
                      label: l10n.familyTitle,
                      onTap: () => context.push('/family'),
                    ),
                  if (waitingOn)
                    _NavTile(
                      key: const Key('openWaitingList'),
                      icon: Icons.notifications_active_outlined,
                      label: l10n.waitingListTitle,
                      onTap: () => context.push('/waiting-list'),
                    ),
                  if (recordsOn)
                    _NavTile(
                      key: const Key('openRecords'),
                      icon: Icons.folder_shared_outlined,
                      label: l10n.recordsTitle,
                      onTap: () => context.push('/records'),
                    ),
                ],
              ),
            ),
          ],
          if (user != null &&
              (features.whatsappReminders ||
                  features.promotions ||
                  features.recallCampaigns)) ...[
            const SizedBox(height: 24),
            Text(l10n.notificationsSection, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  if (features.whatsappReminders)
                    SwitchListTile(
                      key: const Key('whatsappOptIn'),
                      secondary: const Icon(Icons.chat_outlined),
                      title: Text(l10n.whatsappReminders),
                      subtitle: Text(l10n.whatsappRemindersHint),
                      value: user.whatsAppOptIn,
                      onChanged: (value) =>
                          _setOptIn(context, ref, whatsApp: value),
                    ),
                  if (features.promotions || features.recallCampaigns)
                    SwitchListTile(
                      key: const Key('marketingOptIn'),
                      secondary: const Icon(Icons.local_offer_outlined),
                      title: Text(l10n.marketingOptIn),
                      subtitle: Text(l10n.marketingOptInHint),
                      value: user.marketingOptIn,
                      onChanged: (value) =>
                          _setOptIn(context, ref, marketing: value),
                    ),
                ],
              ),
            ),
          ],
          if (englishEnabled) ...[
            const SizedBox(height: 24),
            Text(l10n.languageSection, style: theme.textTheme.titleSmall),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              key: const Key('languageSelector'),
              segments: [
                ButtonSegment(value: 'ar', label: Text(l10n.arabic)),
                ButtonSegment(value: 'en', label: Text(l10n.english)),
              ],
              selected: {language},
              onSelectionChanged: (selection) =>
                  changeLanguage(ref, selection.first),
            ),
          ],
          const SizedBox(height: 24),
          // F9.2: the patient's saved doctors. The list is the account's own, so
          // it shows for every signed-in patient whatever a clinic's switch says
          // (B17); a guest has no list to open.
          if (user != null)
            Card(
              child: ListTile(
                key: const Key('openFavorites'),
                leading: const Icon(Icons.favorite_border),
                title: Text(l10n.favoritesTitle),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => context.push('/favorites'),
              ),
            ),
          if (hasSupportPhone)
            Card(
              child: ListTile(
                key: const Key('openSupport'),
                leading: const Icon(Icons.support_agent_outlined),
                title: Text(l10n.supportTitle),
                // Grouped and isolated the way the account row's number is, so the row reads
                // right to left like every other row instead of the number running to the far edge.
                subtitle: Text(isolateLtr(supportPhoneDisplay)),
                onTap: () =>
                    launchUrl(Uri(scheme: 'tel', path: Brand.supportPhone)),
              ),
            ),
        ],
      ),
      // The account actions are pinned below the list instead of sitting at the
      // end of it. On a phone the list is taller than the screen, and in English
      // "Delete account" fell past the last line the page showed: a patient who
      // never scrolled never saw it, and on the web build the page looked like it
      // had nothing left to scroll. Pinned, both rows are on screen in either
      // language at phone and desktop widths.
      bottomNavigationBar: user == null
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 16, 8),
                child: Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 16,
                  children: [
                    TextButton.icon(
                      key: const Key('logout'),
                      style: TextButton.styleFrom(
                        foregroundColor: theme.colorScheme.error,
                      ),
                      onPressed: () => _logout(context, ref),
                      icon: const Icon(Icons.logout),
                      label: Text(l10n.logout),
                    ),
                    if (user.isPatient) const _DeleteAccountButton(),
                  ],
                ),
              ),
            ),
    );
  }

  Future<void> _setOptIn(
    BuildContext context,
    WidgetRef ref, {
    bool? whatsApp,
    bool? marketing,
  }) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final result = await ref
        .read(profileRepositoryProvider)
        .updateMe(whatsAppOptIn: whatsApp, marketingOptIn: marketing);
    result.fold(
      (failure) => messenger.showSnackBar(
        SnackBar(content: Text(l10n.failureMessage(failure))),
      ),
      (updated) =>
          ref.read(authControllerProvider.notifier).userUpdated(updated),
    );
  }

  Future<void> _logout(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.logoutConfirmTitle),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            key: const Key('confirmLogout'),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.logout),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await ref.read(authControllerProvider.notifier).logout();
    messenger.showSnackBar(SnackBar(content: Text(l10n.loggedOut)));
  }
}

class _DeleteAccountButton extends ConsumerStatefulWidget {
  const _DeleteAccountButton();

  @override
  ConsumerState<_DeleteAccountButton> createState() =>
      _DeleteAccountButtonState();
}

class _DeleteAccountButtonState extends ConsumerState<_DeleteAccountButton> {
  bool _busy = false;

  /// Long enough to read a sentence that tells the patient to contact support.
  static const _refusalLife = Duration(seconds: 10);

  static const _doneLife = Duration(seconds: 4);

  /// How many pages of past visits the warning looks through. One page is 20
  /// visits; a note on any of them is what the server refuses on.
  static const _noteScanPages = 3;

  /// A past visit with a note or a cancellation reason on it blocks a
  /// self-delete on the server (`ACCOUNT_DELETE_REQUIRES_SUPPORT`); the website
  /// counts both, so the app asks about both. Asking first turns a surprise
  /// error after the confirm step into an explanation before it. When the list
  /// cannot be read, this says nothing and the server's answer carries it.
  Future<bool> _pastVisitBlocksSelfDelete() async {
    for (var page = 1; page <= _noteScanPages; page++) {
      final data = await _pastPage(page);
      if (data == null) return false;
      final blocks = data.items.any(
        (a) =>
            (a.patientNote ?? '').trim().isNotEmpty ||
            (a.cancelReason ?? '').trim().isNotEmpty,
      );
      if (blocks) return true;
      if (data.items.isEmpty ||
          page * AppointmentsRepository.pageSize >= data.totalCount) {
        return false;
      }
    }
    return false;
  }

  Future<Paged<Appointment>?> _pastPage(int page) async {
    try {
      final result = await ref
          .read(appointmentsRepositoryProvider)
          .list(AppointmentScope.past, page: page);
      return result.fold<Paged<Appointment>?>((_) => null, (data) => data);
    } catch (_) {
      return null;
    }
  }

  /// Tells the patient the account cannot be deleted now, before any confirm
  /// step, and offers the support number instead of a delete button.
  Future<void> _explainBlocked() async {
    final l10n = AppLocalizations.of(context);
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        key: const Key('deleteAccountBlocked'),
        title: Text(l10n.deleteAccountBlockedTitle),
        content: Text(
          hasSupportPhone
              // One left-to-right run inside the Arabic sentence, the same way
              // the OTP screen prints the number.
              ? l10n.deleteAccountBlockedBodyPhone(
                  '\u2066$supportPhoneDisplay\u2069',
                )
              : l10n.deleteAccountBlockedBody,
        ),
        actions: [
          if (hasSupportPhone)
            TextButton(
              key: const Key('blockedDeleteCallSupport'),
              onPressed: () =>
                  launchUrl(Uri(scheme: 'tel', path: Brand.supportPhone)),
              child: Text(l10n.callSupport),
            ),
          TextButton(
            key: const Key('closeBlockedDelete'),
            onPressed: () => Navigator.of(context).pop(),
            child: Text(l10n.closeDialog),
          ),
        ],
      ),
    );
  }

  Future<void> _delete() async {
    setState(() => _busy = true);
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final controller = ref.read(authControllerProvider.notifier);
    if (await _pastVisitBlocksSelfDelete()) {
      if (mounted) await _explainBlocked();
      if (mounted) setState(() => _busy = false);
      return;
    }
    if (!mounted) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(l10n.deleteAccountTitle),
        content: Text(l10n.deleteAccountBody),
        actions: [
          TextButton(
            key: const Key('cancelDeleteAccount'),
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            key: const Key('confirmDeleteAccount'),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(context).colorScheme.error,
            ),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.deleteAccount),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed == true) {
      final result = await controller.deleteAccount();
      if (messenger.mounted) {
        final failure = result.fold<Failure?>(
          (failure) => failure,
          (_) => null,
        );
        messenger.showSnackBar(
          failure == null
              ? SnackBar(
                  content: Text(l10n.accountDeleted),
                  duration: _doneLife,
                  showCloseIcon: true,
                )
              : _refusal(failure, l10n),
        );
      }
    }
    if (mounted) setState(() => _busy = false);
  }

  /// A refusal that asks for support stays up long enough to read the number,
  /// and dials it when the clinic has a real one; every other refusal keeps the
  /// ordinary short message.
  SnackBar _refusal(Failure failure, AppLocalizations l10n) {
    final needsSupport = failure.code == 'ACCOUNT_DELETE_REQUIRES_SUPPORT';
    return SnackBar(
      content: Text(l10n.failureMessage(failure)),
      duration: _refusalLife,
      showCloseIcon: true,
      action: needsSupport && hasSupportPhone
          ? SnackBarAction(
              label: l10n.callSupport,
              onPressed: () =>
                  launchUrl(Uri(scheme: 'tel', path: Brand.supportPhone)),
            )
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return TextButton.icon(
      key: const Key('deleteAccount'),
      style: TextButton.styleFrom(
        foregroundColor: Theme.of(context).colorScheme.error,
      ),
      onPressed: _busy ? null : _delete,
      icon: const Icon(Icons.delete_outline),
      label: Text(l10n.deleteAccount),
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    super.key,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    leading: Icon(icon),
    title: Text(label),
    trailing: Icon(
      Icons.chevron_right,
      textDirection: Directionality.of(context),
    ),
    onTap: onTap,
  );
}

class _AccountCard extends ConsumerWidget {
  const _AccountCard({required this.user});

  final AppUser user;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    return Card(
      child: Column(
        children: [
          ListTile(
            leading: const Icon(Icons.person_outline),
            title: Text(user.fullName ?? ''),
            subtitle: Text(l10n.fullNameLabel),
            trailing: IconButton(
              key: const Key('editName'),
              tooltip: l10n.editName,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => _editName(context, ref),
            ),
          ),
          const Divider(height: 1),
          ListTile(
            key: const Key('areaTile'),
            leading: const Icon(Icons.place_outlined),
            title: Text(_areaLabel(context, ref)),
            subtitle: Text(l10n.areaLabel),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => _editArea(context, ref),
          ),
          const Divider(height: 1),
          ListTile(
            key: const Key('accountPhone'),
            leading: const Icon(Icons.phone_outlined),
            // Grouped the Egyptian way and isolated left-to-right, so the digits keep their order
            // in an Arabic row. The row itself stays where every other row of the card sits
            // instead of the number flying to the opposite edge.
            title: Text(isolateLtr(formatEgyptPhone(user.phone))),
            subtitle: Text(l10n.phoneLabel),
          ),
        ],
      ),
    );
  }

  /// The patient's own place, named in the language they are reading; unset until they pick one.
  String _areaLabel(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final english = Localizations.localeOf(context).languageCode == 'en';
    final places =
        ref.watch(placesProvider).value ?? const <PlaceGovernorate>[];
    final governorate = places
        .where((one) => one.id == user.governorateId)
        .firstOrNull;
    if (governorate == null) return l10n.areaNotSet;
    final city = governorate.cities
        .where((one) => one.id == user.cityId)
        .firstOrNull;
    return city == null
        ? governorate.label(english: english)
        : '${city.label(english: english)} · ${governorate.label(english: english)}';
  }

  Future<void> _editArea(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final picked = await showDialog<({String? governorateId, String? cityId})>(
      context: context,
      builder: (context) =>
          _AreaDialog(governorateId: user.governorateId, cityId: user.cityId),
    );
    if (picked == null) return;
    // Both or neither: an empty pair takes the place back off, which is what a patient who moved
    // wants, and it is the same call the site makes.
    final result = await ref
        .read(profileRepositoryProvider)
        .updateMe(
          governorateId: picked.governorateId,
          cityId: picked.cityId,
          clearPlace: picked.governorateId == null,
        );
    result.fold(
      (failure) => messenger.showSnackBar(
        SnackBar(content: Text(l10n.failureMessage(failure))),
      ),
      (updated) {
        ref.read(authControllerProvider.notifier).userUpdated(updated);
        messenger.showSnackBar(SnackBar(content: Text(l10n.areaSaved)));
      },
    );
  }

  Future<void> _editName(BuildContext context, WidgetRef ref) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final name = await showDialog<String>(
      context: context,
      builder: (context) => _NameDialog(initial: user.fullName ?? ''),
    );
    if (name == null || name == user.fullName) return;
    final result = await ref
        .read(profileRepositoryProvider)
        .updateMe(fullName: name);
    result.fold(
      (failure) => messenger.showSnackBar(
        SnackBar(content: Text(l10n.failureMessage(failure))),
      ),
      (updated) =>
          ref.read(authControllerProvider.notifier).userUpdated(updated),
    );
  }
}

class _NameDialog extends StatefulWidget {
  const _NameDialog({required this.initial});

  final String initial;

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final TextEditingController _controller;

  /// The same message the name field on the profile step shows: a name the
  /// server will refuse is refused here, where the field can say why.
  String? _error;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(l10n.editName),
      content: TextField(
        key: const Key('editNameField'),
        controller: _controller,
        autofocus: true,
        decoration: InputDecoration(
          labelText: l10n.fullNameLabel,
          errorText: _error,
        ),
        onChanged: (_) {
          if (_error != null) setState(() => _error = null);
        },
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        TextButton(
          key: const Key('saveEditedName'),
          onPressed: () {
            final name = _controller.text.trim();
            if (name.length < 2) {
              setState(() => _error = l10n.nameRequired);
              return;
            }
            // A number is not a name here either: the family member form
            // already refuses "12345", and this name is the one the clinic
            // and the booking confirm screen show.
            if (nameIsOnlyDigits(name)) {
              setState(() => _error = l10n.familyNameNotANumber);
              return;
            }
            Navigator.of(context).pop(name);
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}

/// Governorate, then a city or markaz inside it, from the platform's list. Saving with nothing
/// picked takes the place back off, so a patient who moved is not stuck in the old town.
class _AreaDialog extends ConsumerStatefulWidget {
  const _AreaDialog({this.governorateId, this.cityId});

  final String? governorateId;
  final String? cityId;

  @override
  ConsumerState<_AreaDialog> createState() => _AreaDialogState();
}

class _AreaDialogState extends ConsumerState<_AreaDialog> {
  late String? _governorateId = widget.governorateId;
  late String? _cityId = widget.cityId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final english = Localizations.localeOf(context).languageCode == 'en';
    final places = ref.watch(placesProvider);
    final governorates = places.value ?? const <PlaceGovernorate>[];
    final cities = governorates
        .where((one) => one.id == _governorateId)
        .expand((one) => one.cities)
        .toList();

    return AlertDialog(
      title: Text(l10n.areaLabel),
      content: places.when(
        loading: () => const SizedBox(
          height: 64,
          child: Center(child: CircularProgressIndicator()),
        ),
        error: (_, _) => Text(l10n.areaHint),
        data: (_) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(l10n.areaHint),
            const SizedBox(height: 16),
            DropdownButtonFormField<String?>(
              key: const Key('areaGovernorate'),
              initialValue: _governorateId,
              decoration: InputDecoration(labelText: l10n.governorateLabel),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(l10n.areaNotSet),
                ),
                for (final governorate in governorates)
                  DropdownMenuItem<String?>(
                    value: governorate.id,
                    child: Text(governorate.label(english: english)),
                  ),
              ],
              // A different governorate drops a city that does not belong to it.
              onChanged: (value) => setState(() {
                _governorateId = value;
                _cityId = null;
              }),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String?>(
              key: const Key('areaCity'),
              initialValue: _cityId,
              decoration: InputDecoration(labelText: l10n.cityOrMarkazLabel),
              items: [
                DropdownMenuItem<String?>(
                  value: null,
                  child: Text(l10n.areaNotSet),
                ),
                for (final city in cities)
                  DropdownMenuItem<String?>(
                    value: city.id,
                    child: Text(city.label(english: english)),
                  ),
              ],
              onChanged: _governorateId == null
                  ? null
                  : (value) => setState(() => _cityId = value),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: const Key('areaSave'),
          onPressed: () {
            final governorateId = _governorateId;
            Navigator.of(context).pop((
              governorateId: governorateId,
              cityId: governorateId == null ? null : _cityId,
            ));
          },
          child: Text(l10n.save),
        ),
      ],
    );
  }
}
