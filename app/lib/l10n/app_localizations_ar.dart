// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appName => 'مركوب';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get createAccount => 'إنشاء حساب';

  @override
  String get mobile => 'رقم الموبايل';

  @override
  String get password => 'كلمة المرور';

  @override
  String get fullName => 'الاسم بالكامل';

  @override
  String get forgotPassword => 'نسيت كلمة المرور؟';

  @override
  String get forgotPasswordBody =>
      'علشان ترجع لحسابك، كلّم فريق الدعم على WhatsApp.';

  @override
  String get accountType => 'نوع الحساب';

  @override
  String get customer => 'عميل';

  @override
  String get companyAdmin => 'مدير شركة';

  @override
  String get platformAdmin => 'مدير المنصة';

  @override
  String get companyName => 'اسم الشركة';

  @override
  String get companyMobile => 'رقم تواصل الشركة (اختياري)';

  @override
  String get companyEmail => 'إيميل الشركة (اختياري)';

  @override
  String get acceptTerms => 'أوافق على الشروط وسياسة الخصوصية';

  @override
  String get termsRequired => 'لازم توافق على الشروط علشان تكمل';

  @override
  String get sendApplication => 'ابعت الطلب';

  @override
  String get pendingTitle => 'طلبك تحت المراجعة';

  @override
  String get pendingBody =>
      'هنراجع بيانات شركتك، ولما نوافق تقدر تدخل بنفس الرقم وكلمة المرور.';

  @override
  String get rejectedTitle => 'طلبك اترفض';

  @override
  String rejectedReason(String reason) {
    return 'السبب: $reason';
  }

  @override
  String get resubmit => 'عدّل وابعت تاني';

  @override
  String get backToSignIn => 'الرجوع لتسجيل الدخول';

  @override
  String get myAccount => 'حسابي';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get currentPassword => 'كلمة المرور الحالية';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get passwordChanged => 'كلمة المرور اتغيرت';

  @override
  String get signOut => 'تسجيل الخروج';

  @override
  String get deleteAccount => 'حذف الحساب';

  @override
  String get deleteAccountBody =>
      'حسابك هيتقفل وبياناتك الشخصية هتتمسح، والحجوزات القديمة هتفضل من غير اسمك. اكتب كلمة المرور للتأكيد.';

  @override
  String get deleteAccountConfirm => 'احذف حسابي';

  @override
  String get save => 'حفظ';

  @override
  String get retry => 'حاول تاني';

  @override
  String get required => 'مطلوب';

  @override
  String get invalidPhone => 'اكتب رقم موبايل مصري صحيح';

  @override
  String get weakPassword => '8 حروف على الأقل، وفيها حرف ورقم';

  @override
  String get invalidEmail => 'اكتب إيميل صحيح';

  @override
  String get invalidCredentials => 'الرقم أو كلمة المرور غلط';

  @override
  String get accountSuspended => 'الحساب ده موقوف. كلّم الدعم.';

  @override
  String get roleNotSupported => 'الحساب ده مينفعش يستخدم التطبيق';

  @override
  String get phoneTaken => 'الرقم ده عليه حساب بالفعل';

  @override
  String get wrongPassword => 'كلمة المرور غلط';

  @override
  String get invalidInput => 'في بيانات ناقصة أو مش صحيحة';

  @override
  String get tooManyAttempts => 'محاولات كتير. استنى شوية وحاول تاني.';

  @override
  String get sessionExpired => 'الجلسة خلصت. ادخل تاني.';

  @override
  String get applicationNotRejected => 'الطلب ده مش مرفوض، فمينفعش يتبعت تاني';

  @override
  String get networkFailure => 'مفيش اتصال بالإنترنت';

  @override
  String get serverFailure => 'حصلت مشكلة عندنا. حاول تاني.';

  @override
  String get governorate => 'المحافظة';

  @override
  String get center => 'المركز';

  @override
  String get noGovernorates => 'مفيش محافظات لسه';

  @override
  String get noCenters => 'مفيش مراكز في المحافظة دي لسه';
}
