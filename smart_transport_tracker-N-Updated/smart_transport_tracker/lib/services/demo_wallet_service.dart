import '../core/constants/app_constants.dart';
import 'local_storage_service.dart';

/// Local demo balance for ticket flows (not real money).
class DemoWalletService {
  DemoWalletService._();

  static const double defaultBalance = 500;

  static final Set<String> _debitedTicketIds = <String>{};

  static double balanceZar() {
    final raw =
        LocalStorageService.instance.settings.get(AppConstants.keyDemoWalletBalanceZar);
    if (raw is num) return raw.toDouble();
    return defaultBalance;
  }

  static Future<void> setBalanceZar(double value) {
    return LocalStorageService.instance.write(
      AppConstants.boxSettings,
      AppConstants.keyDemoWalletBalanceZar,
      value < 0 ? 0.0 : value,
    );
  }

  /// Debits [fare] once per [ticketId] so revisiting confirmation does not double-charge.
  static Future<void> debitOnceForTicket({
    required String ticketId,
    required double fare,
  }) async {
    if (_debitedTicketIds.contains(ticketId)) return;
    _debitedTicketIds.add(ticketId);
    final next = balanceZar() - fare;
    await setBalanceZar(next);
  }
}
