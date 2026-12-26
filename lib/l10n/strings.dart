import 'package:flutter/material.dart';

import '../data/models.dart';
import '../utils/athlete_search.dart';
import '../utils/record_search.dart';
import '../utils/text_utils.dart';

class S {
  const S._(this.isFa);

  final bool isFa;

  static S of(BuildContext context) => S._(Localizations.localeOf(context).languageCode == 'fa');

  String _t(String en, String fa) => isFa ? fa : en;

  String digits(Object value) => isFa ? toPersianDigits('$value') : '$value';

  String get appName => 'budybuling';
  String get tagline => _t('Athlete manager', 'مدیریت ورزشکاران');
  String get searchHint => _t('Search name, phone or weight', 'جستجوی نام، تلفن یا وزن');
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
  String get noResultsHint => _t('Try another name, phone or weight.', 'نام، تلفن یا وزن دیگری را امتحان کنید.');
  String get details => _t('Details', 'مشخصات');
  String get firstName => _t('First name', 'نام');
  String get lastName => _t('Last name', 'نام خانوادگی');
  String get phone => _t('Phone number', 'شماره تلفن');
  String get email => _t('Email', 'ایمیل');
  String get invalidEmail => _t('Enter a valid email', 'یک ایمیل معتبر وارد کنید');
  String get records => _t('Check-ins', 'سوابق اندازه‌گیری');
  String get addRecord => _t('Add check-in', 'افزودن اندازه‌گیری');
  String get editRecord => _t('Edit check-in', 'ویرایش اندازه‌گیری');
  String get noRecords => _t('No check-ins yet', 'هنوز اندازه‌گیری ثبت نشده');
  String get recordDate => _t('Date', 'تاریخ');
  String get measurements => _t('Measurements', 'اندازه‌ها');
  String get notes => _t('Notes', 'یادداشت');
  String get recordTitle => _t('Title', 'عنوان');
  String get searchRecordsHint => _t('Search title, notes or date', 'جستجوی عنوان، یادداشت یا تاریخ');
  String get noRecordResults => _t('No check-ins match your search', 'اندازه‌گیری‌ای با این جستجو پیدا نشد');
  String get deleteRecordTitle => _t('Delete check-ins', 'حذف اندازه‌گیری‌ها');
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
  String get cannotOpen => _t('No app found to open this file', 'برنامه‌ای برای باز کردن این فایل پیدا نشد');
  String get pickFailed => _t('Could not open the camera or picker', 'دوربین یا انتخابگر فایل باز نشد');
  String get importFailed => _t('Could not add the file', 'افزودن فایل ناموفق بود');
  String get noDataEntered => _t('No data entered', 'هیچ داده‌ای وارد نشده است');
  String get saveFailed => _t('Could not save. Please try again.', 'ذخیره نشد. دوباره تلاش کنید.');
  String get notFound => _t('Athlete not found', 'ورزشکار پیدا نشد');
  String get addedOn => _t('Added', 'تاریخ ثبت');
  String get file => _t('File', 'فایل');

  String selectedCount(int count) => _t('$count selected', '${digits(count)} مورد انتخاب شد');
  String deletedCount(int count) => _t('$count deleted', '${digits(count)} مورد حذف شد');
  String athleteCount(int count) => _t(count == 1 ? '1 athlete' : '$count athletes', '${digits(count)} ورزشکار');

  String sortLabel(SortField field) => switch (field) {
        SortField.name => _t('Name', 'نام'),
        SortField.weight => _t('Weight', 'وزن'),
        SortField.dateAdded => _t('Date added', 'تاریخ ثبت'),
      };

  String measureLabel(MeasureField field) => switch (field) {
        MeasureField.weight => _t('Weight (kg)', 'وزن (کیلوگرم)'),
        MeasureField.height => _t('Height (cm)', 'قد (سانتی‌متر)'),
        MeasureField.chest => _t('Chest (cm)', 'سینه (سانتی‌متر)'),
        MeasureField.shoulders => _t('Shoulders (cm)', 'شانه (سانتی‌متر)'),
        MeasureField.waist => _t('Waist (cm)', 'کمر (سانتی‌متر)'),
        MeasureField.hips => _t('Hips (cm)', 'باسن (سانتی‌متر)'),
        MeasureField.arm => _t('Arm (cm)', 'بازو (سانتی‌متر)'),
        MeasureField.forearm => _t('Forearm (cm)', 'ساعد (سانتی‌متر)'),
        MeasureField.thigh => _t('Thigh (cm)', 'ران (سانتی‌متر)'),
        MeasureField.calf => _t('Calf (cm)', 'ساق پا (سانتی‌متر)'),
        MeasureField.bodyFat => _t('Body fat (%)', 'چربی بدن (٪)'),
        MeasureField.tuition => _t('Tuition', 'شهریه'),
      };

  String recordSortLabel(RecordSort sort) => switch (sort) {
        RecordSort.newest => _t('Newest', 'جدیدترین'),
        RecordSort.oldest => _t('Oldest', 'قدیمی‌ترین'),
        RecordSort.title => _t('Title', 'عنوان'),
        RecordSort.weight => _t('Weight', 'وزن'),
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

  String date(DateTime value) => digits(formatDate(value));
}
