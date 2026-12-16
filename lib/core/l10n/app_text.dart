import 'package:flutter/material.dart';

import 'app_language.dart';

/// A drop-in text widget for application copy. Dynamic/user content is left intact.
class AppText extends StatelessWidget {
  const AppText(
    this.data, {
    super.key,
    this.style,
    this.strutStyle,
    this.textAlign,
    this.textDirection,
    this.locale,
    this.softWrap,
    this.overflow,
    this.textScaler,
    this.maxLines,
    this.semanticsLabel,
    this.textWidthBasis,
    this.textHeightBehavior,
    this.selectionColor,
    this.values = const {},
  });

  final String data;
  final TextStyle? style;
  final StrutStyle? strutStyle;
  final TextAlign? textAlign;
  final TextDirection? textDirection;
  final Locale? locale;
  final bool? softWrap;
  final TextOverflow? overflow;
  final TextScaler? textScaler;
  final int? maxLines;
  final String? semanticsLabel;
  final TextWidthBasis? textWidthBasis;
  final TextHeightBehavior? textHeightBehavior;
  final Color? selectionColor;
  final Map<String, String> values;

  @override
  Widget build(BuildContext context) {
    return Text(
      translate(context, data, values: values),
      style: style,
      strutStyle: strutStyle,
      textAlign: textAlign,
      textDirection: textDirection,
      locale: locale,
      softWrap: softWrap,
      overflow: overflow,
      textScaler: textScaler,
      maxLines: maxLines,
      semanticsLabel: semanticsLabel,
      textWidthBasis: textWidthBasis,
      textHeightBehavior: textHeightBehavior,
      selectionColor: selectionColor,
    );
  }

  static String translate(
    BuildContext context,
    String value, {
    Map<String, String> values = const {},
  }) {
    final isArabic = Localizations.localeOf(context).languageCode == 'ar';
    var translated = isArabic ? _arabic[value] : _english[value];
    if (!isArabic && translated == null) {
      for (final entry in _arabic.entries) {
        if (entry.value == value) {
          translated = entry.key;
          break;
        }
      }
    }
    translated ??= _translateTemplate(value, isArabic ? _arabic : _english);
    if (!isArabic && translated == null) {
      for (final entry in _arabic.entries) {
        translated = _translateTemplate(value, {entry.value: entry.key});
        if (translated != null) break;
      }
    }
    var result = translated ?? value;
    for (final entry in values.entries) {
      result = result.replaceAll('{${entry.key}}', entry.value);
    }
    return result;
  }

  static String? _translateTemplate(
    String value,
    Map<String, String> translations,
  ) {
    for (final entry in translations.entries) {
      final placeholders = RegExp(r'\{(\w+)\}').allMatches(entry.key).toList();
      if (placeholders.isEmpty) continue;

      final pattern = StringBuffer('^');
      var offset = 0;
      for (final placeholder in placeholders) {
        pattern
          ..write(RegExp.escape(entry.key.substring(offset, placeholder.start)))
          ..write('(.*?)');
        offset = placeholder.end;
      }
      pattern
        ..write(RegExp.escape(entry.key.substring(offset)))
        ..write(r'$');

      final match = RegExp(pattern.toString()).firstMatch(value);
      if (match == null) continue;

      var translated = entry.value;
      for (var index = 0; index < placeholders.length; index++) {
        translated = translated.replaceAll(
          '{${placeholders[index].group(1)!}}',
          match.group(index + 1)!,
        );
      }
      return translated;
    }
    return null;
  }
}

class LanguagePickerButton extends StatelessWidget {
  const LanguagePickerButton({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: AppLanguage.instance.locale,
      builder: (context, locale, _) => PopupMenuButton<String>(
        tooltip: locale.languageCode == 'ar' ? 'اللغة' : 'Language',
        icon: const Icon(Icons.language),
        initialValue: locale.languageCode,
        onSelected: (code) => AppLanguage.instance.change(Locale(code)),
        itemBuilder: (context) => [
          PopupMenuItem(
            value: 'ar',
            child: Row(
              children: [
                if (locale.languageCode == 'ar') const Icon(Icons.check),
                if (locale.languageCode == 'ar') const SizedBox(width: 8),
                const Text('العربية'),
              ],
            ),
          ),
          PopupMenuItem(
            value: 'en',
            child: Row(
              children: [
                if (locale.languageCode == 'en') const Icon(Icons.check),
                if (locale.languageCode == 'en') const SizedBox(width: 8),
                const Text('English'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

const _arabic = <String, String>{
  'Welcome': 'مرحبًا',
  'Attendance': 'الحضور',
  'Sign in': 'تسجيل الدخول',
  'Create account': 'إنشاء حساب',
  'Register': 'تسجيل',
  'Email': 'البريد الإلكتروني',
  'Password': 'كلمة المرور',
  'Name': 'الاسم',
  'Phone number': 'رقم الهاتف',
  'Enter a valid email': 'أدخل بريدًا إلكترونيًا صحيحًا',
  'Enter a valid Name': 'أدخل اسمًا صحيحًا',
  'Enter a valid phone number': 'أدخل رقم هاتف صحيحًا',
  'Minimum 6 characters': 'الحد الأدنى 6 أحرف',
  'Sign out': 'تسجيل الخروج',
  'Users': 'المستخدمون',
  'Classes': 'الفصول',
  'Reports': 'التقارير',
  'Add class': 'إضافة فصل',
  'My classes': 'فصولي',
  'Sunday school': 'مدرسة الأحد',
  'Class': 'الفصل',
  'No attendance recorded yet.': 'لا يوجد حضور مسجل حتى الآن.',
  'No classes assigned to you yet.': 'لا توجد فصول مسندة إليك حتى الآن.',
  'Could not load your classes.': 'تعذر تحميل فصولك.',
  'Could not load attendance.': 'تعذر تحميل الحضور.',
  'Could not load users.': 'تعذر تحميل المستخدمين.',
  'Could not load the class.': 'تعذر تحميل الفصل.',
  'Could not load classes.': 'تعذر تحميل الفصول.',
  'Could not load students.': 'تعذر تحميل الطلاب.',
  'Could not load accounts.': 'تعذر تحميل الحسابات.',
  'Could not load reports.': 'تعذر تحميل التقارير.',
  'Could not load link requests.': 'تعذر تحميل طلبات الربط.',
  'Could not load requests.': 'تعذر تحميل الطلبات.',
  'Could not load your details.': 'تعذر تحميل بياناتك.',
  'No users yet': 'لا يوجد مستخدمون بعد',
  'No users found': 'لم يتم العثور على مستخدمين',
  'No students found.': 'لم يتم العثور على طلاب.',
  'No classes yet': 'لا توجد فصول بعد',
  'This class no longer exists': 'هذا الفصل لم يعد موجودًا',
  'New accounts will appear here.': 'ستظهر الحسابات الجديدة هنا.',
  'Try a different search or filter.': 'جرّب بحثًا أو تصفية مختلفة.',
  'Tap "Add class" to create the first one.':
      'اضغط «إضافة فصل» لإنشاء أول فصل.',
  'No accounts found.': 'لم يتم العثور على حسابات.',
  'This class is not available.': 'هذا الفصل غير متاح.',
  'No link requests': 'لا توجد طلبات ربط',
  'No pending requests': 'لا توجد طلبات معلقة',
  'No attendance recorded': 'لا يوجد حضور مسجل',
  'Pick a class above to see its attendance report.':
      'اختر فصلًا بالأعلى لعرض تقرير حضوره.',
  'Nothing was recorded in this period. Try a wider date range.':
      'لم يتم تسجيل شيء خلال هذه الفترة. جرّب نطاقًا زمنيًا أوسع.',
  'New join requests for this class will appear here.':
      'ستظهر طلبات الانضمام الجديدة لهذا الفصل هنا.',
  'Please check your connection and try again.':
      'يرجى التحقق من اتصالك ثم المحاولة مرة أخرى.',
  'Search by name, email or phone': 'ابحث بالاسم أو البريد أو الهاتف',
  'Search accounts': 'ابحث عن حسابات',
  'Clear': 'مسح',
  'Options': 'خيارات',
  'More options': 'خيارات إضافية',
  'Change role': 'تغيير الدور',
  'Cancel': 'إلغاء',
  'Save': 'حفظ',
  'OK': 'حسنًا',
  'Delete': 'حذف',
  'Remove': 'إزالة',
  'Add': 'إضافة',
  'Change': 'تغيير',
  'Retry': 'إعادة المحاولة',
  'All present': 'الكل حاضر',
  'Take attendance': 'تسجيل الحضور',
  'Already recorded. Saving will update it.':
      'تم تسجيل الحضور بالفعل. سيؤدي الحفظ إلى تحديثه.',
  'Manage students': 'إدارة الطلاب',
  'Join requests': 'طلبات الانضمام',
  'Link requests': 'طلبات الربط',
  'Members': 'الأعضاء',
  'Add people': 'إضافة أشخاص',
  'Add student (no account)': 'إضافة طالب (بدون حساب)',
  'Edit details': 'تعديل البيانات',
  'Remove from class': 'إزالة من الفصل',
  'Link to account': 'ربط بحساب',
  'Link': 'ربط',
  'Close': 'إغلاق',
  'Send': 'إرسال',
  'Reject': 'رفض',
  'Approve (merge)': 'موافقة ودمج',
  'Make teacher': 'تعيين خادم',
  'Make teacher?': 'تعيين خادم؟',
  'Send link request?': 'إرسال طلب ربط؟',
  'Link account?': 'ربط الحساب؟',
  'Remove from class?': 'إزالة من الفصل؟',
  'Suspend account': 'إيقاف الحساب',
  'Reactivate account': 'إعادة تفعيل الحساب',
  'No name': 'بدون اسم',
  'Same phone': 'نفس الهاتف',
  'Suspended': 'موقوف',
  'Account suspended': 'الحساب موقوف',
  'Absence rate': 'نسبة الغياب',
  'Delete class': 'حذف الفصل',
  'Delete "{name}"? Its members are not deleted, but the class itself cannot be restored.':
      'هل تريد حذف "{name}"؟ لن يتم حذف الأعضاء، لكن لا يمكن استعادة الفصل بعد حذفه.',
  '{name} will be removed from this class.': 'سيتم إزالة {name} من هذا الفصل.',
  '{name} will be removed from this class. This student has no account, so only the admin can add them back.':
      'سيتم إزالة {name} من هذا الفصل. هذا الطالب ليس لديه حساب، لذلك يمكن للمدير فقط إعادته.',
  'The admin will merge "{studentName}" into "{accountName}". Attendance history moves to the account.':
      'سيقوم المدير بدمج "{studentName}" مع "{accountName}". سينتقل سجل الحضور إلى الحساب.',
  'No student with an account in this class yet. Approve their join request first.':
      'لا يوجد طالب لديه حساب في هذا الفصل حتى الآن. وافق أولًا على طلب انضمامه.',
  'Student linked to the account.': 'تم ربط الطالب بالحساب.',
  'this class': 'هذا الفصل',
  'student': 'طالب',
  'You can request up to {max} classes while waiting for approval.':
      'يمكنك طلب الانضمام إلى {max} فصول أثناء انتظار الموافقة.',
  'No student with an account in this class yet.':
      'لا يوجد طالب لديه حساب في هذا الفصل حتى الآن.',
  'Approve as student': 'الموافقة كطالب',
  'Approve': 'موافقة',
  'This cannot be undone.': 'لا يمكن التراجع عن ذلك.',
  'Request link to an account': 'طلب ربط بحساب',
  'Cancel link request': 'إلغاء طلب الربط',
  'Link requested: {accountName}': 'تم طلب الربط مع: {accountName}',
  'Link requests: {className}': 'طلبات الربط: {className}',
  'Join requests: {className}': 'طلبات الانضمام: {className}',
  'Link {name}': 'ربط {name}',
  'Suspend': 'إيقاف',
  'Suspend "{name}"? They will be locked out of the app until you reactivate the account. Their classes and attendance records are kept.':
      'هل تريد إيقاف حساب "{name}"؟ لن يتمكن من استخدام التطبيق حتى تعيد تفعيل الحساب. ستظل فصوله وسجلات حضوره محفوظة.',
  'No one in this class yet.': 'لا يوجد أحد في هذا الفصل حتى الآن.',
  'No users with this role yet. Assign roles from the Users screen.':
      'لا يوجد مستخدمون بهذا الدور حتى الآن. يمكنك تعيين الأدوار من شاشة المستخدمين.',
  'Everyone with this role is already in this class.':
      'جميع المستخدمين بهذا الدور موجودون بالفعل في هذا الفصل.',
  'No students in this class yet.': 'لا يوجد طلاب في هذا الفصل حتى الآن.',
  'Marked {marked} of {total}': 'تم تسجيل {marked} من {total}',
  'Students ({count})': 'الطلاب ({count})',
  '{count} sessions': '{count} اجتماعات',
  'Present {present} • Late {late} • Absent {absent}':
      'حاضر {present} • متأخر {late} • غائب {absent}',
  'No phone': 'لا يوجد رقم هاتف',
  'This user': 'هذا المستخدم',
  'Without account': 'بدون حساب',
  'Account': 'حساب',
  'Approving merges the classes and attendance history into the account.':
      'ستؤدي الموافقة إلى دمج الفصول وسجل الحضور في الحساب.',
  '"{recordName}" will be merged into "{accountName}". Classes and attendance history move to the account. This cannot be undone.':
      'سيتم دمج "{recordName}" مع "{accountName}". ستُنقل الفصول وسجلات الحضور إلى الحساب، ولا يمكن التراجع عن ذلك.',
  '"{studentName}" will become a teacher of {className}.':
      'سيصبح "{studentName}" خادمًا في فصل {className}.',
  'Could not load your classes. Please try again.':
      'تعذر تحميل فصولك. يرجى المحاولة مرة أخرى.',
  'Mark every student first ({missing} left).':
      'يرجى تسجيل الحضور لكل الطلاب أولًا (متبقي {missing}).',
  'Attendance saved.': 'تم حفظ الحضور.',
  'Could not load attendance. Please try again.':
      'تعذر تحميل الحضور. يرجى المحاولة مرة أخرى.',
  'Could not save attendance. Please try again.':
      'تعذر حفظ الحضور. يرجى المحاولة مرة أخرى.',
  'Incorrect email or password.': 'البريد الإلكتروني أو كلمة المرور غير صحيحة.',
  'Please enter a valid email address.': 'يرجى إدخال بريد إلكتروني صحيح.',
  'This account has been disabled.': 'تم تعطيل هذا الحساب.',
  'Too many attempts. Please try again later.':
      'محاولات كثيرة جدًا. يرجى المحاولة لاحقًا.',
  'No internet connection. Please check your network.':
      'لا يوجد اتصال بالإنترنت. يرجى التحقق من الشبكة.',
  'This email is already registered.': 'هذا البريد الإلكتروني مسجل بالفعل.',
  'Password is too weak. Use at least 6 characters.':
      'كلمة المرور ضعيفة. استخدم 6 أحرف على الأقل.',
  'Something went wrong. Please try again.':
      'حدث خطأ ما. يرجى المحاولة مرة أخرى.',
  'You will choose "{className}". You cannot change it while approval is pending. Continue?':
      'ستختار فصل "{className}". لن تتمكن من تغييره أثناء انتظار الموافقة. هل تريد المتابعة؟',
  'Choose your class (one class only). You cannot change it while approval is pending.':
      'اختر فصلًا واحدًا فقط. لن تتمكن من تغييره أثناء انتظار الموافقة.',
  'Request to join': 'طلب انضمام',
  'Waiting for approval': 'في انتظار الموافقة',
  'Choose a class': 'اختر فصلًا',
  'New class': 'فصل جديد',
  'Rename class': 'إعادة تسمية الفصل',
  'Class name': 'اسم الفصل',
  'Add student': 'إضافة طالب',
  'Add student without account': 'إضافة طالب بدون حساب',
  'Edit my details': 'تعديل بياناتي',
  'Phone (optional)': 'الهاتف (اختياري)',
  'Confirm': 'تأكيد',
  'Confirm class selection': 'تأكيد اختيار الفصل',
  'Admin': 'مدير',
  'Pending': 'قيد المراجعة',
  'Waiting': 'قيد الانتظار',
  'All': 'الكل',
  'Teachers': 'الخدام',
  'Students': 'المخدومون',
  'sessions': 'اجتماعات',
  'Your account is suspended': 'حسابك موقوف',
  'Please contact the admin if you think this is a mistake.':
      'يرجى التواصل مع المدير إذا كنت تعتقد أن هذا خطأ.',
  'Back online. Syncing your changes...':
      'عاد الاتصال بالإنترنت. جارٍ مزامنة تعديلاتك...',
  'All changes are synced.': 'تمت مزامنة كل التعديلات.',
  'You are offline. Your changes are saved on this device and will sync automatically.':
      'أنت غير متصل بالإنترنت. تم حفظ تعديلاتك على الجهاز وستتم مزامنتها تلقائيًا.',
};

const _english = <String, String>{
  'مرحبًا': 'Welcome',
  'تسجيل الخروج': 'Sign out',
  'تأكيد اختيار الفصل': 'Confirm class selection',
  'إلغاء': 'Cancel',
  'تأكيد': 'Confirm',
  'مقدرناش نحمّل الفصول.': 'Could not load classes.',
  'مفيش فصول لسه.': 'No classes yet.',
  'منضم': 'Joined',
  'اختيار': 'Request to join',
  'خادم': 'Teacher',
  'مخدوم': 'Student',
  'حضور': 'Present',
  'غايب': 'Absent',
  'متاخر': 'Late',
  'حسابك لسه مستني موافقة الخدمة': 'Your account is waiting for approval.',
  'اختار فصلك، وأول ما الخادم يوافق هتتحول الشاشة لوحدها.':
      'Choose your class. The screen will update automatically once your teacher approves.',
  'نظام غياب وحضور كامل': 'Full attendance management system',
};
