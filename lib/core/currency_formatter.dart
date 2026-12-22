
class CurrencyFormatter {
  CurrencyFormatter._();

  static String rupiah(num value) {
    final negative = value < 0;
    final digits = value.abs().round().toString();

    final formatted = digits.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => '.',
    );

    return '${negative ? '-' : ''}Rp$formatted';
  }
}

