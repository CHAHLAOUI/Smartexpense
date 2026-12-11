import 'package:flutter/widgets.dart';

class AppStrings {
  const AppStrings(this.locale);
  final Locale locale;
  static AppStrings of(BuildContext context) =>
      AppStrings(Localizations.localeOf(context));
  bool get isArabic => locale.languageCode == 'ar';
  bool get isFrench => locale.languageCode == 'fr';

  String get appName => 'SmartExpense';
  String get home => isArabic
      ? 'الرئيسية'
      : isFrench
          ? 'Accueil'
          : 'Home';
  String get expenses => isArabic
      ? 'المصاريف'
      : isFrench
          ? 'Dépenses'
          : 'Expenses';
  String get budgets => isArabic
      ? 'الميزانيات'
      : isFrench
          ? 'Budgets'
          : 'Budgets';
  String get assistant => isArabic
      ? 'المساعد'
      : isFrench
          ? 'Assistant'
          : 'Assistant';
  String get settings => isArabic
      ? 'الإعدادات'
      : isFrench
          ? 'Paramètres'
          : 'Settings';
  String get welcome => isArabic
      ? 'أهلاً بعودتك'
      : isFrench
          ? 'Bon retour'
          : 'Welcome back';
  String get monthlySpend => isArabic
      ? 'مصروفات هذا الشهر'
      : isFrench
          ? 'Dépenses ce mois'
          : 'Monthly spending';
  String get recent => isArabic
      ? 'العمليات الأخيرة'
      : isFrench
          ? 'Récentes'
          : 'Recent activity';
  String get seeAll => isArabic
      ? 'عرض الكل'
      : isFrench
          ? 'Tout voir'
          : 'See all';
  String get addExpense => isArabic
      ? 'إضافة مصروف'
      : isFrench
          ? 'Ajouter une dépense'
          : 'Add expense';
  String get scanReceipt => isArabic
      ? 'مسح إيصال'
      : isFrench
          ? 'Scanner un reçu'
          : 'Scan receipt';
  String get categories => isArabic
      ? 'حسب الفئة'
      : isFrench
          ? 'Par catégorie'
          : 'By category';
  String get goodMorning => isArabic
      ? 'صباح الخير'
      : isFrench
          ? 'Bonjour'
          : 'Good morning';
  String get search => isArabic
      ? 'ابحث في مصروفاتك'
      : isFrench
          ? 'Rechercher une dépense'
          : 'Search expenses';
  String get all => isArabic
      ? 'الكل'
      : isFrench
          ? 'Tout'
          : 'All';
  String get save => isArabic
      ? 'حفظ'
      : isFrench
          ? 'Enregistrer'
          : 'Save';
  String get amount => isArabic
      ? 'المبلغ (MAD)'
      : isFrench
          ? 'Montant (MAD)'
          : 'Amount (MAD)';
  String get title => isArabic
      ? 'الوصف'
      : isFrench
          ? 'Description'
          : 'Description';
  String get category => isArabic
      ? 'الفئة'
      : isFrench
          ? 'Catégorie'
          : 'Category';
  String get language => isArabic
      ? 'اللغة'
      : isFrench
          ? 'Langue'
          : 'Language';
  String get appearance => isArabic
      ? 'المظهر'
      : isFrench
          ? 'Apparence'
          : 'Appearance';
  String get darkMode => isArabic
      ? 'الوضع الداكن'
      : isFrench
          ? 'Mode sombre'
          : 'Dark mode';
  String get exportCsv => isArabic
      ? 'تصدير CSV'
      : isFrench
          ? 'Exporter CSV'
          : 'Export CSV';
  String get exportPdf => isArabic
      ? 'تقرير PDF'
      : isFrench
          ? 'Rapport PDF'
          : 'PDF report';
  String get logout => isArabic
      ? 'تسجيل الخروج'
      : isFrench
          ? 'Déconnexion'
          : 'Log out';
  String get login => isArabic
      ? 'تسجيل الدخول'
      : isFrench
          ? 'Connexion'
          : 'Sign in';
  String get demoMode => isArabic
      ? 'وضع تجريبي'
      : isFrench
          ? 'Mode démo'
          : 'Demo mode';
}
