import 'dart:developer' as developer;

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/utils/phone.dart';
import '../../../auth/domain/entities/app_user.dart';
import '../../domain/repositories/student_records_repository.dart';
import 'student_form_state.dart';

/// بيخدم نافذة "إضافة / تعديل" مخدوم من غير حساب.
class StudentFormCubit extends Cubit<StudentFormState> {
  StudentFormCubit({
    required this._repository,
    this.classId,
    this.editing,
  }) : super(const StudentFormState());

  /// لو موجود: المخدوم الجديد بيتضاف للفصل ده.
  final String? classId;

  /// لو موجود: ده تعديل لمخدوم موجود مش إضافة.
  final AppUser? editing;
  final StudentRecordsRepository _repository;

  Future<void> submit({required String name, required String phone}) async {
    final cleanName = name.trim();
    if (cleanName.isEmpty) {
      emit(state.copyWith(errorMessage: 'Please enter the student name.'));
      return;
    }

    // التليفون اختياري، بس لو اتكتب لازم يكون صحيح
    String? cleanPhone;
    if (phone.trim().isNotEmpty) {
      cleanPhone = normalizePhone(phone);
      if (!isValidPhone(cleanPhone)) {
        emit(
          state.copyWith(errorMessage: 'Please enter a valid phone number.'),
        );
        return;
      }
    }

    emit(state.copyWith(status: StudentFormStatus.saving, clearError: true));
    try {
      final existing = editing;
      if (existing == null) {
        await _repository.addStudent(
          name: cleanName,
          phone: cleanPhone,
          classId: classId,
        );
      } else {
        await _repository.updateStudent(
          id: existing.uid,
          name: cleanName,
          phone: cleanPhone,
        );
      }
      emit(state.copyWith(status: StudentFormStatus.saved));
    } catch (error, stackTrace) {
      developer.log('Save student error', error: error, stackTrace: stackTrace);
      emit(
        state.copyWith(
          status: StudentFormStatus.idle,
          errorMessage: 'Could not save the student. Please try again.',
        ),
      );
    }
  }
}