import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/l10n/failure_messages.dart';
import '../../../core/links/clinic_links.dart';
import '../../../core/links/url_opener.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/theme/app_tokens.dart';
import '../../auth/domain/phone_number.dart';
import '../../profile/data/places_repository.dart';
import '../../profile/domain/place.dart';
import '../../search/domain/specialty.dart';
import '../../search/presentation/search_providers.dart';
import '../data/clinic_signup_repository.dart';
import '../domain/clinic_signup_request.dart';

/// «سجّل عيادتك»: a doctor sends the platform a request to open a clinic.
///
/// Nothing is created here. The platform reviews the request and calls the
/// number, so the screen promises a call and never a clinic, and it says the
/// same thing whatever the number is: a number that already has an account is
/// not announced, and no account is created either way.
class ClinicSignupScreen extends ConsumerStatefulWidget {
  const ClinicSignupScreen({super.key});

  @override
  ConsumerState<ClinicSignupScreen> createState() => _ClinicSignupScreenState();
}

class _ClinicSignupScreenState extends ConsumerState<ClinicSignupScreen> {
  final _doctorName = TextEditingController();
  final _phone = TextEditingController();
  final _clinicName = TextEditingController();
  final _syndicateNumber = TextEditingController();
  final _note = TextEditingController();

  Specialty? _specialty;
  PlaceGovernorate? _governorate;
  PlaceCity? _city;

  bool _sending = false;
  bool _sent = false;
  String? _error;

  @override
  void dispose() {
    _doctorName.dispose();
    _phone.dispose();
    _clinicName.dispose();
    _syndicateNumber.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<T?> _choose<T>({
    required String title,
    required List<T> items,
    required String Function(T item) labelOf,
  }) {
    return showModalBottomSheet<T>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) => SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.7,
          ),
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.screen,
                  vertical: AppSpacing.sm,
                ),
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final item in items)
                ListTile(
                  title: Text(labelOf(item)),
                  onTap: () => Navigator.of(context).pop(item),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// The lists are public and the home screen already asked for them, so a tap
  /// normally opens the choices straight away; when they have not arrived yet
  /// the tap asks again and the next one opens them.
  Future<void> _pickSpecialty() async {
    final l10n = AppLocalizations.of(context);
    final items = ref.read(specialtiesProvider).value ?? const <Specialty>[];
    if (items.isEmpty) {
      ref.invalidate(specialtiesProvider);
      return;
    }
    final picked = await _choose<Specialty>(
      title: l10n.clinicSignupChooseSpecialty,
      items: items,
      labelOf: (item) => item.name,
    );
    if (picked == null || !mounted) return;
    setState(() => _specialty = picked);
  }

  Future<void> _pickGovernorate() async {
    final l10n = AppLocalizations.of(context);
    final english = Localizations.localeOf(context).languageCode == 'en';
    final items = ref.read(placesProvider).value ?? const <PlaceGovernorate>[];
    if (items.isEmpty) {
      ref.invalidate(placesProvider);
      return;
    }
    final picked = await _choose<PlaceGovernorate>(
      title: l10n.clinicSignupChooseGovernorate,
      items: items,
      labelOf: (item) => item.label(english: english),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _governorate = picked;
      _city = null;
    });
  }

  Future<void> _pickCity() async {
    final l10n = AppLocalizations.of(context);
    final english = Localizations.localeOf(context).languageCode == 'en';
    final cities = _governorate?.cities ?? const <PlaceCity>[];
    if (cities.isEmpty) return;
    final picked = await _choose<PlaceCity>(
      title: l10n.clinicSignupChooseCity,
      items: cities,
      labelOf: (item) => item.label(english: english),
    );
    if (picked == null || !mounted) return;
    setState(() => _city = picked);
  }

  Future<void> _submit() async {
    final l10n = AppLocalizations.of(context);
    final doctorName = _doctorName.text.trim();
    final clinicName = _clinicName.text.trim();
    final phone = PhoneNumber.normalize(_phone.text);
    final syndicate = PhoneNumber.toAsciiDigits(_syndicateNumber.text.trim());
    setState(() => _error = null);
    if (doctorName.length < 2) {
      setState(() => _error = l10n.nameRequired);
      return;
    }
    if (phone == null) {
      setState(() => _error = l10n.phoneInvalid);
      return;
    }
    if (_specialty == null) {
      setState(() => _error = l10n.clinicSignupSpecialtyRequired);
      return;
    }
    if (clinicName.length < 2) {
      setState(() => _error = l10n.clinicSignupClinicNameRequired);
      return;
    }
    if (_governorate == null || _city == null) {
      setState(() => _error = l10n.clinicSignupPlaceRequired);
      return;
    }
    if (!RegExp(r'^\d{3,20}$').hasMatch(syndicate)) {
      setState(() => _error = l10n.clinicSignupSyndicateInvalid);
      return;
    }
    setState(() => _sending = true);
    final result = await ref
        .read(clinicSignupRepositoryProvider)
        .send(
          ClinicSignupRequest(
            doctorName: doctorName,
            phone: phone,
            specialtyId: _specialty!.id,
            clinicName: clinicName,
            governorateId: _governorate!.id,
            cityId: _city!.id,
            syndicateNumber: syndicate,
            note: _note.text,
          ),
        );
    if (!mounted) return;
    result.fold(
      (failure) => setState(() {
        _sending = false;
        _error = l10n.failureMessage(failure);
      }),
      (_) => setState(() {
        _sending = false;
        _sent = true;
      }),
    );
  }

  /// The consent line's link: the website's own privacy page, in the reader's
  /// language, so the form and the site say the same thing. Null while the
  /// deployment still carries the template domain, and then no link is shown.
  Uri? get _privacyUri => privacyPageUri(
    languageCode: Localizations.localeOf(context).languageCode,
  );

  Future<void> _openPrivacy() async {
    final uri = _privacyUri;
    if (uri == null) return;
    await ref.read(urlOpenerProvider)(uri);
  }

  void _close() {
    if (context.canPop()) {
      context.pop();
    } else {
      context.go('/');
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    // Both lists are public and small; watching them here means the pickers
    // open with their choices already in hand.
    ref.watch(specialtiesProvider);
    ref.watch(placesProvider);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.clinicSignupTitle)),
      body: SafeArea(child: _sent ? _success(l10n) : _form(l10n)),
    );
  }

  Widget _success(AppLocalizations l10n) {
    final theme = Theme.of(context);
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.all(AppSpacing.screen),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.check_circle_outline,
              size: 56,
              color: AppColors.primary,
            ),
            const SizedBox(height: AppSpacing.lg),
            Text(
              l10n.clinicSignupSuccess,
              key: const Key('clinicSignupSuccess'),
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium,
            ),
            const SizedBox(height: AppSpacing.xl),
            FilledButton(
              key: const Key('clinicSignupDone'),
              onPressed: _close,
              child: Text(l10n.clinicSignupDone),
            ),
          ],
        ),
      ),
    );
  }

  Widget _form(AppLocalizations l10n) {
    final english = Localizations.localeOf(context).languageCode == 'en';
    return ListView(
      key: const Key('signupForm'),
      padding: const EdgeInsetsDirectional.all(AppSpacing.screen),
      children: [
        Text(
          l10n.clinicSignupIntro,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        TextField(
          key: const Key('signupDoctorName'),
          controller: _doctorName,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.clinicSignupDoctorName,
            prefixIcon: const Icon(Icons.person_outline),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('signupPhone'),
          controller: _phone,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.phoneLabel,
            hintText: l10n.phoneHint,
            prefixIcon: const Icon(Icons.phone_outlined),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _ChoiceField(
          key: const Key('signupSpecialty'),
          icon: Icons.health_and_safety_outlined,
          label: l10n.clinicSignupSpecialty,
          value: _specialty?.name ?? l10n.clinicSignupChooseSpecialty,
          onTap: _pickSpecialty,
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('signupClinicName'),
          controller: _clinicName,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.clinicSignupClinicName,
            prefixIcon: const Icon(Icons.storefront_outlined),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        _ChoiceField(
          key: const Key('signupGovernorate'),
          icon: Icons.place_outlined,
          label: l10n.clinicSignupGovernorate,
          value:
              _governorate?.label(english: english) ??
              l10n.clinicSignupChooseGovernorate,
          onTap: _pickGovernorate,
        ),
        const SizedBox(height: AppSpacing.md),
        _ChoiceField(
          key: const Key('signupCity'),
          icon: Icons.location_city_outlined,
          label: l10n.clinicSignupCity,
          value: _city?.label(english: english) ?? l10n.clinicSignupChooseCity,
          onTap: _pickCity,
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('signupSyndicateNumber'),
          controller: _syndicateNumber,
          keyboardType: TextInputType.number,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            labelText: l10n.clinicSignupSyndicateNumber,
            prefixIcon: const Icon(Icons.badge_outlined),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        TextField(
          key: const Key('signupNote'),
          controller: _note,
          maxLines: 2,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(labelText: l10n.clinicSignupNote),
        ),
        if (_error != null) ...[
          const SizedBox(height: AppSpacing.md),
          Text(
            _error!,
            key: const Key('signupError'),
            style: Theme.of(context).textTheme.bodyMedium
                ?.copyWith(color: AppColors.danger),
          ),
        ],
        const SizedBox(height: AppSpacing.lg),
        // The form collects personal data, so the consent sits next to the
        // button that sends it.
        ClinicSignupConsent(
          privacyUri: _privacyUri,
          onOpenPrivacy: _openPrivacy,
        ),
        const SizedBox(height: AppSpacing.md),
        FilledButton(
          key: const Key('signupSubmit'),
          onPressed: _sending ? null : _submit,
          child: _sending
              ? const SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : Text(l10n.clinicSignupSubmit),
        ),
      ],
    );
  }
}

/// One field that opens a list of choices: the label above, the choice (or the
/// prompt) and a chevron.
class _ChoiceField extends StatelessWidget {
  const _ChoiceField({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.md),
      onTap: onTap,
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: label,
          prefixIcon: Icon(icon),
          suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
        ),
        child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
      ),
    );
  }
}

/// The consent line under the form: the sentence always, the link to the
/// privacy page only when the deployment has a real website domain. A consent
/// that points at a page which does not exist is worse than no link at all.
class ClinicSignupConsent extends StatelessWidget {
  const ClinicSignupConsent({
    super.key,
    required this.privacyUri,
    required this.onOpenPrivacy,
  });

  final Uri? privacyUri;
  final VoidCallback onOpenPrivacy;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          l10n.clinicSignupConsent,
          key: const Key('signupConsent'),
          style: theme.textTheme.bodySmall,
        ),
        if (privacyUri != null)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton(
              key: const Key('signupPrivacyLink'),
              onPressed: onOpenPrivacy,
              child: Text(l10n.clinicSignupPrivacy),
            ),
          ),
      ],
    );
  }
}
