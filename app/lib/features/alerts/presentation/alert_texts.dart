import '../../../core/utils/format.dart';
import '../domain/entities/alert.dart';

abstract final class AlertTexts {
  static String title(AlertKind kind) => switch (kind) {
    AlertKind.scoutComing => 'Có người đang do thám thành',
    AlertKind.attackComing => 'Có người đang đánh tới thành',
    AlertKind.rallyComing => 'Có tập kích đang tới thành',
    AlertKind.attacked => 'Thành vừa bị đánh',
    AlertKind.shieldEnding => 'Khiên sắp hết',
    AlertKind.shieldGone => 'Khiên đã hết',
  };

  // One line for the log and the panel
  static String message(Alert alert) {
    final until = alert.until;
    final when = switch (alert.kind) {
      AlertKind.scoutComing || AlertKind.attackComing || AlertKind.rallyComing
          when until != null =>
        ', tới lúc ${clockTime(until)}',
      AlertKind.shieldEnding when until != null =>
        ', hết lúc ${clockTime(until)}',
      _ => '',
    };
    final bare = alert.unshielded && alert.kind != AlertKind.shieldGone
        ? ' Thành đang KHÔNG có khiên.'
        : '';
    return '${title(alert.kind)}$when.$bare';
  }
}
