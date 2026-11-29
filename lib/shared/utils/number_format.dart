import 'package:intl/intl.dart';

final NumberFormat _amountFormat = NumberFormat('#,##0.##');

/// 金額・数量を 3 桁区切りで表示する(例: `1234` → `1,234`、`1234.5` → `1,234.5`)。
String formatAmount(num value) => _amountFormat.format(value);

/// 税率を百分率で表示する(例: `0.1` → `10%`、`0.08` → `8%`、`0.025` → `2.5%`)。
String formatRate(num rate) {
  final percent = rate * 100;
  final rounded = percent.roundToDouble();
  // 浮動小数点の誤差(0.1 * 100 = 10.000000000000002 等)を吸収し、整数なら小数点以下を出さない
  if ((percent - rounded).abs() < 1e-9) return '${rounded.toInt()}%';
  return '${percent.toStringAsFixed(2).replaceFirst(RegExp(r'0+$'), '')}%';
}

/// 入力欄に入れる数値の文字列(整数なら小数点以下を付けない。例: `120.0` → `120`)。
String formatInputNumber(num value) => value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toString();
