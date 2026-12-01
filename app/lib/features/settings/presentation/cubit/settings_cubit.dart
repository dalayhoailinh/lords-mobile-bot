import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/account_settings.dart';
import '../../domain/repositories/settings_store.dart';

class SettingsState extends Equatable {
  final AccountSettings saved; // what the session, alerts and autopilot use
  final AccountSettings draft; // what the tab shows while editing

  const SettingsState({
    this.saved = const AccountSettings(),
    this.draft = const AccountSettings(),
  });

  bool get isDirty => saved != draft;

  @override
  List<Object?> get props => [saved, draft];
}

// Edits go to the draft; Lưu writes the file and makes them count, Bỏ thay đổi goes back
class SettingsCubit extends Cubit<SettingsState> {
  final int userId;
  final SettingsStore store;
  Future<void> _writing = Future.value();

  // The saved file has been read (or there was none)
  late final Future<void> loaded;

  SettingsCubit({required this.userId, required this.store})
    : super(const SettingsState()) {
    loaded = _load();
  }

  AccountSettings get saved => state.saved;

  Future<void> _load() async {
    final saved = await store.load(userId);
    if (isClosed) return;
    // An edit started before the file was read keeps its draft
    emit(
      SettingsState(saved: saved, draft: state.isDirty ? state.draft : saved),
    );
  }

  void setFlag(BoolSetting setting, bool value) =>
      _edit(state.draft.withFlag(setting, value));

  void setNumber(IntSetting setting, int value) =>
      _edit(state.draft.withNumber(setting, value));

  void _edit(AccountSettings draft) {
    if (isClosed || draft == state.draft) return;
    emit(SettingsState(saved: state.saved, draft: draft));
  }

  Future<void> save() {
    if (isClosed || !state.isDirty) return _writing;
    final next = state.draft;
    emit(SettingsState(saved: next, draft: next));
    return _writing = _writing.then((_) => store.save(userId, next));
  }

  void discard() {
    if (isClosed || !state.isDirty) return;
    emit(SettingsState(saved: state.saved, draft: state.saved));
  }

  @override
  Future<void> close() async {
    await _writing;
    return super.close();
  }
}
