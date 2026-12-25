import 'package:flutter/material.dart';

import '../data/models.dart';
import '../utils/athlete_search.dart';
import '../utils/text_utils.dart';

class S {
  const S._(this.isFa);

  final bool isFa;

  static S of(BuildContext context) => S._(Localizations.localeOf(context).languageCode == 'fa');

  String _t(String en, String fa) => isFa ? fa : en;

  String digits(Object value) => isFa ? toPersianDigits('$value') : '$value';

  String get appName => 'budybuling';
  String get tagline => _t('Athlete manager', 'مدیریت ورزشکاران');
  String get searchHint => _t('Search name, phone, age or weight', 'جستجوی نام، تلفن، سن یا وزن');
  String get clearSearch => _t('Clear search', 'پاک کردن جستجو');
  String get sortBy => _t('Sort by', 'مرتب‌سازی بر اساس');
  String get ascending => _t('Ascending', 'صعودی');
  String get descending => _t('Descending', 'نزولی');
  String get language => _t('Language', 'زبان');
  String get theme => _t('Theme', 'پوسته');
  String get delete => _t('Delete', 'حذف');
  String get cancel => _t('Cancel', 'انصراف');
  String get save => _t('Save', 'ذخیره');
  String get edit => _t('Edit', 'ویرایش');
  String get remove => _t('Remove', 'حذف');
  String get done => _t('Done', 'تمام');
  String get addAthlete => _t('Add athlete', 'افزودن ورزشکار');
  String get editAthlete => _t('Edit athlete', 'ویرایش ورزشکار');
  String get clearSelection => _t('Clear selection', 'لغو انتخاب');
  String get deleteTitle => _t('Delete athletes', 'حذف ورزشکاران');
  String get deleteConfirm => _t(
        'Are you sure you want to delete the selected item(s)?',
        'آیا از حذف مورد(های) انتخاب‌شده مطمئن هستید؟',
      );
  String get emptyTitle => _t('No athletes yet', 'هنوز ورزشکاری ثبت نشده است');
  String get emptySubtitle => _t('Tap + to add your first athlete.', 'برای افزودن اولین ورزشکار روی + بزنید.');
  String get noResults => _t('No athletes match your search', 'ورزشکاری با این جستجو پیدا نشد');
  String get noResultsHint =>
      _t('Try another name, phone, age or weight.', 'نام، تلفن، سن یا وزن دیگری را امتحان کنید.');
  String get details => _t('Details', 'مشخصات');
  String get fullName => _t('Full name', 'نام و نام خانوادگی');
  String get phone => _t('Phone number', 'شماره تلفن');
  String get age => _t('Age', 'سن');
  String get height => _t('Height (cm)', 'قد (سانتی‌متر)');
  String get weight => _t('Weight (kg)', 'وزن (کیلوگرم)');
  String get years => _t('yrs', 'سال');
  String get kg => _t('kg', 'کیلو');
  String get requiredField => _t('This field is required', 'این فیلد الزامی است');
  String get invalidNumber => _t('Enter a valid number', 'یک عدد معتبر وارد کنید');
  String get bmi => _t('BMI', 'شاخص توده بدنی (BMI)');
  String get bmiUnavailable => _t('Add height and weight to see BMI', 'برای محاسبه BMI قد و وزن را وارد کنید');
  String get mediaSection => _t('Photos & Videos', 'عکس‌ها و ویدیوها');
  String get documentsSection => _t('Documents & Files', 'اسناد و فایل‌ها');
  String get takePhoto => _t('Camera photo', 'عکس با دوربین');
  String get recordVideo => _t('Camera video', 'ویدیو با دوربین');
  String get gallery => _t('Gallery', 'گالری');
  String get uploadFiles => _t('Upload files', 'بارگذاری فایل');
  String get documentTypesHint => _t('PDF, DOC, DOCX, TXT and other files', 'PDF، DOC، DOCX، TXT و فایل‌های دیگر');
  String get photoAdded => _t('Photo added', 'عکس اضافه شد');
  String get takeAnother => _t('Do you want to take another photo?', 'عکس دیگری می‌گیرید؟');
  String get takeAnotherAction => _t('Take another', 'عکس بعدی');
  String get noMedia => _t('No photos or videos yet', 'هنوز عکس یا ویدیویی اضافه نشده');
  String get noDocuments => _t('No documents yet', 'هنوز سندی اضافه نشده');
  String get cannotOpen => _t('No app found to open this file', 'برنامه‌ای برای باز کردن این فایل پیدا نشد');
  String get pickFailed => _t('Could not open the camera or picker', 'دوربین یا انتخابگر فایل باز نشد');
  String get importFailed => _t('Could not add the file', 'افزودن فایل ناموفق بود');
  String get saveFailed => _t('Could not save. Please try again.', 'ذخیره نشد. دوباره تلاش کنید.');
  String get notFound => _t('Athlete not found', 'ورزشکار پیدا نشد');
  String get addedOn => _t('Added', 'تاریخ ثبت');
  String get file => _t('File', 'فایل');

  String selectedCount(int count) => _t('$count selected', '${digits(count)} مورد انتخاب شد');
  String deletedCount(int count) => _t('$count deleted', '${digits(count)} مورد حذف شد');
  String athleteCount(int count) => _t(count == 1 ? '1 athlete' : '$count athletes', '${digits(count)} ورزشکار');

  String sortLabel(SortField field) => switch (field) {
        SortField.name => _t('Name', 'نام'),
        SortField.age => _t('Age', 'سن'),
        SortField.weight => _t('Weight', 'وزن'),
        SortField.dateAdded => _t('Date added', 'تاریخ ثبت'),
      };

  String themeLabel(ThemeMode mode) => switch (mode) {
        ThemeMode.light => _t('Light', 'روشن'),
        ThemeMode.dark => _t('Dark', 'تیره'),
        ThemeMode.system => _t('Auto (system)', 'خودکار (سیستم)'),
      };

  String bmiLabel(BmiCategory category) => switch (category) {
        BmiCategory.underweight => _t('Underweight', 'کمبود وزن'),
        BmiCategory.normal => _t('Normal', 'نرمال'),
        BmiCategory.overweight => _t('Overweight', 'اضافه وزن'),
        BmiCategory.obese => _t('Obese', 'چاقی'),
      };

  String date(DateTime value) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    return digits('${value.year}/${twoDigits(value.month)}/${twoDigits(value.day)}');
  }
}
