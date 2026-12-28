/// Pure sign-up validation: required name and the 18+ age gate.
///
/// Age rule: finance/payment apps standardly require 18+ (contract
/// capacity, payment-processor and KYC rules; teen products need a
/// guardian). This app does not move money, but Ahmed asked for the
/// same gate as financing apps, so new accounts must self-declare a
/// date of birth showing they are 18 or older.
///
/// Honest limitation: a self-declared date of birth is an age *gate*,
/// not identity/KYC verification. Real ID verification would only be
/// added if regulated features (money movement, lending, cards)
/// arrive in a later phase.
///
/// Date of birth is sensitive personal data: it is collected only to
/// confirm age eligibility, is never logged, never shown publicly,
/// and is in scope for account export/deletion (Phase 8).
library;

import '../../app/strings.dart';

/// Minimum age to create an account.
const int minimumAccountAge = 18;

/// Oldest plausible age; older dates are treated as typos.
const int maximumPlausibleAge = 120;

/// Age in whole years of someone born on [dateOfBirth], on [onDate].
/// Date-only comparison, so time of day never matters. A Feb 29
/// birthday is reached on Mar 1 in non-leap years.
int ageOn(DateTime dateOfBirth, DateTime onDate) {
  var age = onDate.year - dateOfBirth.year;
  final birthdayNotYetReached =
      onDate.month < dateOfBirth.month ||
      (onDate.month == dateOfBirth.month && onDate.day < dateOfBirth.day);
  if (birthdayNotYetReached) age -= 1;
  return age;
}

/// Error message for [dateOfBirth], or null when it passes the gate.
/// [today] is injectable for tests; defaults to the current date.
String? validateDateOfBirth(DateTime? dateOfBirth, {DateTime? today}) {
  if (dateOfBirth == null) return tr('Enter your date of birth');
  final now = today ?? DateTime.now();
  final dob = DateTime(dateOfBirth.year, dateOfBirth.month, dateOfBirth.day);
  final todayDate = DateTime(now.year, now.month, now.day);
  if (dob.isAfter(todayDate)) return tr('Enter a valid date of birth');
  final age = ageOn(dob, todayDate);
  if (age > maximumPlausibleAge) return tr('Enter a valid date of birth');
  if (age < minimumAccountAge) {
    return tr('You must be 18 or older to create an account.');
  }
  return null;
}

/// Error message for the sign-up name, or null when acceptable.
/// Name is required (Ahmed, 2026-12-25) — it becomes the account's
/// display name.
String? validateDisplayName(String? value) {
  final name = value?.trim() ?? '';
  if (name.isEmpty) return tr('Enter your name');
  if (name.length < 2) return tr('Enter your full name');
  return null;
}

/// ISO `yyyy-MM-dd` for storage (Supabase `date` column and user
/// metadata). Never log the result.
String dateOfBirthToIso(DateTime dateOfBirth) {
  final y = dateOfBirth.year.toString().padLeft(4, '0');
  final m = dateOfBirth.month.toString().padLeft(2, '0');
  final d = dateOfBirth.day.toString().padLeft(2, '0');
  return '$y-$m-$d';
}

/// Parse an ISO date from user metadata; null when absent/malformed.
DateTime? dateOfBirthFromIso(Object? value) {
  if (value is! String || value.isEmpty) return null;
  return DateTime.tryParse(value);
}
