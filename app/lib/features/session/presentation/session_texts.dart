import '../../../core/utils/format.dart';
import '../domain/entities/session_status.dart';

abstract final class SessionTexts {
  static String label(SessionStatus status) => switch (status) {
    SessionStopped() => 'Đã dừng',
    SessionConnecting() => 'Đang nối',
    SessionInGame() => 'Trong game',
    SessionEnded() => 'Đã ngắt',
    SessionWaiting() => 'Chờ nối lại',
  };

  static String step(LoginStep step) => switch (step) {
    LoginStep.loginServer => 'đang hỏi server đăng nhập…',
    LoginStep.gameServer => 'đang vào server game…',
  };

  // "Đăng nhập lại lúc 10:21:05 (lần 2)"
  static String retry(SessionWaiting waiting) =>
      'Đăng nhập lại lúc ${clockTime(waiting.retryAt)} (lần ${waiting.attempt})';

  static String endReason(SessionEnded ended) => switch (ended.reason) {
    SessionEndReason.kickedElsewhere =>
      'Tài khoản vừa đăng nhập ở thiết bị khác.',
    SessionEndReason.reloginAsked => 'Server bảo đăng nhập lại từ đầu.',
    SessionEndReason.gameUpdated =>
      'Game có bản mới: cập nhật game, chạy record_game.cmd rồi thử lại.',
    SessionEndReason.loginRefused =>
      'Server từ chối đăng nhập (mã ${ended.code}).',
    SessionEndReason.loginSilent =>
      'Server đăng nhập không trả lời trong 10 giây. Thử lại sau ít phút; '
          'nếu vẫn vậy, chạy record_game.cmd.',
    SessionEndReason.loginRejected =>
      'Server đăng nhập từ chối (mã ${ended.code}). Thử lại sau; '
          'nếu lặp lại, chạy record_game.cmd.',
    SessionEndReason.serverClosed => 'Server đóng kết nối.',
    SessionEndReason.noHeartbeatReply => 'Server không trả lời heartbeat trong 10 giây (mạng chập chờn hoặc server ngừng trả lời).',
    SessionEndReason.cannotConnect => 'Không nối được server: kiểm tra mạng.',
    SessionEndReason.badSetup => ended.detail ?? 'Thiếu tệp cấu hình.',
    SessionEndReason.protocol =>
      'Server gửi gói khác bố cục đã biết: ${ended.detail ?? ''}',
    SessionEndReason.unknown => 'Lỗi không rõ, xem log.',
  };
}
