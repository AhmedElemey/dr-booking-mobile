import '../../../core/l10n/generated/app_localizations.dart';

/// The fixed answers to «عرفتنا منين» at booking (F10). The codes are the backend's own, so the app sends what the
/// report counts; the labels are the patient's language and never leave the client.
enum ReferralSource {
  google('google'),
  facebook('facebook'),
  instagram('instagram'),
  tiktok('tiktok'),
  friend('friend'),
  doctor('doctor'),
  walkIn('walk_in'),
  other('other');

  const ReferralSource(this.code);

  final String code;

  String label(AppLocalizations l10n) => switch (this) {
    ReferralSource.google => l10n.referralGoogle,
    ReferralSource.facebook => l10n.referralFacebook,
    ReferralSource.instagram => l10n.referralInstagram,
    ReferralSource.tiktok => l10n.referralTiktok,
    ReferralSource.friend => l10n.referralFriend,
    ReferralSource.doctor => l10n.referralDoctor,
    ReferralSource.walkIn => l10n.referralWalkIn,
    ReferralSource.other => l10n.referralOther,
  };
}
