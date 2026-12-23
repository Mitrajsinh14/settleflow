# SettleFlow

An offline-first, cross-platform mobile expense-splitting and group ledger app built with **Flutter 3.50 / Dart 3.14** and a clean-room integer-precision financial engine.

## Key Engineering Highlights

- **Exact Integer Minor-Unit Math:** Every currency amount is stored as `int` minor units (e.g., paise/cents), eliminating floating-point drift.
- **Deterministic Remainder Allocation:** Equal, exact, percentage (basis-point), and share/ratio splits guarantee that individual shares always sum to 100% of the bill total.
- **Multi-Payer Support:** Multiple members can contribute to a single bill.
- **Minimum-Transaction Debt Simplification:** Greedy largest-creditor/debtor matching reduces complex group debt graphs to at most `N - 1` transfers, with a per-group toggle to switch between **Simplified** and **Direct Pairwise** views.
- **Multi-Currency Ledger:** Built-in `INR` (Indian digit grouping), `USD`, `EUR`, `GBP`, and `JPY` (zero-decimal).
- **Recurring Expenses & Payment Tracking:** Weekly/biweekly/monthly/yearly recurrence metadata and settlement method tagging (`UPI`, `Bank Transfer`, `Cash`, `Card`).
- **Analytics & Data Portability:** Custom 6-month trend bar chart, category breakdown bars, CSV group export, and validated JSON full-ledger backup & restore.
- **Undo-Safe UX:** Swipe-to-delete on expenses and settlements with one-tap Undo restoration.
- **Crisp Fintech Design System:** Custom light and dark Material 3 themes with tabular numerals (`FontFeature.tabularFigures()`) and zero third-party UI bloat.

## Architecture

```
lib/
├── core/
│   ├── app_theme.dart          # Light/dark design tokens, spacing, LedgerThemeExtension
│   ├── currency.dart           # Exact integer-minor-unit formatter & safe decimal parser
│   └── id_generator.dart       # Lightweight unique ID generator
├── domain/
│   ├── models.dart             # Immutable models with JSON serialization
│   ├── split_calculator.dart   # Equal / Exact / Percent / Shares exact split engine
│   ├── debt_simplifier.dart    # Net balance, pairwise ledger & greedy simplifier
│   └── ledger_analytics.dart   # Monthly trend, category breakdown & CSV exporter
├── data/
│   ├── ledger_repository.dart  # Repository interface + local JSON & in-memory stores
│   └── seed_data.dart          # Realistic sample dataset (INR)
├── state/
│   └── ledger_controller.dart  # ChangeNotifier controller with undo & backup/restore
└── presentation/
    ├── app_shell.dart          # 5-tab Material 3 navigation shell
    ├── widgets/
    │   └── common_widgets.dart # MoneyText, AvatarBadge, BalancePill, charts
    └── screens/
        ├── home_screen.dart
        ├── groups_screen.dart
        ├── group_detail_screen.dart
        ├── add_expense_screen.dart
        ├── settle_up_screen.dart
        ├── activity_screen.dart
        ├── analytics_screen.dart
        └── settings_screen.dart
```

## Getting Started

```bash
flutter pub get
flutter analyze
flutter test
flutter run
```
