/// Same rules as backend/app/engines/billing.py. All amounts in SAR (before VAT).
int monthlyFeeSar(int activeTrainees) {
  if (activeTrainees < 0) throw ArgumentError.value(activeTrainees, 'activeTrainees');
  final extra = activeTrainees > 10 ? activeTrainees - 10 : 0;
  return 250 + extra * 20;
}

/// 1–11 -> 15%, 12–24 -> 20%, 25+ -> 25%
int commissionRatePct(int qualifiedCoaches, {bool locked25 = false}) {
  if (locked25 || qualifiedCoaches >= 25) return 25;
  if (qualifiedCoaches >= 12) return 20;
  if (qualifiedCoaches >= 1) return 15;
  return 0;
}
