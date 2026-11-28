import 'package:flutter/foundation.dart';

/// D-058: the app's language, from the account (Privacy > Language). 'en' or 'ar'.
/// Arabic switches the whole app to right-to-left through Flutter's own localizations.
final appLanguage = ValueNotifier<String>('en');

bool get isArabic => appLanguage.value == 'ar';

/// The Arabic for an English UI string, or the string itself (English, or not translated).
String tr(String en) {
  if (!isArabic) return en;
  final exact = _ar[en];
  if (exact != null) return exact;
  for (final (pattern, build) in _patterns) {
    final m = pattern.firstMatch(en);
    if (m != null) return build(m);
  }
  return en;
}

final List<(RegExp, String Function(RegExpMatch))> _patterns = [
  (RegExp(r'^Keep this (.+)\?$'), (m) => 'هل تحتفظ بـ${tr(m[1]!)}؟'),
  (RegExp(r'^You apply through (.+)\.$'), (m) => 'تقدّم الطلب عبر ${m[1]}.'),
  (RegExp(r'^Signed in as (.+)$'), (m) => 'تم تسجيل الدخول باسم ${m[1]}'),
  (RegExp(r'^Copy (.+)$'), (m) => 'نسخ ${tr(m[1]!)}'),
  (RegExp(r'^(.+) copied$'), (m) => 'تم نسخ ${tr(m[1]!)}'),
  (
    RegExp(r'^Good (morning|afternoon|evening), (.+)$'),
    (m) {
      final part = switch (m[1]) {
        'morning' => 'صباح الخير',
        'afternoon' => 'مساء الخير',
        _ => 'مساء الخير',
      };
      return '$part، ${m[2]}';
    },
  ),
  (
    RegExp(r'^Your plan · (\d+) actions? to approve$'),
    (m) => 'خطتك · ${m[1]} بانتظار موافقتك',
  ),
  (RegExp(r'^Expires (.+)$'), (m) => 'تنتهي في ${m[1]}'),
  (RegExp(r'^(\d+) documents?$'), (m) => '${m[1]} مستندات'),
];

const _ar = <String, String>{
  // E-022 weather
  'Weather': 'الطقس',
  'Weather…': 'الطقس…',
  "Weather isn't available right now.": 'الطقس غير متاح الآن.',
  'Use my location': 'استخدم موقعي',
  'Your location': 'موقعك',
  'Feels like': 'المحسوسة',
  'High': 'العظمى',
  'Low': 'الصغرى',
  'Humidity': 'الرطوبة',
  'Wind': 'الرياح',
  'km/h': 'كم/س',
  'UV': 'الأشعة فوق البنفسجية',
  'Today': 'اليوم',
  'Next 7 days': 'الأيام السبعة القادمة',
  'Weather data by Open-Meteo.com': 'بيانات الطقس من Open-Meteo.com',
  'Dubai': 'دبي',
  'Abu Dhabi': 'أبوظبي',
  'Sharjah': 'الشارقة',
  'Ajman': 'عجمان',
  'Umm Al Quwain': 'أم القيوين',
  'Ras Al Khaimah': 'رأس الخيمة',
  'Fujairah': 'الفجيرة',
  'Al Ain': 'العين',
  'Clear sky': 'سماء صافية',
  'Mainly clear': 'صافٍ غالبًا',
  'Partly cloudy': 'غائم جزئيًا',
  'Cloudy': 'غائم',
  'Fog': 'ضباب',
  'Light drizzle': 'رذاذ خفيف',
  'Drizzle': 'رذاذ',
  'Heavy drizzle': 'رذاذ كثيف',
  'Freezing drizzle': 'رذاذ متجمد',
  'Light rain': 'مطر خفيف',
  'Rain': 'مطر',
  'Heavy rain': 'مطر غزير',
  'Freezing rain': 'مطر متجمد',
  'Light snow': 'ثلج خفيف',
  'Snow': 'ثلج',
  'Heavy snow': 'ثلج كثيف',
  'Snow grains': 'حبيبات ثلج',
  'Rain showers': 'زخات مطر',
  'Heavy showers': 'زخات غزيرة',
  'Snow showers': 'زخات ثلج',
  'Thunderstorm': 'عاصفة رعدية',
  'Thunderstorm with hail': 'عاصفة رعدية مع برد',
  'Unknown': 'غير معروف',
  'Rain likely: roads can flood, so allow extra time for appointments.':
      'المطر محتمل: قد تغمر المياه الطرق، فاترك وقتًا إضافيًا للمواعيد.',
  'Extreme heat: do outdoor errands before 10:00 or after 17:00 and carry water.':
      'حر شديد: أنجز المشاوير الخارجية قبل 10:00 أو بعد 17:00 واحمل الماء.',
  'Very hot: plan outdoor errands and queues for the morning.':
      'حار جدًا: خطط للمشاوير الخارجية والطوابير في الصباح.',
  'Fog: allow extra time on the roads.': 'ضباب: اترك وقتًا إضافيًا على الطرق.',
  'Strong wind: dust is likely outdoors.': 'رياح قوية: الغبار محتمل في الخارج.',
  "UV is very high: shade and sunscreen if you're out at midday.":
      'الأشعة فوق البنفسجية مرتفعة جدًا: الظل وواقي الشمس إن خرجت وقت الظهر.',
  'A good day for errands.': 'يوم مناسب لإنجاز المشاوير.',
  // Navigation and common
  'Daftar': 'دفتر',
  'Home': 'الرئيسية',
  'Documents': 'المستندات',
  'Family': 'العائلة',
  'Privacy': 'الخصوصية',
  'Activity': 'النشاط',
  'Add': 'إضافة',
  'Back': 'العودة',
  'Cancel': 'إلغاء',
  'Copy': 'نسخ',
  'Copied.': 'تم النسخ.',
  'Delete': 'حذف',
  'Edit': 'تعديل',
  'Approve': 'موافقة',
  'Reject': 'رفض',
  'Send': 'إرسال',
  'Share': 'مشاركة',
  'Message': 'رسالة',
  'Name': 'الاسم',
  'Email': 'البريد الإلكتروني',
  'Password': 'كلمة المرور',
  'Title': 'العنوان',
  'Subject': 'الموضوع',
  'Source': 'المصدر',
  'Official source': 'المصدر الرسمي',
  'Try again': 'حاول مرة أخرى',
  'Language': 'اللغة',
  'English': 'English',
  'or': 'أو',
  'Nothing yet.': 'لا شيء بعد.',
  // Document types and relations
  'Emirates ID': 'الهوية الإماراتية',
  'Residence visa': 'تأشيرة الإقامة',
  'Tenancy contract': 'عقد الإيجار',
  'Health insurance': 'التأمين الصحي',
  'Passport': 'جواز السفر',
  'Other document': 'مستند آخر',
  'You': 'أنت',
  'Spouse': 'الزوج / الزوجة',
  'Child': 'ابن / ابنة',
  'Parent': 'أحد الوالدين',
  'Domestic worker': 'عامل منزلي',
  'Other': 'آخر',
  'No expiry date': 'بلا تاريخ انتهاء',
  'Expiry date needed': 'تاريخ الانتهاء مطلوب',
  // Status pills
  'Expired': 'منتهي',
  'Renew now': 'جدّد الآن',
  'Renew soon': 'جدّد قريبًا',
  'Coming up': 'قريبًا',
  'All good': 'كل شيء على ما يرام',
  'Check date': 'تحقق من التاريخ',
  'Proposed': 'مقترح',
  'Approved': 'تمت الموافقة',
  'Rejected': 'مرفوض',
  'Done': 'تم',
  'Rule not yet confirmed': 'القاعدة غير مؤكدة بعد',
  // Home
  'Your renewal plan': 'خطة التجديد',
  'No plan yet': 'لا توجد خطة بعد',
  'Your plan · all decided': 'خطتك · تم البت في كل شيء',
  'Add your documents and Daftar will work out what to renew, and in what order.':
      'أضف مستنداتك وسيحدد دفتر ما يجب تجديده وبأي ترتيب.',
  'Review plan': 'راجع الخطة',
  'No plan yet. Add your documents and Daftar will build one.':
      'لا توجد خطة بعد. أضف مستنداتك وسيُعدّ دفتر خطة لك.',
  'No documents yet.': 'لا توجد مستندات بعد.',
  'No documents yet. Tap + to photograph your Emirates ID, visa, tenancy contract or insurance card.': 'لا توجد مستندات بعد. اضغط + لتصوير هويتك الإماراتية أو التأشيرة أو عقد الإيجار أو بطاقة التأمين.',
  'Ask Daftar': 'اسأل دفتر',
  'Trip check': 'فحص السفر',
  'Renewal fees': 'رسوم التجديد',
  // Add a document
  'Add a document': 'إضافة مستند',
  'Who is this for?': 'لمن هذا المستند؟',
  'Where should it be read?': 'أين تتم قراءته؟',
  'On this phone': 'على هذا الهاتف',
  "On Daftar's server": 'على خادم دفتر',
  'The photo never leaves your phone.': 'لا تغادر الصورة هاتفك أبدًا.',
  'Read on my phone': 'اقرأ على هاتفي',
  'Read documents on our server': 'قراءة المستندات على خادمنا',
  'Upload a PDF instead': 'ارفع ملف PDF بدلًا من ذلك',
  'Type the details instead': 'اكتب التفاصيل بدلًا من ذلك',
  'Your permission is needed': 'نحتاج إلى إذنك',
  'Document details': 'تفاصيل المستند',
  'Type of document': 'نوع المستند',
  'Expiry date': 'تاريخ الانتهاء',
  'Issue date (optional)': 'تاريخ الإصدار (اختياري)',
  'DD/MM/YYYY': 'يوم/شهر/سنة',
  'Faster and better with Arabic. Asks your permission first.':
      'أسرع وأفضل مع العربية. يطلب إذنك أولًا.',
  'Faster and better with Arabic. Off: reading stays on this phone.':
      'أسرع وأفضل مع العربية. عند الإيقاف: تبقى القراءة على هذا الهاتف.',
  // Check one date
  'Check one date': 'تحقق من تاريخ واحد',
  'What we read': 'ما قرأناه',
  'Expiry date as printed (day / month / year)':
      'تاريخ الانتهاء كما هو مطبوع (يوم / شهر / سنة)',
  'Issue date as printed (day / month / year)':
      'تاريخ الإصدار كما هو مطبوع (يوم / شهر / سنة)',
  'Pick from a calendar': 'اختر من التقويم',
  'UAE documents print the day first: 20/01/2027 is 20 January 2027.':
      'تطبع المستندات الإماراتية اليوم أولًا: 20/01/2027 تعني 20 يناير 2027.',
  'Confirm and update my plan': 'تأكيد وتحديث خطتي',
  'Retake the photo': 'أعد التقاط الصورة',
  'This card has no expiry date': 'هذه البطاقة بلا تاريخ انتهاء',
  "We're not sure about the expiry date": 'لسنا متأكدين من تاريخ الانتهاء',
  "We couldn't read the expiry date": 'لم نتمكن من قراءة تاريخ الانتهاء',
  // Documents and conflicts
  "The name on it doesn't match this person: check it's the right person's document.":
      'الاسم على المستند لا يطابق هذا الشخص: تأكد أنه مستند الشخص الصحيح.',
  'Two copies of a document disagree. Keep the right one: neither is in your plan until you do.': 'نسختان من مستند لا تتطابقان. احتفظ بالصحيحة: لن تدخل أي منهما خطتك حتى تفعل.',
  'Keep this one': 'احتفظ بهذه',
  'Kept. Your plan is being updated.': 'تم الحفظ. يجري تحديث خطتك.',
  // Plan
  'Nothing happens until you approve it.': 'لا يحدث شيء حتى توافق عليه.',
  'Nothing is added to your calendar or sent until you approve it.':
      'لا يُضاف شيء إلى تقويمك ولا يُرسل حتى توافق عليه.',
  'Daftar never submits, pays or signs anything. You apply through ICP or GDRFA yourself.': 'دفتر لا يقدّم ولا يدفع ولا يوقّع أي شيء. أنت من يتقدّم بالطلب عبر الهيئة الاتحادية للهوية أو إقامة دبي.',
  'Add to calendar': 'أضف إلى التقويم',
  'I sent it': 'أرسلتها',
  'Edit before you approve': 'عدّل قبل الموافقة',
  'Items, one per line': 'العناصر، عنصر في كل سطر',
  'You send it yourself. Daftar never sends messages for you.':
      'أنت من يرسلها. دفتر لا يرسل الرسائل نيابة عنك أبدًا.',
  'No calendar app found on this phone.': 'لا يوجد تطبيق تقويم على هذا الهاتف.',
  'Form answers': 'إجابات النموذج',
  'Form answers and official link': 'إجابات النموذج والرابط الرسمي',
  'Calendar': 'التقويم',
  'Reminder': 'تذكير',
  'Checklist': 'قائمة تحقق',
  'Message draft': 'مسودة رسالة',
  'Appointment to book': 'موعد للحجز',
  'Copy into the form': 'انسخ إلى النموذج',
  'Apply on the official service': 'قدّم عبر الخدمة الرسمية',
  'Have ready': 'جهّز',
  'If you call': 'إذا اتصلت',
  'Not in Daftar yet': 'غير موجود في دفتر بعد',
  'Official page, checked by Daftar': 'صفحة رسمية تحقق منها دفتر',
  // Family
  'Add a family member': 'إضافة فرد من العائلة',
  'Relation': 'صلة القرابة',
  'Family check': 'فحص العائلة',
  'Needed to plan renewals for your spouse and children.':
      'مطلوب لتخطيط تجديدات زوجك وأطفالك.',
  // Ask
  'Ask about your documents and renewals. Daftar explains; it only acts on steps you approve in your Plan.': 'اسأل عن مستنداتك وتجديداتها. دفتر يشرح، ولا ينفّذ إلا الخطوات التي توافق عليها في خطتك.',
  'Type a question': 'اكتب سؤالًا',
  'Not something Daftar does': 'ليس مما يقوم به دفتر',
  // Trip and fees
  'Before you travel: are passports, visas and IDs valid for the whole trip, and is the time away within the rules?': 'قبل السفر: هل الجوازات والتأشيرات والهويات صالحة طوال الرحلة، وهل مدة الغياب ضمن القواعد؟',
  'Leaving': 'المغادرة',
  'Check my trip': 'افحص رحلتي',
  'Choose date': 'اختر التاريخ',
  'Choose when you leave and when you are back.':
      'اختر موعد المغادرة وموعد العودة.',
  // Activity and permissions
  'Activity: what Daftar did': 'النشاط: ما قام به دفتر',
  'Everything Daftar did for you, and every step you approved. Document contents are never shown here.': 'كل ما قام به دفتر لك، وكل خطوة وافقت عليها. لا تُعرض محتويات المستندات هنا أبدًا.',
  'What Daftar may do': 'ما يُسمح لدفتر بفعله',
  'By default every step waits for your approval. You can let simple, private steps go ahead on their own. This applies to new steps; you can still reject them.': 'افتراضيًا تنتظر كل خطوة موافقتك. يمكنك السماح للخطوات البسيطة والخاصة بالمضي وحدها. ينطبق ذلك على الخطوات الجديدة، ويمكنك رفضها.',
  'Reminders': 'التذكيرات',
  'Only on your phone': 'على هاتفك فقط',
  'Checklists': 'قوائم التحقق',
  'What to have ready': 'ما يجب تجهيزه',
  'Calendar entries': 'مواعيد التقويم',
  'Added to your own calendar': 'تُضاف إلى تقويمك',
  'Messages to anyone else': 'الرسائل إلى أي شخص آخر',
  'Anything that costs money': 'أي شيء يكلّف مالًا',
  'Sharing your documents': 'مشاركة مستنداتك',
  'See everything Daftar did': 'شاهد كل ما قام به دفتر',
  // Privacy
  'Privacy and data': 'الخصوصية والبيانات',
  "Keep family members' documents": 'احتفظ بمستندات أفراد العائلة',
  'Document photos leave your phone only if you allow it below. ID numbers and names never go into our logs.': 'لا تغادر صور المستندات هاتفك إلا إذا سمحت بذلك أدناه. أرقام الهوية والأسماء لا تدخل سجلاتنا أبدًا.',
  'Renewal reminders': 'تذكيرات التجديد',
  'A notification on this phone when a renewal is due. It never shows document numbers or names.': 'إشعار على هذا الهاتف عند حلول موعد التجديد. لا يعرض أبدًا أرقام المستندات أو الأسماء.',
  'Send a test reminder': 'أرسل تذكيرًا تجريبيًا',
  'Sent. It should arrive in a few seconds.': 'تم الإرسال. سيصل خلال ثوانٍ.',
  'Notifications are blocked for Daftar. Allow them in your phone settings.':
      'الإشعارات محظورة لدفتر. اسمح بها من إعدادات هاتفك.',
  'Open Privacy': 'افتح الخصوصية',
  'Open Privacy settings': 'افتح إعدادات الخصوصية',
  'Two-step sign-in': 'تسجيل الدخول بخطوتين',
  'Change password': 'تغيير كلمة المرور',
  'Privacy policy': 'سياسة الخصوصية',
  'Terms of use': 'شروط الاستخدام',
  'Sign out': 'تسجيل الخروج',
  'Delete all my data': 'احذف جميع بياناتي',
  'Delete everything': 'احذف كل شيء',
  'Keep my data': 'احتفظ ببياناتي',
  "Removes your account and all documents, plans and family members from Daftar. This can't be undone.": 'يحذف حسابك وجميع المستندات والخطط وأفراد العائلة من دفتر. لا يمكن التراجع عن ذلك.',
  // Sign in and account
  'Sign in': 'تسجيل الدخول',
  'Create an account': 'إنشاء حساب',
  'New to Daftar?': 'جديد على دفتر؟',
  'Forgot password?': 'نسيت كلمة المرور؟',
  'Forgot your password?': 'نسيت كلمة المرور؟',
  'Back to sign in': 'العودة لتسجيل الدخول',
  'Check your email': 'تحقق من بريدك الإلكتروني',
  'Choose a new password': 'اختر كلمة مرور جديدة',
  'Current password': 'كلمة المرور الحالية',
  'New password': 'كلمة المرور الجديدة',
  'Type it again': 'اكتبها مرة أخرى',
  'Type the password again': 'اكتب كلمة المرور مرة أخرى',
  'Password changed.': 'تم تغيير كلمة المرور.',
  'Your name': 'اسمك',
  'Use another account': 'استخدم حسابًا آخر',
  'By creating an account you agree to the Terms of use and the Privacy policy.':
      'بإنشاء حساب فإنك توافق على شروط الاستخدام وسياسة الخصوصية.',
  'Enter your code': 'أدخل الرمز',
  '6-digit code': 'رمز من 6 أرقام',
  'We ask for a code from your authenticator app.':
      'نطلب رمزًا من تطبيق المصادقة.',
  'Cancel and sign out': 'إلغاء وتسجيل الخروج',
  'Two-step sign-in is on': 'تسجيل الدخول بخطوتين مفعّل',
  'Two-step sign-in is on.': 'تسجيل الدخول بخطوتين مفعّل.',
  'Two-step sign-in is off.': 'تسجيل الدخول بخطوتين متوقف.',
  'Turn off': 'إيقاف',
  'Turn off two-step sign-in?': 'إيقاف تسجيل الدخول بخطوتين؟',
  'Keep it on': 'أبقِه مفعّلًا',
  'Anyone with your password could then open your documents.':
      'عندها يستطيع أي شخص يعرف كلمة مرورك فتح مستنداتك.',
  'Open in authenticator app': 'افتح في تطبيق المصادقة',
  'Copy the key to type it in': 'انسخ المفتاح لكتابته',
  'Key copied.': 'تم نسخ المفتاح.',
  'No authenticator app found. Copy the key.':
      'لم يُعثر على تطبيق مصادقة. انسخ المفتاح.',
};
