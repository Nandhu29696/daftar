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
  // Trip check findings (E-014/E-023): fixed sentences from the API, dates kept as written.
  (
    RegExp(r'^No residence visa in Daftar: add it to check it\.$'),
    (m) => 'لا توجد تأشيرة إقامة في دفتر: أضفها للتحقق منها.',
  ),
  (
    RegExp(r'^No passport in Daftar: add it to check it\.$'),
    (m) => 'لا يوجد جواز سفر في دفتر: أضفه للتحقق منه.',
  ),
  (
    RegExp(
      '^(Emirates ID|Health insurance|Passport) expired on $_date\\.( Renew it before you travel\\.)?\$',
    ),
    (m) =>
        'انتهت صلاحية ${tr(m[1]!)} في ${_arDate(m[2]!)}.${m[3] == null ? '' : _renewFirst}',
  ),
  (
    RegExp(
      '^(Emirates ID|Health insurance|Passport) expires on $_date, before you leave\\.( Renew it before you travel\\.)?\$',
    ),
    (m) =>
        'تنتهي صلاحية ${tr(m[1]!)} في ${_arDate(m[2]!)}، قبل مغادرتك.${m[3] == null ? '' : _renewFirst}',
  ),
  (
    RegExp(
      '^(Emirates ID|Health insurance|Passport) expires on $_date, while you are away\\.( Renew it before you travel\\.)?\$',
    ),
    (m) =>
        'تنتهي صلاحية ${tr(m[1]!)} في ${_arDate(m[2]!)}، أثناء غيابك.${m[3] == null ? '' : _renewFirst}',
  ),
  (
    RegExp('^Passport expires on $_date, during the trip\\.\$'),
    (m) => 'تنتهي صلاحية جواز السفر في ${_arDate(m[1]!)}، أثناء الرحلة.',
  ),
  (
    RegExp(
      '^Residence visa (?:has already expired|expires on $_date), before you are back \\($_date\\)\\..*\$',
    ),
    (m) =>
        '${m[1] == null ? 'انتهت صلاحية تأشيرة الإقامة' : 'تنتهي صلاحية تأشيرة الإقامة في ${_arDate(m[1]!)}'}'
        '، قبل عودتك (${_arDate(m[2]!)}). جدّدها قبل السفر، وإلا قد لا تتمكن من العودة كمقيم.',
  ),
  (
    RegExp(
      '^Passport expires on $_date, less than 6 months after you are back\\..*\$',
    ),
    (m) =>
        'تنتهي صلاحية جواز السفر في ${_arDate(m[1]!)}، أي بعد أقل من 6 أشهر من عودتك. '
        'ترفض دول كثيرة الدخول بأقل من 6 أشهر، ويشترط تجديد الإقامة 6 أشهر.',
  ),
  (
    RegExp('^(Residence visa|Passport) valid until $_date\\.\$'),
    (m) => '${tr(m[1]!)} سارية حتى ${_arDate(m[2]!)}.',
  ),
  (
    RegExp(r'^(\d+) days outside the UAE\. After more than 180 .*$'),
    (m) =>
        '${m[1]} يومًا خارج الإمارات. بعد أكثر من 180 يومًا متتالية تسقط الإقامة '
        '(باستثناء الإقامة الذهبية). خارج دبي يمكن طلب إذن بالبقاء مدة أطول من الخارج.',
  ),
  (
    RegExp(r'^(\d+) days outside the UAE: close to .*$'),
    (m) =>
        '${m[1]} يومًا خارج الإمارات: قريب من حد 180 يومًا الذي تسقط بعده الإقامة.',
  ),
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

/// "12 Dec 2026" as the API writes it, with the month in Arabic.
const _date = r'(\d{1,2} [A-Z][a-z]{2} \d{4})';
const _renewFirst = ' جدّده قبل السفر.';
const _arMonths = {
  'Jan': 'يناير',
  'Feb': 'فبراير',
  'Mar': 'مارس',
  'Apr': 'أبريل',
  'May': 'مايو',
  'Jun': 'يونيو',
  'Jul': 'يوليو',
  'Aug': 'أغسطس',
  'Sep': 'سبتمبر',
  'Oct': 'أكتوبر',
  'Nov': 'نوفمبر',
  'Dec': 'ديسمبر',
};

String _arDate(String d) {
  final p = d.split(' ');
  return p.length == 3 ? '${p[0]} ${_arMonths[p[1]] ?? p[1]} ${p[2]}' : d;
}

const _ar = <String, String>{
  'Everyone travelling': 'جميع المسافرين',
  // E-024 clearer UI
  'How Daftar works': 'كيف يعمل دفتر',
  'Add your documents': 'أضف مستنداتك',
  'Photograph your Emirates ID, visa, passport, tenancy contract or insurance card. Daftar reads the dates and asks you when it isn’t sure.': 'صوّر الهوية الإماراتية أو التأشيرة أو جواز السفر أو عقد الإيجار أو بطاقة التأمين. يقرأ دفتر التواريخ ويسألك حين لا يكون متأكدًا.',
  'Get a plan in the right order': 'احصل على خطة بالترتيب الصحيح',
  'Daftar orders your renewals by the official rules (for example, the visa before the Emirates ID) and reminds you before each deadline. Planning a trip? It checks your documents and the weather there.': 'يرتّب دفتر تجديداتك وفق القواعد الرسمية (مثلًا التأشيرة قبل الهوية الإماراتية) ويذكّرك قبل كل موعد. تخطط لرحلة؟ يتحقق من مستنداتك والطقس هناك.',
  'You stay in control': 'القرار بيدك',
  'Nothing is added to your calendar, sent or shared until you approve it. Daftar never pays, signs or applies for anything: you do that on the official sites.': 'لا يُضاف شيء إلى تقويمك ولا يُرسل ولا يُشارك قبل موافقتك. دفتر لا يدفع ولا يوقّع ولا يقدّم أي طلب: أنت تفعل ذلك في المواقع الرسمية.',
  'Skip': 'تخطَّ',
  'Next': 'التالي',
  'Get started': 'ابدأ',
  'Renew or check these soon.': 'جدّد هذه أو تحقق منها قريبًا.',
  'Nothing to do for these yet.': 'لا شيء مطلوب لهذه بعد.',
  'Daftar orders renewals by the official rules.':
      'يرتّب دفتر التجديدات وفق القواعد الرسمية.',
  'Nothing happens until you approve it.': 'لا يحدث شيء قبل موافقتك.',
  'How this plan works': 'كيف تعمل هذه الخطة',
  'The steps are in the order the official rules require. Do step 1 first.':
      'الخطوات مرتبة كما تتطلب القواعد الرسمية. ابدأ بالخطوة 1.',
  'Each step has small actions. Approve the ones you want, edit or reject the rest.':
      'لكل خطوة إجراءات صغيرة. وافق على ما تريد، وعدّل الباقي أو ارفضه.',
  'decided': 'تم البتّ',
  'If you approve: a calendar entry reminds you to book the appointment.':
      'إن وافقت: يذكّرك موعد في التقويم بحجز الموعد.',
  'If you approve: this date goes into your calendar.':
      'إن وافقت: يُضاف هذا التاريخ إلى تقويمك.',
  'If you approve: Daftar reminds you on this date.':
      'إن وافقت: يذكّرك دفتر في هذا التاريخ.',
  'If you approve: you get this checklist to tick off.':
      'إن وافقت: تحصل على قائمة التحقق هذه لتعلّم عليها.',
  'If you approve: you get this message to copy and send yourself.':
      'إن وافقت: تحصل على هذه الرسالة لتنسخها وترسلها بنفسك.',
  'If you approve: Daftar adds this to your plan.':
      'إن وافقت: يضيف دفتر هذا إلى خطتك.',
  'Calendar entry': 'موعد في التقويم',
  // E-023 trips
  'Trips': 'الرحلات',
  'Trip': 'رحلة',
  'Next trip': 'الرحلة القادمة',
  'Plan a trip': 'خطط لرحلة',
  'No trips yet. Tap Plan a trip to start.':
      'لا توجد رحلات بعد. اضغط «خطط لرحلة» للبدء.',
  'How trip plans work': 'كيف تعمل خطط الرحلات',
  'Daftar checks everyone’s visa, passport and Emirates ID for your dates, using the official rules.': 'يتحقق دفتر من التأشيرة وجواز السفر والهوية الإماراتية لكل مسافر في تواريخك، وفق القواعد الرسمية.',
  'It shows the weather at your destination.': 'ويعرض الطقس في وجهتك.',
  'It writes a day-by-day plan, a packing list and things to do before you leave.':
      'ويكتب خطة يومًا بيوم وقائمة أمتعة وما يجب فعله قبل المغادرة.',
  'You approve it or ask for changes. Nothing is booked or paid.':
      'أنت توافق عليها أو تطلب تعديلات. لا يُحجز أو يُدفع أي شيء.',
  'Approved': 'تمت الموافقة',
  'Waiting for your approval': 'بانتظار موافقتك',
  "Don't travel yet": 'لا تسافر بعد',
  'Sort out the item marked in red first.':
      'عالج البند المعلَّم بالأحمر أولًا.',
  'Check before you go': 'تحقق قبل السفر',
  'Your documents allow the trip, but look at the warnings.':
      'مستنداتك تسمح بالرحلة، لكن انظر في التنبيهات.',
  'Ready to travel': 'جاهز للسفر',
  'Everyone’s documents cover the whole trip.':
      'مستندات الجميع تغطي الرحلة كاملة.',
  'night': 'ليلة',
  'nights': 'ليالٍ',
  '1. Where are you going?': '1. إلى أين تسافر؟',
  '2. When?': '2. متى؟',
  '3. Who is travelling?': '3. من سيسافر؟',
  '3. What is the trip for? (optional)': '3. ما غرض الرحلة؟ (اختياري)',
  '4. What is the trip for? (optional)': '4. ما غرض الرحلة؟ (اختياري)',
  'City, e.g. London': 'المدينة، مثل لندن',
  'Change': 'تغيير',
  'Leaving': 'المغادرة',
  'Leaving on': 'تاريخ المغادرة',
  'Back on': 'تاريخ العودة',
  'Choose date': 'اختر التاريخ',
  'e.g. family visit, holiday, work': 'مثل: زيارة عائلية، إجازة، عمل',
  'Make my trip plan': 'أعدّ خطة رحلتي',
  'Checking documents and weather…': 'جارٍ التحقق من المستندات والطقس…',
  'Daftar never books or pays for anything. You approve the plan or ask for changes.':
      'دفتر لا يحجز ولا يدفع أي شيء. أنت توافق على الخطة أو تطلب تعديلات.',
  'Choose where you are going.': 'اختر وجهتك.',
  'Choose when you leave and when you are back.':
      'اختر تاريخ المغادرة وتاريخ العودة.',
  'Choose who is travelling.': 'اختر من سيسافر.',
  'What should change?': 'ما الذي يجب تغييره؟',
  'e.g. fewer activities, more time with family, a day trip':
      'مثل: أنشطة أقل، وقت أطول مع العائلة، رحلة ليوم واحد',
  'Rewrite plan': 'أعد كتابة الخطة',
  'Plan rewritten. Approve it when it looks right.':
      'أُعيدت كتابة الخطة. وافق عليها حين تناسبك.',
  'Delete this trip?': 'حذف هذه الرحلة؟',
  'The plan is removed from Daftar.': 'ستُحذف الخطة من دفتر.',
  'Delete trip': 'حذف الرحلة',
  'Ask for changes': 'اطلب تعديلات',
  'Approve plan': 'وافق على الخطة',
  'Trip plan approved. Nothing has been booked.':
      'تمت الموافقة على خطة الرحلة. لم يُحجز أي شيء.',
  'Documents that are fine for this trip:': 'المستندات السليمة لهذه الرحلة:',
  'Weather in': 'الطقس في',
  'More days appear as the trip gets closer.':
      'تظهر أيام أكثر مع اقتراب موعد الرحلة.',
  'The forecast is not available right now.': 'التوقعات غير متاحة الآن.',
  'The forecast is available from': 'تتوفر التوقعات ابتداءً من',
  'Your plan': 'خطتك',
  'A short plan written from your documents and the forecast. For a day-by-day plan, turn on server processing in Privacy, then tap Ask for changes.': 'خطة قصيرة مكتوبة من مستنداتك والتوقعات. لخطة يومًا بيوم، فعّل المعالجة على الخادم في الخصوصية ثم اضغط «اطلب تعديلات».',
  'Packing list': 'قائمة الأمتعة',
  'Before you leave': 'قبل أن تغادر',
  'Daftar never books or pays for anything.': 'دفتر لا يحجز ولا يدفع أي شيء.',
  'Travel day': 'يوم السفر',
  'Back to the UAE': 'العودة إلى الإمارات',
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
  'Check my trip': 'افحص رحلتي',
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
