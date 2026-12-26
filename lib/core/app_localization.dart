import 'package:flutter/widgets.dart';

/// App localization for English, Urdu, Arabic and Turkish.
///
/// UI strings are written in English in the source and translated at
/// display time with `'Home'.tr`. A string with no entry falls back to
/// the English source, so untranslated surfaces stay readable instead
/// of showing a key. The selected language is kept in AppState and
/// persisted on the user's Firestore profile (settings.language).
class AppStrings {
  AppStrings._();

  static const List<String> supported = [
    'English',
    'Urdu',
    'Arabic',
    'Turkish',
  ];

  static String language = 'English';

  static void setLanguage(String value) {
    language = supported.contains(value) ? value : 'English';
  }

  static Locale get locale => switch (language) {
    'Urdu' => const Locale('ur'),
    'Arabic' => const Locale('ar'),
    'Turkish' => const Locale('tr'),
    _ => const Locale('en'),
  };

  static const List<Locale> supportedLocales = [
    Locale('en'),
    Locale('ur'),
    Locale('ar'),
    Locale('tr'),
  ];

  static bool get isRtl => language == 'Urdu' || language == 'Arabic';

  static TextDirection get textDirection =>
      isRtl ? TextDirection.rtl : TextDirection.ltr;

  /// Native display name for a stored language value.
  static String nativeName(String value) => switch (value) {
    'Urdu' => 'اردو',
    'Arabic' => 'العربية',
    'Turkish' => 'Türkçe',
    _ => 'English',
  };

  static String t(String english) {
    final entry = _table[english];
    if (entry == null) return english;
    return switch (language) {
      'Urdu' => entry[0],
      'Arabic' => entry[1],
      'Turkish' => entry[2],
      _ => english,
    };
  }

  // English source -> [Urdu, Arabic, Turkish]
  static const Map<String, List<String>> _table = {
    // Bottom navigation and common actions
    'Home': ['ہوم', 'الرئيسية', 'Ana Sayfa'],
    'Game': ['گیم', 'اللعبة', 'Oyun'],
    'Games': ['گیمز', 'الألعاب', 'Oyunlar'],
    'Create': ['بنائیں', 'إنشاء', 'Oluştur'],
    'Message': ['پیغام', 'الرسائل', 'Mesaj'],
    'Messages': ['پیغامات', 'الرسائل', 'Mesajlar'],
    'Me': ['میں', 'أنا', 'Ben'],
    'Cancel': ['منسوخ کریں', 'إلغاء', 'İptal'],
    'Close': ['بند کریں', 'إغلاق', 'Kapat'],
    'Confirm': ['تصدیق کریں', 'تأكيد', 'Onayla'],
    'Save': ['محفوظ کریں', 'حفظ', 'Kaydet'],
    'Delete': ['حذف کریں', 'حذف', 'Sil'],
    'Edit': ['ترمیم کریں', 'تعديل', 'Düzenle'],
    'Search': ['تلاش کریں', 'بحث', 'Ara'],
    'Back': ['واپس', 'رجوع', 'Geri'],
    'Next': ['اگلا', 'التالي', 'İleri'],
    'Done': ['ہو گیا', 'تم', 'Tamam'],
    'Yes': ['ہاں', 'نعم', 'Evet'],
    'No': ['نہیں', 'لا', 'Hayır'],
    'On': ['آن', 'تشغيل', 'Açık'],
    'Off': ['آف', 'إيقاف', 'Kapalı'],
    'Add': ['شامل کریں', 'إضافة', 'Ekle'],
    'Remove': ['ہٹائیں', 'إزالة', 'Kaldır'],
    'Send': ['بھیجیں', 'إرسال', 'Gönder'],
    'Join': ['شامل ہوں', 'انضمام', 'Katıl'],
    'Got it': ['سمجھ گیا', 'فهمت', 'Anladım'],
    'See All': ['سب دیکھیں', 'عرض الكل', 'Tümünü Gör'],
    'Language changed': [
      'زبان تبدیل ہو گئی',
      'تم تغيير اللغة',
      'Dil değiştirildi',
    ],
    'Tap to return to the room': [
      'کمرے میں واپس جانے کے لیے ٹیپ کریں',
      'اضغط للعودة إلى الغرفة',
      'Odaya dönmek için dokunun',
    ],

    // Home
    'Welcome back': ['خوش آمدید', 'مرحباً بعودتك', 'Tekrar hoş geldiniz'],
    'Search rooms, users...': [
      'کمرے، صارفین تلاش کریں...',
      'ابحث عن الغرف والمستخدمين...',
      'Oda, kullanıcı ara...',
    ],
    'My': ['میرے', 'غرفي', 'Benim'],
    'Popular': ['مقبول', 'الأكثر رواجاً', 'Popüler'],
    'New': ['نئے', 'جديد', 'Yeni'],
    'Hot': ['گرم', 'رائج', 'Sıcak'],
    'Create room': ['کمرہ بنائیں', 'إنشاء غرفة', 'Oda oluştur'],
    'Global Room': ['عالمی کمرہ', 'الغرفة العالمية', 'Küresel Oda'],
    'Announcement': ['اعلان', 'إعلان', 'Duyuru'],
    'Room ranking': ['کمرے کی درجہ بندی', 'ترتيب الغرف', 'Oda sıralaması'],
    'CP ranking': ['CP درجہ بندی', 'ترتيب CP', 'CP sıralaması'],
    'Family ranking': [
      'خاندان کی درجہ بندی',
      'ترتيب العائلات',
      'Aile sıralaması',
    ],
    'No rooms yet': ['ابھی کوئی کمرہ نہیں', 'لا توجد غرف بعد', 'Henüz oda yok'],
    'No rooms here yet': [
      'یہاں ابھی کوئی کمرہ نہیں',
      'لا توجد غرف هنا بعد',
      'Burada henüz oda yok',
    ],
    'Rooms could not load': [
      'کمرے لوڈ نہیں ہو سکے',
      'تعذر تحميل الغرف',
      'Odalar yüklenemedi',
    ],
    'Follow hosts or create your first room.': [
      'میزبانوں کو فالو کریں یا اپنا پہلا کمرہ بنائیں۔',
      'تابع المضيفين أو أنشئ غرفتك الأولى.',
      'Yayıncıları takip edin veya ilk odanızı oluşturun.',
    ],
    'No live rooms yet. Create the first room.': [
      'ابھی کوئی لائیو کمرہ نہیں۔ پہلا کمرہ بنائیں۔',
      'لا توجد غرف مباشرة بعد. أنشئ الغرفة الأولى.',
      'Henüz canlı oda yok. İlk odayı oluşturun.',
    ],
    'No CP yet': ['ابھی کوئی CP نہیں', 'لا يوجد CP بعد', 'Henüz CP yok'],
    'No family yet': [
      'ابھی کوئی خاندان نہیں',
      'لا توجد عائلة بعد',
      'Henüz aile yok',
    ],
    'No members yet': [
      'ابھی کوئی رکن نہیں',
      'لا يوجد أعضاء بعد',
      'Henüz üye yok',
    ],
    'Rooms': ['کمرے', 'الغرف', 'Odalar'],
    'Refreshed': ['تازہ ہو گیا', 'تم التحديث', 'Yenilendi'],

    // Me / profile
    'Host center': ['میزبان مرکز', 'مركز المضيف', 'Yayıncı merkezi'],
    'Agency center': ['ایجنسی مرکز', 'مركز الوكالة', 'Ajans merkezi'],
    'Upload room theme': [
      'کمرے کی تھیم اپ لوڈ کریں',
      'رفع سمة الغرفة',
      'Oda temasını yükle',
    ],
    'Medal gallery': ['تمغوں کی گیلری', 'معرض الميداليات', 'Madalya galerisi'],
    'Store': ['اسٹور', 'المتجر', 'Mağaza'],
    'My dress': ['میرا لباس', 'ملابسي', 'Kıyafetim'],
    'Family': ['خاندان', 'العائلة', 'Aile'],
    'Level': ['لیول', 'المستوى', 'Seviye'],
    'Transfer songs': ['گانے منتقل کریں', 'نقل الأغاني', 'Şarkıları aktar'],
    'Community': ['کمیونٹی', 'المجتمع', 'Topluluk'],
    'Moments': ['لمحات', 'اللحظات', 'Anlar'],
    'Setting': ['سیٹنگ', 'الإعدادات', 'Ayarlar'],
    'Settings': ['سیٹنگز', 'الإعدادات', 'Ayarlar'],
    'Balance': ['بیلنس', 'الرصيد', 'Bakiye'],
    'Withdraw': ['رقم نکالیں', 'سحب', 'Para çek'],
    'Edit profile': [
      'پروفائل میں ترمیم',
      'تعديل الملف الشخصي',
      'Profili düzenle',
    ],
    'Fans': ['مداح', 'المعجبون', 'Hayranlar'],
    'Follow': ['فالو کریں', 'متابعة', 'Takip et'],
    'Following': ['فالو کر رہے ہیں', 'يتابع', 'Takip ediliyor'],
    'Friends': ['دوست', 'الأصدقاء', 'Arkadaşlar'],
    'Visitors': ['زائرین', 'الزوار', 'Ziyaretçiler'],
    'Profile': ['پروفائل', 'الملف الشخصي', 'Profil'],
    'Chat': ['چیٹ', 'الدردشة', 'Sohbet'],
    'Gift': ['تحفہ', 'هدية', 'Hediye'],
    'Tasks and check-in': [
      'ٹاسک اور چیک ان',
      'المهام وتسجيل الدخول اليومي',
      'Görevler ve günlük giriş',
    ],
    'Feedback & Help': [
      'رائے اور مدد',
      'الملاحظات والمساعدة',
      'Geri bildirim ve Yardım',
    ],
    'Coin Seller Panel': [
      'کوائن سیلر پینل',
      'لوحة بائع العملات',
      'Coin Satıcı Paneli',
    ],
    'Global Manager Panel': [
      'گلوبل مینیجر پینل',
      'لوحة المدير العام',
      'Küresel Yönetici Paneli',
    ],
    'Manager Panel': ['مینیجر پینل', 'لوحة المدير', 'Yönetici Paneli'],
    'Super Admin panel': [
      'سپر ایڈمن پینل',
      'لوحة المشرف العام',
      'Süper Admin paneli',
    ],
    'Admin Center': ['ایڈمن مرکز', 'مركز المشرف', 'Admin Merkezi'],
    'BD Center': ['BD مرکز', 'مركز BD', 'BD Merkezi'],
    'Choose profile photo': [
      'پروفائل تصویر منتخب کریں',
      'اختر صورة الملف الشخصي',
      'Profil fotoğrafı seç',
    ],
    'Remove profile photo': [
      'پروفائل تصویر ہٹائیں',
      'إزالة صورة الملف الشخصي',
      'Profil fotoğrafını kaldır',
    ],
    'Profile photo updated': [
      'پروفائل تصویر اپ ڈیٹ ہو گئی',
      'تم تحديث صورة الملف الشخصي',
      'Profil fotoğrafı güncellendi',
    ],
    'Profile photo removed': [
      'پروفائل تصویر ہٹا دی گئی',
      'تمت إزالة صورة الملف الشخصي',
      'Profil fotoğrafı kaldırıldı',
    ],
    'ID copied': ['ID کاپی ہو گئی', 'تم نسخ المعرف', 'ID kopyalandı'],
    'No family': ['کوئی خاندان نہیں', 'لا توجد عائلة', 'Aile yok'],

    // Login / signup
    'Email': ['ای میل', 'البريد الإلكتروني', 'E-posta'],
    'Password': ['پاس ورڈ', 'كلمة المرور', 'Şifre'],
    'At least 6 characters': [
      'کم از کم 6 حروف',
      '6 أحرف على الأقل',
      'En az 6 karakter',
    ],
    'Show password': ['پاس ورڈ دکھائیں', 'إظهار كلمة المرور', 'Şifreyi göster'],
    'Hide password': ['پاس ورڈ چھپائیں', 'إخفاء كلمة المرور', 'Şifreyi gizle'],
    'Forgot password?': [
      'پاس ورڈ بھول گئے؟',
      'نسيت كلمة المرور؟',
      'Şifrenizi mi unuttunuz?',
    ],
    'Log in': ['لاگ ان کریں', 'تسجيل الدخول', 'Giriş yap'],
    'Sign up': ['سائن اپ کریں', 'إنشاء حساب', 'Kayıt ol'],
    'Create account': ['اکاؤنٹ بنائیں', 'إنشاء حساب', 'Hesap oluştur'],
    'Please wait...': [
      'براہ کرم انتظار کریں...',
      'يرجى الانتظار...',
      'Lütfen bekleyin...',
    ],
    'Continue with Google': [
      'Google کے ساتھ جاری رکھیں',
      'المتابعة مع Google',
      'Google ile devam et',
    ],
    'Continue with Facebook': [
      'Facebook کے ساتھ جاری رکھیں',
      'المتابعة مع Facebook',
      'Facebook ile devam et',
    ],
    'Continue as guest': [
      'مہمان کے طور پر جاری رکھیں',
      'المتابعة كضيف',
      'Misafir olarak devam et',
    ],
    'Contact Manager': [
      'مینیجر سے رابطہ کریں',
      'الاتصال بالمدير',
      'Yöneticiyle iletişim',
    ],
    'Welcome to Mini Voice Party': [
      'Mini Voice Party میں خوش آمدید',
      'مرحباً بك في Mini Voice Party',
      'Mini Voice Party\'ye hoş geldiniz',
    ],
    'Create your account to join live voice rooms.': [
      'لائیو وائس کمروں میں شامل ہونے کے لیے اکاؤنٹ بنائیں۔',
      'أنشئ حسابك للانضمام إلى غرف الصوت المباشرة.',
      'Canlı ses odalarına katılmak için hesabınızı oluşturun.',
    ],
    'I agree to the Terms of Service and Privacy Policy.': [
      'میں شرائطِ خدمت اور رازداری کی پالیسی سے متفق ہوں۔',
      'أوافق على شروط الخدمة وسياسة الخصوصية.',
      'Hizmet Şartlarını ve Gizlilik Politikasını kabul ediyorum.',
    ],
    'Accept the terms to continue.': [
      'جاری رکھنے کے لیے شرائط قبول کریں۔',
      'اقبل الشروط للمتابعة.',
      'Devam etmek için şartları kabul edin.',
    ],
    'Enter a valid email address.': [
      'درست ای میل درج کریں۔',
      'أدخل بريداً إلكترونياً صحيحاً.',
      'Geçerli bir e-posta girin.',
    ],
    'Enter your email first.': [
      'پہلے اپنا ای میل درج کریں۔',
      'أدخل بريدك الإلكتروني أولاً.',
      'Önce e-postanızı girin.',
    ],
    'Password reset email sent.': [
      'پاس ورڈ ری سیٹ ای میل بھیج دی گئی۔',
      'تم إرسال بريد إعادة تعيين كلمة المرور.',
      'Şifre sıfırlama e-postası gönderildi.',
    ],

    // Settings
    'Apply to be agency': [
      'ایجنسی بننے کی درخواست',
      'التقدم لتصبح وكالة',
      'Ajans olmak için başvur',
    ],
    'Apply to be Agency': [
      'ایجنسی بننے کی درخواست',
      'التقدم لتصبح وكالة',
      'Ajans olmak için başvur',
    ],
    'Apply to be BD': [
      'BD بننے کی درخواست',
      'التقدم لتصبح BD',
      'BD olmak için başvur',
    ],
    'Language': ['زبان', 'اللغة', 'Dil'],
    'Privacy Settings': [
      'رازداری کی سیٹنگز',
      'إعدادات الخصوصية',
      'Gizlilik Ayarları',
    ],
    'Media & Playback': [
      'میڈیا اور پلے بیک',
      'الوسائط والتشغيل',
      'Medya ve Oynatma',
    ],
    'Admin of room': ['کمرے کا ایڈمن', 'مشرف الغرفة', 'Oda admini'],
    'Block List': ['بلاک فہرست', 'قائمة الحظر', 'Engelleme Listesi'],
    'Clean Cache': ['کیش صاف کریں', 'مسح ذاكرة التخزين', 'Önbelleği Temizle'],
    'Cleaned': ['صاف ہو گیا', 'تم المسح', 'Temizlendi'],
    'Images': ['تصاویر', 'الصور', 'Resimler'],
    'Image cache is already clean': [
      'تصاویر کا کیش پہلے ہی صاف ہے',
      'ذاكرة الصور نظيفة بالفعل',
      'Resim önbelleği zaten temiz',
    ],
    'Image cache cleaned': [
      'تصاویر کا کیش صاف ہو گیا',
      'تم مسح ذاكرة الصور',
      'Resim önbelleği temizlendi',
    ],
    'Destroy account': ['اکاؤنٹ ختم کریں', 'حذف الحساب', 'Hesabı yok et'],
    'Destroy account?': [
      'اکاؤنٹ ختم کریں؟',
      'حذف الحساب؟',
      'Hesap yok edilsin mi?',
    ],
    'Destroy': ['ختم کریں', 'حذف', 'Yok et'],
    'Account destroyed': [
      'اکاؤنٹ ختم ہو گیا',
      'تم حذف الحساب',
      'Hesap yok edildi',
    ],
    'This deletes your login and profile. Some records may remain for safety and accounting. It cannot be undone.': [
      'اس سے آپ کا لاگ ان اور پروفائل حذف ہو جائے گا۔ حفاظت اور حساب کتاب کے لیے کچھ ریکارڈ رہ سکتے ہیں۔ یہ واپس نہیں ہو سکتا۔',
      'سيؤدي هذا إلى حذف تسجيل الدخول وملفك الشخصي. قد تبقى بعض السجلات للسلامة والمحاسبة. لا يمكن التراجع عن هذا.',
      'Bu, girişinizi ve profilinizi siler. Güvenlik ve muhasebe için bazı kayıtlar kalabilir. Geri alınamaz.',
    ],
    'Privacy policy': [
      'رازداری کی پالیسی',
      'سياسة الخصوصية',
      'Gizlilik politikası',
    ],
    'Upload sounds logs': [
      'آواز کے لاگز اپ لوڈ کریں',
      'رفع سجلات الصوت',
      'Ses kayıtlarını yükle',
    ],
    'About us': ['ہمارے بارے میں', 'من نحن', 'Hakkımızda'],
    'Community guidelines': [
      'کمیونٹی رہنما اصول',
      'إرشادات المجتمع',
      'Topluluk kuralları',
    ],
    'Terms of use': ['استعمال کی شرائط', 'شروط الاستخدام', 'Kullanım şartları'],
    'Help and support': [
      'مدد اور تعاون',
      'المساعدة والدعم',
      'Yardım ve destek',
    ],
    'Log out': ['لاگ آؤٹ کریں', 'تسجيل الخروج', 'Çıkış yap'],
    'Are you sure you want to do this?': [
      'کیا آپ واقعی یہ کرنا چاہتے ہیں؟',
      'هل أنت متأكد أنك تريد القيام بذلك؟',
      'Bunu yapmak istediğinizden emin misiniz?',
    ],
    'Applied': ['درخواست دے دی', 'تم التقديم', 'Başvuruldu'],
    'Invitation Code': ['دعوتی کوڈ', 'رمز الدعوة', 'Davet Kodu'],
    'Please input code': [
      'براہ کرم کوڈ درج کریں',
      'يرجى إدخال الرمز',
      'Lütfen kodu girin',
    ],
    'No code? Ask your agency or BD contact for an invitation code. Your application is reviewed by the Mini Voice Party team.': [
      'کوڈ نہیں ہے؟ اپنی ایجنسی یا BD رابطے سے دعوتی کوڈ مانگیں۔ آپ کی درخواست Mini Voice Party ٹیم دیکھے گی۔',
      'لا يوجد رمز؟ اطلب رمز دعوة من وكالتك أو جهة اتصال BD. تتم مراجعة طلبك من قبل فريق Mini Voice Party.',
      'Kodunuz yok mu? Ajansınızdan veya BD kişinizden davet kodu isteyin. Başvurunuz Mini Voice Party ekibi tarafından incelenir.',
    ],
    'Tell us about your agency. The Mini Voice Party team will review your application.': [
      'اپنی ایجنسی کے بارے میں بتائیں۔ Mini Voice Party ٹیم آپ کی درخواست دیکھے گی۔',
      'أخبرنا عن وكالتك. سيراجع فريق Mini Voice Party طلبك.',
      'Ajansınızdan bahsedin. Mini Voice Party ekibi başvurunuzu inceleyecek.',
    ],
    'Apply to grow and support hosts as a business developer.': [
      'بزنس ڈویلپر کے طور پر میزبانوں کی مدد اور ترقی کے لیے درخواست دیں۔',
      'تقدم للنمو ودعم المضيفين كمطور أعمال.',
      'İş geliştirici olarak yayıncıları büyütmek ve desteklemek için başvurun.',
    ],
    'Full name': ['پورا نام', 'الاسم الكامل', 'Ad soyad'],
    'Phone / WhatsApp number': [
      'فون / واٹس ایپ نمبر',
      'رقم الهاتف / واتساب',
      'Telefon / WhatsApp numarası',
    ],
    'Agency name': ['ایجنسی کا نام', 'اسم الوكالة', 'Ajans adı'],
    'Submit application': [
      'درخواست جمع کریں',
      'إرسال الطلب',
      'Başvuruyu gönder',
    ],
    'Enter your full name.': [
      'اپنا پورا نام درج کریں۔',
      'أدخل اسمك الكامل.',
      'Adınızı soyadınızı girin.',
    ],
    'Enter a valid phone number.': [
      'درست فون نمبر درج کریں۔',
      'أدخل رقم هاتف صحيحاً.',
      'Geçerli bir telefon numarası girin.',
    ],
    'Enter your agency name.': [
      'اپنی ایجنسی کا نام درج کریں۔',
      'أدخل اسم وكالتك.',
      'Ajans adınızı girin.',
    ],
    'Sign in to submit an application.': [
      'درخواست جمع کرنے کے لیے لاگ ان کریں۔',
      'سجل الدخول لإرسال الطلب.',
      'Başvuru göndermek için giriş yapın.',
    ],
    'Application submitted. The Mini Voice Party team will review it.': [
      'درخواست جمع ہو گئی۔ Mini Voice Party ٹیم اسے دیکھے گی۔',
      'تم إرسال الطلب. سيراجعه فريق Mini Voice Party.',
      'Başvuru gönderildi. Mini Voice Party ekibi inceleyecek.',
    ],
    'Application could not submit. Check internet and try again.': [
      'درخواست جمع نہیں ہو سکی۔ انٹرنیٹ چیک کر کے دوبارہ کوشش کریں۔',
      'تعذر إرسال الطلب. تحقق من الإنترنت وحاول مرة أخرى.',
      'Başvuru gönderilemedi. İnterneti kontrol edip tekrar deneyin.',
    ],
    'Room admins can help manage seats, chat and room order in your room.': [
      'کمرے کے ایڈمن آپ کے کمرے میں سیٹیں، چیٹ اور نظم سنبھالنے میں مدد کر سکتے ہیں۔',
      'يمكن لمشرفي الغرفة المساعدة في إدارة المقاعد والدردشة ونظام الغرفة.',
      'Oda adminleri odanızda koltukları, sohbeti ve düzeni yönetmeye yardım edebilir.',
    ],
    'Open your own room first. Room admins are added from the people inside your room.': [
      'پہلے اپنا کمرہ کھولیں۔ کمرے کے ایڈمن آپ کے کمرے کے اندر موجود لوگوں میں سے بنائے جاتے ہیں۔',
      'افتح غرفتك أولاً. تتم إضافة مشرفي الغرفة من الأشخاص داخل غرفتك.',
      'Önce kendi odanızı açın. Oda adminleri odanızdaki kişilerden eklenir.',
    ],
    'Only the room host can add or remove room admins.': [
      'صرف کمرے کا میزبان ایڈمن شامل یا ہٹا سکتا ہے۔',
      'يمكن لمضيف الغرفة فقط إضافة أو إزالة مشرفي الغرفة.',
      'Oda adminlerini yalnızca oda sahibi ekleyip kaldırabilir.',
    ],
    'Current admins': ['موجودہ ایڈمن', 'المشرفون الحاليون', 'Mevcut adminler'],
    'No room admins yet.': [
      'ابھی کوئی کمرہ ایڈمن نہیں۔',
      'لا يوجد مشرفو غرفة بعد.',
      'Henüz oda admini yok.',
    ],
    'Add admin': ['ایڈمن شامل کریں', 'إضافة مشرف', 'Admin ekle'],
    'No other people are in your room right now.': [
      'اس وقت آپ کے کمرے میں کوئی اور نہیں ہے۔',
      'لا يوجد أشخاص آخرون في غرفتك الآن.',
      'Şu anda odanızda başka kimse yok.',
    ],
    'Room admin could not be updated. Please check your internet connection and try again.': [
      'کمرہ ایڈمن اپ ڈیٹ نہیں ہو سکا۔ براہ کرم اپنا انٹرنیٹ کنکشن چیک کر کے دوبارہ کوشش کریں۔',
      'تعذر تحديث مشرف الغرفة. يرجى التحقق من اتصالك بالإنترنت والمحاولة مرة أخرى.',
      'Oda admini güncellenemedi. Lütfen internet bağlantınızı kontrol edip tekrar deneyin.',
    ],
    'Sign in first so the team can check your sound issue.': [
      'پہلے لاگ ان کریں تاکہ ٹیم آپ کا آواز کا مسئلہ دیکھ سکے۔',
      'سجل الدخول أولاً حتى يتمكن الفريق من فحص مشكلة الصوت.',
      'Ekibin ses sorununuzu kontrol edebilmesi için önce giriş yapın.',
    ],
    'Sending sound report...': [
      'آواز کی رپورٹ بھیجی جا رہی ہے...',
      'جارٍ إرسال تقرير الصوت...',
      'Ses raporu gönderiliyor...',
    ],
    'Sound report sent to the Mini Voice Party team': [
      'آواز کی رپورٹ Mini Voice Party ٹیم کو بھیج دی گئی',
      'تم إرسال تقرير الصوت إلى فريق Mini Voice Party',
      'Ses raporu Mini Voice Party ekibine gönderildi',
    ],
    'Sound report could not send. Check internet and try again.': [
      'آواز کی رپورٹ نہیں بھیجی جا سکی۔ انٹرنیٹ چیک کر کے دوبارہ کوشش کریں۔',
      'تعذر إرسال تقرير الصوت. تحقق من الإنترنت وحاول مرة أخرى.',
      'Ses raporu gönderilemedi. İnterneti kontrol edip tekrar deneyin.',
    ],
    'About Mini Voice Party': [
      'Mini Voice Party کے بارے میں',
      'حول Mini Voice Party',
      'Mini Voice Party Hakkında',
    ],
    'Log out of Mini Voice Party?': [
      'Mini Voice Party سے لاگ آؤٹ کریں؟',
      'تسجيل الخروج من Mini Voice Party؟',
      'Mini Voice Party\'den çıkış yapılsın mı?',
    ],
    'You will need to log in again to join rooms and use your account.': [
      'کمروں میں شامل ہونے اور اکاؤنٹ استعمال کرنے کے لیے دوبارہ لاگ ان کرنا ہوگا۔',
      'ستحتاج إلى تسجيل الدخول مرة أخرى للانضمام إلى الغرف واستخدام حسابك.',
      'Odalara katılmak ve hesabınızı kullanmak için tekrar giriş yapmanız gerekecek.',
    ],

    // Privacy settings
    'Fans/Follow/Room': [
      'مداح/فالو/کمرہ',
      'المعجبون/المتابعة/الغرفة',
      'Hayran/Takip/Oda',
    ],
    'Fans list': ['مداحوں کی فہرست', 'قائمة المعجبين', 'Hayran listesi'],
    'Other users can view your Fans list': [
      'دوسرے صارفین آپ کی مداح فہرست دیکھ سکتے ہیں',
      'يمكن للمستخدمين الآخرين عرض قائمة معجبيك',
      'Diğer kullanıcılar hayran listenizi görebilir',
    ],
    'Follow list': ['فالو فہرست', 'قائمة المتابعة', 'Takip listesi'],
    'Other users can view your Follow list': [
      'دوسرے صارفین آپ کی فالو فہرست دیکھ سکتے ہیں',
      'يمكن للمستخدمين الآخرين عرض قائمة متابعتك',
      'Diğer kullanıcılar takip listenizi görebilir',
    ],
    'Hide My Room': ['میرا کمرہ چھپائیں', 'إخفاء غرفتي', 'Odamı Gizle'],
    'Your fans will not see your room in the room list': [
      'آپ کے مداحوں کو کمرے کی فہرست میں آپ کا کمرہ نہیں دکھے گا',
      'لن يرى معجبوك غرفتك في قائمة الغرف',
      'Hayranlarınız odanızı oda listesinde görmeyecek',
    ],
    'Private chat': ['نجی چیٹ', 'الدردشة الخاصة', 'Özel sohbet'],
    'New followers news': [
      'نئے فالوورز کی خبر',
      'أخبار المتابعين الجدد',
      'Yeni takipçi haberleri',
    ],
    'New follower will appear in your private chat interface': [
      'نیا فالوور آپ کی نجی چیٹ میں دکھے گا',
      'سيظهر المتابع الجديد في واجهة الدردشة الخاصة',
      'Yeni takipçi özel sohbet ekranınızda görünür',
    ],
    'Invisible Mode': ['غیر مرئی موڈ', 'الوضع الخفي', 'Görünmez Mod'],
    'Invisible Visit': ['غیر مرئی وزٹ', 'الزيارة الخفية', 'Görünmez Ziyaret'],
    'No entry effect or entry message when you enter a room. You still appear in the online list.': [
      'کمرے میں داخل ہونے پر کوئی انٹری ایفیکٹ یا پیغام نہیں دکھے گا۔ آن لائن فہرست میں آپ پھر بھی دکھیں گے۔',
      'لا يوجد تأثير دخول أو رسالة دخول عند دخول الغرفة. ستظل ظاهراً في قائمة المتصلين.',
      'Odaya girdiğinizde giriş efekti veya mesajı görünmez. Çevrimiçi listesinde yine görünürsünüz.',
    ],
    'Mysterious Visitor': [
      'پراسرار زائر',
      'الزائر الغامض',
      'Gizemli Ziyaretçi',
    ],
    'Your visit will not appear in their Visitors list.': [
      'آپ کی وزٹ ان کی زائرین فہرست میں نہیں دکھے گی۔',
      'لن تظهر زيارتك في قائمة زوارهم.',
      'Ziyaretiniz ziyaretçi listelerinde görünmez.',
    ],
    'This is an SVIP feature. Join SVIP from Store.': [
      'یہ SVIP فیچر ہے۔ اسٹور سے SVIP لیں۔',
      'هذه ميزة SVIP. انضم إلى SVIP من المتجر.',
      'Bu bir SVIP özelliğidir. Mağazadan SVIP alın.',
    ],
    'This list is private': [
      'یہ فہرست نجی ہے',
      'هذه القائمة خاصة',
      'Bu liste gizli',
    ],

    // Media settings
    'Room Entry Auto-Play': [
      'کمرے میں انٹری خودکار چلے',
      'التشغيل التلقائي لدخول الغرفة',
      'Oda Girişi Otomatik Oynat',
    ],
    'Animation of cars Auto-Play': [
      'کاروں کی اینیمیشن خودکار چلے',
      'التشغيل التلقائي لحركة السيارات',
      'Araba animasyonu otomatik oynat',
    ],
    'Playback': ['پلے بیک', 'التشغيل', 'Oynatma'],
    'Notifications': ['اطلاعات', 'الإشعارات', 'Bildirimler'],
    'Receive push alerts for rooms, messages and gifts.': [
      'کمروں، پیغامات اور تحفوں کی پش اطلاعات پائیں۔',
      'تلقَّ تنبيهات فورية للغرف والرسائل والهدايا.',
      'Odalar, mesajlar ve hediyeler için anlık bildirim alın.',
    ],
    'Sound effects': ['آواز کے ایفیکٹ', 'المؤثرات الصوتية', 'Ses efektleri'],
    'Play the sound of entry effects in rooms.': [
      'کمروں میں انٹری ایفیکٹ کی آواز چلائیں۔',
      'تشغيل صوت تأثيرات الدخول في الغرف.',
      'Odalarda giriş efektlerinin sesini çal.',
    ],
    'Animations': ['اینیمیشنز', 'الرسوم المتحركة', 'Animasyonlar'],
    'Show entrance, gift and room animations.': [
      'انٹری، تحفے اور کمرے کی اینیمیشنز دکھائیں۔',
      'إظهار رسوم الدخول والهدايا والغرفة.',
      'Giriş, hediye ve oda animasyonlarını göster.',
    ],
    'Media settings saved': [
      'میڈیا سیٹنگز محفوظ ہو گئیں',
      'تم حفظ إعدادات الوسائط',
      'Medya ayarları kaydedildi',
    ],

    // Room / wallet common labels
    'Tools': ['ٹولز', 'الأدوات', 'Araçlar'],
    'Share room': ['کمرہ شیئر کریں', 'مشاركة الغرفة', 'Odayı paylaş'],
    'Leave room': ['کمرہ چھوڑیں', 'مغادرة الغرفة', 'Odadan ayrıl'],
    'Mute': ['میوٹ کریں', 'كتم الصوت', 'Sessize al'],
    'Unmute': ['میوٹ ختم کریں', 'إلغاء كتم الصوت', 'Sesi aç'],
    'Kick': ['نکالیں', 'طرد', 'At'],
    'Emoji': ['ایموجی', 'الرموز التعبيرية', 'Emoji'],
    'Inbox': ['ان باکس', 'البريد الوارد', 'Gelen kutusu'],
    'Chats': ['چیٹس', 'المحادثات', 'Sohbetler'],
    'Online': ['آن لائن', 'متصل', 'Çevrimiçi'],
    'Offline': ['آف لائن', 'غير متصل', 'Çevrimdışı'],
    'Host': ['میزبان', 'المضيف', 'Yayıncı'],
    'Agency': ['ایجنسی', 'الوكالة', 'Ajans'],
    'Manager': ['مینیجر', 'المدير', 'Yönetici'],
    'Admin': ['ایڈمن', 'المشرف', 'Admin'],
    'Coins': ['کوائنز', 'العملات', 'Coinler'],
    'Diamonds': ['ہیرے', 'الماس', 'Elmaslar'],
    'Withdraw Diamonds': ['ہیرے نکالیں', 'سحب الماس', 'Elmas Çek'],
    'Diamond Exchange': ['ہیرے کا تبادلہ', 'تبديل الماس', 'Elmas Takası'],
    'Exchange': ['تبادلہ کریں', 'تبديل', 'Takas Et'],
    'Your Diamonds': ['آپ کے ہیرے', 'الماس الخاص بك', 'Elmaslarınız'],
    'Coin Seller': ['کوائن سیلر', 'بائع العملات', 'Coin Satıcısı'],
    'Recharge': ['ری چارج', 'شحن', 'Yükleme'],
    'Transfer': ['منتقل کریں', 'تحويل', 'Aktar'],
    'History': ['تاریخچہ', 'السجل', 'Geçmiş'],
    'Transactions': ['لین دین', 'المعاملات', 'İşlemler'],
    'Wallet': ['والیٹ', 'المحفظة', 'Cüzdan'],
    'Daily check-in': ['روزانہ چیک ان', 'تسجيل الدخول اليومي', 'Günlük giriş'],
    'Ranking': ['درجہ بندی', 'الترتيب', 'Sıralama'],
    'Log in with Google, Facebook or email to join live voice rooms.': [
      'لائیو وائس کمروں میں شامل ہونے کے لیے Google، Facebook یا ای میل سے لاگ ان کریں۔',
      'سجل الدخول باستخدام Google أو Facebook أو البريد الإلكتروني للانضمام إلى غرف الصوت المباشرة.',
      'Canlı ses odalarına katılmak için Google, Facebook veya e-posta ile giriş yapın.',
    ],
    'or continue with': [
      'یا اس کے ساتھ جاری رکھیں',
      'أو تابع مع',
      'veya şununla devam et',
    ],
    'By continuing, you agree to the Terms of Service and Privacy Policy.': [
      'جاری رکھ کر آپ شرائطِ خدمت اور رازداری کی پالیسی سے متفق ہوتے ہیں۔',
      'بالمتابعة، أنت توافق على شروط الخدمة وسياسة الخصوصية.',
      'Devam ederek Hizmet Şartlarını ve Gizlilik Politikasını kabul etmiş olursunuz.',
    ],
    'Room name': ['کمرے کا نام', 'اسم الغرفة', 'Oda adı'],
  };
}

extension AppLocalization on String {
  String get tr => AppStrings.t(this);
}
