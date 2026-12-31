import 'package:intl/intl.dart';

final _copFormatter = NumberFormat.decimalPattern('es_CO');

String formatCop(num value) => '\$${_copFormatter.format(value.round())}';
