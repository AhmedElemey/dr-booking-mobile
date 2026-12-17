import 'package:flutter/material.dart';

/// The icon a specialty tile shows. The map is keyed by the specialty id the API returns, and anything it does not
/// know — including every specialty added after this file was written — gets [fallbackSpecialtyIcon], so a new
/// specialty needs no code change to show up with an icon.
const Map<String, IconData> _specialtyIcons = {
  // Dental: general dentistry, orthodontics, pediatric dentistry, endodontics, cosmetic dentistry, oral surgery.
  'a1000000-0000-0000-0000-000000000001': Icons.medical_services_outlined,
  'a1000000-0000-0000-0000-000000000002': Icons.medical_services_outlined,
  'a1000000-0000-0000-0000-000000000003': Icons.medical_services_outlined,
  'a1000000-0000-0000-0000-000000000004': Icons.medical_services_outlined,
  'a1000000-0000-0000-0000-000000000005': Icons.medical_services_outlined,
  'a1000000-0000-0000-0000-000000000006': Icons.medical_services_outlined,
  'a1000000-0000-0000-0000-000000000101': Icons.medical_information_outlined,
  'a1000000-0000-0000-0000-000000000102': Icons.child_care_outlined,
  'a1000000-0000-0000-0000-000000000103': Icons.spa_outlined,
  'a1000000-0000-0000-0000-000000000104': Icons.pregnant_woman,
  'a1000000-0000-0000-0000-000000000105': Icons.accessibility_new,
  'a1000000-0000-0000-0000-000000000106': Icons.hearing_outlined,
  'a1000000-0000-0000-0000-000000000107': Icons.remove_red_eye_outlined,
  'a1000000-0000-0000-0000-000000000108': Icons.monitor_heart,
  'a1000000-0000-0000-0000-000000000109': Icons.psychology_outlined,
  'a1000000-0000-0000-0000-000000000110': Icons.water_drop_outlined,
};

/// The generic icon for a specialty the map does not know.
const IconData fallbackSpecialtyIcon = Icons.health_and_safety_outlined;

IconData specialtyIcon(String specialtyId) =>
    _specialtyIcons[specialtyId] ?? fallbackSpecialtyIcon;

bool hasSpecialtyIcon(String specialtyId) =>
    _specialtyIcons.containsKey(specialtyId);
