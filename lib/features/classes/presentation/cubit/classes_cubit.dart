import 'dart:async';
import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/school_class.dart';
import '../../domain/repositories/classes_repository.dart';
import 'classes_state.dart';

class ClassesCubit extends Cubit<ClassesState> {
  ClassesCubit(this._repository) : super(const ClassesState()) {
    _subscription = _repository.watchClasses().listen(
      (classes) => emit(
        state.copyWith(
          status: ClassesStatus.loaded,
          classes: classes,
          clearError: true,
        ),
      ),
      onError: (Object error, StackTrace stackTrace) {
        developer.log('Classes error', error: error, stackTrace: stackTrace);
        emit(
          state.copyWith(
            status: ClassesStatus.failure,
            errorMessage: 'Could not load classes. Please try again.',
          ),
        );
      },
    );
  }

  final ClassesRepository _repository;
  late final StreamSubscription<List<SchoolClass>> _subscription;

  Future<void> createClass(String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    emit(state.copyWith(clearError: true));

    final exists = state.classes.any(
      (c) => c.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) {
      emit(
        state.copyWith(errorMessage: 'A class with this name already exists.'),
      );
      return;
    }

    try {
      await _repository.createClass(trimmed);
    } catch (error, stackTrace) {
      developer.log('Create class error', error: error, stackTrace: stackTrace);
      emit(
        state.copyWith(
          errorMessage: 'Could not add the class. Please try again.',
        ),
      );
    }
  }

  Future<void> renameClass(String id, String name) async {
    final trimmed = name.trim();
    if (trimmed.isEmpty) return;

    emit(state.copyWith(clearError: true));

    final current = state.classes.where((c) => c.id == id).firstOrNull;
    if (current == null || current.name == trimmed) return;

    // نفس فحص التكرار بتاع createClass، بس بنستثني الفصل نفسه
    // (عشان يقدر يغيّر 3/b إلى 3/B)
    final exists = state.classes.any(
      (c) => c.id != id && c.name.toLowerCase() == trimmed.toLowerCase(),
    );
    if (exists) {
      emit(
        state.copyWith(errorMessage: 'A class with this name already exists.'),
      );
      return;
    }

    try {
      await _repository.renameClass(id, trimmed);
    } catch (error, stackTrace) {
      developer.log('Rename class error', error: error, stackTrace: stackTrace);
      emit(
        state.copyWith(
          errorMessage: 'Could not rename the class. Please try again.',
        ),
      );
    }
  }

  Future<void> deleteClass(String id) async {
    emit(state.copyWith(clearError: true));
    try {
      await _repository.deleteClass(id);
    } catch (error, stackTrace) {
      developer.log('Delete class error', error: error, stackTrace: stackTrace);
      emit(
        state.copyWith(
          errorMessage: 'Could not delete the class. Please try again.',
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _subscription.cancel();
    return super.close();
  }
}
