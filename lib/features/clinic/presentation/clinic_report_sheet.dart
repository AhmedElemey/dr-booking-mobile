import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/l10n/failure_messages.dart';
import '../../../core/l10n/generated/app_localizations.dart';
import '../../../core/network/failure.dart';
import '../../../core/theme/app_tokens.dart';
import '../data/clinic_repository.dart';

/// The report reasons, in the API's own order and with the API's own names.
///
/// `other` is the only one that needs the patient's words, so it is the only one that makes the text field required.
const List<({String value, String Function(AppLocalizations l10n) label})>
clinicReportReasons = [
  (
    value: 'WrongClinicDetails',
    label: (l10n) => l10n.reportReasonWrongDetails,
  ),
  (
    value: 'ClinicClosedWhenOpen',
    label: (l10n) => l10n.reportReasonClosedWhenOpen,
  ),
  (value: 'StaffTreatment', label: (l10n) => l10n.reportReasonStaffTreatment),
  (value: 'LongWait', label: (l10n) => l10n.reportReasonLongWait),
  (value: 'PriceDifferent', label: (l10n) => l10n.reportReasonPriceDifferent),
  (
    value: 'CleanlinessOrSafety',
    label: (l10n) => l10n.reportReasonCleanlinessOrSafety,
  ),
  (
    value: 'ConfirmedBookingCancelled',
    label: (l10n) => l10n.reportReasonCancelled,
  ),
  (value: 'Other', label: (l10n) => l10n.reportReasonOther),
];

/// «بلّغ عن العيادة» as a bottom sheet: one reason from the list, and the
/// patient's own words when they pick «حاجة تانية».
///
/// The clinic is never told who reported it, so the sheet promises nothing
/// back: it says the report arrived and closes.
Future<void> showClinicReportSheet(
  BuildContext context,
  WidgetRef ref, {
  required String slug,
}) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  showDragHandle: true,
  builder: (context) => _ClinicReportSheet(slug: slug),
);

class _ClinicReportSheet extends ConsumerStatefulWidget {
  const _ClinicReportSheet({required this.slug});

  final String slug;

  @override
  ConsumerState<_ClinicReportSheet> createState() => _ClinicReportSheetState();
}

class _ClinicReportSheetState extends ConsumerState<_ClinicReportSheet> {
  String? _reason;
  final TextEditingController _details = TextEditingController();
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final l10n = AppLocalizations.of(context);
    final reason = _reason;
    final details = _details.text.trim();
    if (reason == null) {
      setState(() => _error = l10n.reportReasonRequired);
      return;
    }
    if (reason == 'Other' && details.isEmpty) {
      setState(() => _error = l10n.reportDetailsRequired);
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });
    final result = await ref
        .read(clinicRepositoryProvider)
        .report(
          widget.slug,
          reason: reason,
          details: details.isEmpty ? null : details,
        );
    if (!mounted) {
      return;
    }
    result.match(
      (failure) => setState(() {
        _saving = false;
        _error = l10n.failureMessage(failure);
      }),
      (_) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(l10n.reportThanks)));
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: EdgeInsetsDirectional.fromSTEB(
          AppSpacing.screen,
          AppSpacing.md,
          AppSpacing.screen,
          AppSpacing.md + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.reportClinicTitle,
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: AppSpacing.xs),
              Text(
                l10n.reportClinicHint,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: AppColors.inkSoft,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              // A plain list with a tick, not a radio: the choice is one of a fixed list, and the tick is the same
              // mark the rest of the app uses for "this is the one".
              for (final reason in clinicReportReasons)
                ListTile(
                  key: Key('reportReason-${reason.value}'),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(reason.label(l10n)),
                  trailing: Icon(
                    _reason == reason.value
                        ? Icons.check_circle
                        : Icons.circle_outlined,
                    size: 20,
                    color: _reason == reason.value
                        ? AppColors.primary
                        : AppColors.muted,
                  ),
                  onTap: _saving
                      ? null
                      : () => setState(() {
                          _reason = reason.value;
                          _error = null;
                        }),
                ),
              const SizedBox(height: AppSpacing.sm),
              TextField(
                key: const Key('reportDetails'),
                controller: _details,
                enabled: !_saving,
                maxLength: 1000,
                minLines: 2,
                maxLines: 4,
                decoration: InputDecoration(
                  labelText: l10n.reportDetailsLabel,
                  helperText: l10n.reportDetailsHint,
                ),
              ),
              if (_error != null) ...[
                const SizedBox(height: AppSpacing.xs),
                Text(
                  _error!,
                  key: const Key('reportError'),
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.sm),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  key: const Key('sendClinicReport'),
                  onPressed: _saving ? null : _send,
                  child: _saving
                      ? const SizedBox(
                          height: 18,
                          width: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Text(l10n.reportSend),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
