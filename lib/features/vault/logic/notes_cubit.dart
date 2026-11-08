import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/note.dart';
import '../data/note_repository.dart';

/// Loading status of the note list.
enum NotesStatus {
  /// Notes are being decrypted.
  loading,

  /// Notes are available.
  ready,
}

/// State of the note list.
class NotesState extends Equatable {
  /// Creates the state.
  const NotesState({
    this.status = NotesStatus.loading,
    this.notes = const [],
    this.unreadable = 0,
  });

  /// Loading status.
  final NotesStatus status;

  /// Decrypted notes, newest first.
  final List<Note> notes;

  /// Number of items that couldn't be decrypted.
  final int unreadable;

  @override
  List<Object?> get props => [status, notes, unreadable];
}

/// Holds the decrypted notes while the vault is unlocked.
///
/// It lives only under the unlocked part of the widget tree, so locking the
/// vault closes it and drops all decrypted notes.
class NotesCubit extends Cubit<NotesState> {
  /// Creates the cubit.
  NotesCubit(this._repository) : super(const NotesState());

  final NoteRepository _repository;

  /// Decrypts all notes.
  Future<void> load() async {
    final result = await _repository.loadAll();
    _emit(
      NotesState(
        status: NotesStatus.ready,
        notes: result.notes,
        unreadable: result.unreadable,
      ),
    );
  }

  /// Creates a note, or updates it if [existing] is given. Returns the
  /// stored note.
  Future<Note> save({
    Note? existing,
    required String title,
    required String body,
  }) async {
    final saved = existing == null
        ? await _repository.create(title: title, body: body)
        : await _repository.update(existing.copyWith(title: title, body: body));
    final others = state.notes.where((n) => n.id != saved.id);
    _emit(
      NotesState(
        status: NotesStatus.ready,
        notes: [saved, ...others],
        unreadable: state.unreadable,
      ),
    );
    return saved;
  }

  /// Deletes the note with [id].
  Future<void> delete(String id) async {
    await _repository.delete(id);
    _emit(
      NotesState(
        status: NotesStatus.ready,
        notes: state.notes.where((n) => n.id != id).toList(),
        unreadable: state.unreadable,
      ),
    );
  }

  /// Saves can finish after the vault locked and this cubit closed.
  void _emit(NotesState next) {
    if (!isClosed) emit(next);
  }
}
