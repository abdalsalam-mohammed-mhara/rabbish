import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'i18n_accounts.dart';

/// Arabic (RTL, default) + English (LTR) strings shared by all three apps.
const Map<String, Map<String, String>> _strings = {
  'ar': {
    'app.customer': 'رابش', 'app.store': 'رابش للمحلات', 'app.driver': 'رابش – السائق',
    'common.save': 'حفظ', 'common.cancel': 'إلغاء', 'common.confirm': 'تأكيد', 'common.add': 'إضافة', 'common.edit': 'تعديل',
    'common.retry': 'إعادة المحاولة', 'common.empty': 'لا توجد بيانات', 'common.all': 'الكل', 'common.search': 'بحث',
    'common.filters': 'الفلاتر', 'common.apply': 'تطبيق', 'common.reset': 'مسح', 'common.call': 'اتصال', 'common.total': 'الإجمالي',
    'common.qty': 'الكمية', 'common.price': 'السعر', 'common.language': 'اللغة', 'common.logout': 'تسجيل الخروج', 'common.next': 'التالي',
    'common.done': 'تم', 'common.notifications': 'الإشعارات', 'common.settings': 'الإعدادات', 'common.km': 'كم', 'common.min': 'دقيقة',
    'common.demo': 'وضع العرض – بيانات تجريبية', 'common.phone': 'رقم الهاتف', 'common.password': 'كلمة المرور', 'common.name': 'الاسم',
    'common.notes': 'ملاحظات', 'common.status': 'الحالة', 'common.seeAll': 'عرض الكل', 'common.details': 'التفاصيل', 'common.saved': 'تم الحفظ',
    'auth.welcome': 'أهلاً بك في رابش', 'auth.welcomeSub': 'قطع غيار أصلية مستعملة من محلات الرابش في ليبيا', 'auth.phoneHint': '91 234 5678',
    'auth.sendCode': 'إرسال رمز التحقق', 'auth.otpTitle': 'أدخل رمز التحقق', 'auth.otpSub': 'أرسلنا رمزاً من 6 أرقام إلى', 'auth.verify': 'تحقق',
    'auth.resend': 'إعادة الإرسال', 'auth.yourName': 'اسمك', 'auth.staffLogin': 'دخول طاقم المحل', 'auth.staffSub': 'للحسابات التي أنشأتها إدارة المنصة أو مالك المحل',
    'auth.driverLogin': 'دخول السائق', 'auth.driverSub': 'للسائقين الذين أنشأ المحل حساباتهم', 'auth.signIn': 'دخول',
    'tab.home': 'الرئيسية', 'tab.search': 'البحث', 'tab.cart': 'السلة', 'tab.orders': 'طلباتي', 'tab.account': 'حسابي',
    'home.fitsYour': 'قطع تناسب سيارتك', 'home.addCar': 'أضف سيارتك لعرض القطع المتوافقة', 'home.categories': 'التصنيفات', 'home.latest': 'وصل حديثاً',
    'home.searchHint': 'ابحث باسم القطعة أو رقم OEM', 'home.change': 'تغيير',
    'part.condition': 'الحالة', 'part.oem': 'رقم القطعة الأصلي (OEM)', 'part.fits': 'السيارات المتوافقة', 'part.donor': 'السيارة المصدر',
    'part.store': 'المحل', 'part.available': 'متوفر', 'part.unavailable': 'غير متوفر', 'part.addToCart': 'أضف إلى السلة', 'part.inCart': 'في السلة',
    'part.warranty': 'ضمان', 'part.days': 'أيام', 'part.ask': 'استفسار عن القطعة', 'part.mileage': 'المسافة المقطوعة', 'part.description': 'الوصف',
    'part.fitsYourCar': 'تناسب سيارتك', 'part.left': 'متبقي',
    'cond.like_new': 'كالجديدة', 'cond.excellent': 'ممتازة', 'cond.good': 'جيدة', 'cond.fair': 'مقبولة', 'cond.needs_inspection': 'تحتاج فحص',
    'cart.title': 'السلة', 'cart.empty': 'سلتك فارغة', 'cart.emptySub': 'تصفح القطع وأضف ما تحتاجه', 'cart.checkout': 'إتمام الطلب',
    'cart.fromStore': 'من', 'cart.separate': 'سيتم إنشاء طلب منفصل لكل محل', 'checkout.title': 'إتمام الطلب', 'checkout.address': 'عنوان التوصيل',
    'checkout.payment': 'طريقة الدفع', 'checkout.cod': 'الدفع نقداً عند الاستلام', 'checkout.place': 'تأكيد الطلب', 'checkout.delivery': 'التوصيل',
    'checkout.subtotal': 'القطع', 'checkout.success': 'تم إرسال طلبك', 'checkout.successSub': 'سيقوم المحل بتأكيد توفر القطع قريباً', 'checkout.note': 'ملاحظة للمحل',
    'orders.active': 'الحالية', 'orders.past': 'السابقة', 'orders.track': 'تتبع السائق', 'orders.cancel': 'إلغاء الطلب', 'orders.code': 'رمز الاستلام',
    'orders.codeHint': 'أعطِ هذا الرمز للسائق عند استلام الطلب', 'orders.report': 'الإبلاغ عن مشكلة', 'orders.contact': 'تواصل مع المحل', 'orders.items': 'القطع',
    'orders.timeline': 'مسار الطلب', 'orders.cancelReason': 'سبب الإلغاء', 'orders.eta': 'الوصول المتوقع خلال', 'orders.driver': 'السائق',
    'account.garage': 'سياراتي', 'account.addresses': 'عناويني', 'account.support': 'الدعم والاستفسارات', 'account.addVehicle': 'إضافة سيارة',
    'account.make': 'الشركة المصنعة', 'account.model': 'الموديل', 'account.year': 'سنة الصنع', 'account.engine': 'المحرك', 'account.default': 'افتراضي',
    'account.addAddress': 'إضافة عنوان', 'account.label': 'التسمية', 'account.city': 'المدينة', 'account.district': 'الحي', 'account.street': 'الشارع / أقرب معلم',
    'support.new': 'رسالة جديدة', 'support.subject': 'الموضوع', 'support.message': 'الرسالة', 'support.send': 'إرسال', 'support.kind.inquiry': 'استفسار عن قطعة',
    'support.kind.order_problem': 'مشكلة في طلب', 'support.kind.general': 'عام',
    'filter.condition': 'حالة القطعة', 'filter.price': 'السعر', 'filter.inStock': 'المتوفر فقط', 'filter.myCar': 'تناسب سيارتي', 'filter.sort': 'الترتيب',
    'sort.newest': 'الأحدث', 'sort.price_asc': 'الأقل سعراً', 'sort.price_desc': 'الأعلى سعراً',
    'st.pending': 'بانتظار التأكيد', 'st.accepted': 'مقبول', 'st.rejected': 'مرفوض', 'st.preparing': 'قيد التجهيز', 'st.ready_for_delivery': 'جاهز للتوصيل',
    'st.out_for_delivery': 'في الطريق', 'st.delivered': 'تم التسليم', 'st.completed': 'مكتمل', 'st.cancelled': 'ملغي', 'st.returned': 'مُرجَع',
    'st.assigned': 'تم التعيين', 'st.acknowledged': 'تم التأكيد', 'st.picked_up': 'تم الاستلام', 'st.on_the_way': 'في الطريق', 'st.failed': 'تعذر التسليم',
    'st.available': 'متاح', 'st.in_use': 'قيد الاستخدام', 'st.maintenance': 'صيانة', 'st.out_of_service': 'خارج الخدمة', 'st.off_duty': 'خارج الدوام',
    'st.on_delivery': 'في توصيل', 'st.suspended': 'موقوف', 'st.active': 'نشط', 'st.draft': 'مسودة', 'st.archived': 'مؤرشف',
    'store.dashboard': 'اللوحة', 'store.orders': 'الطلبات', 'store.inventory': 'المخزون', 'store.fleet': 'الأسطول', 'store.more': 'المزيد',
    'store.todaySales': 'مبيعات اليوم', 'store.todayOrders': 'طلبات اليوم', 'store.pending': 'بانتظار الرد', 'store.inProgress': 'قيد التنفيذ',
    'store.completed': 'مكتملة', 'store.lowStock': 'تنبيهات المخزون', 'store.fleetStatus': 'حالة الأسطول', 'store.deliveries': 'التوصيل اليوم',
    'store.activeDeliveries': 'توصيلات جارية', 'store.avgDelivery': 'متوسط زمن التوصيل', 'store.revenue7d': 'الإيرادات – آخر 7 أيام',
    'store.accept': 'قبول الطلب', 'store.reject': 'رفض', 'store.rejectReason': 'سبب الرفض', 'store.startPreparing': 'بدء التجهيز', 'store.markReady': 'جاهز للتوصيل',
    'store.assign': 'تعيين سائق', 'store.reassign': 'تغيير السائق', 'store.complete': 'إغلاق الطلب', 'store.chooseDriver': 'اختر سائقاً من أسطول المحل',
    'store.stockCheck': 'المخزون الحالي', 'store.reserved': 'محجوز', 'store.onHand': 'في المخزن', 'store.addPart': 'إضافة قطعة', 'store.editPart': 'تعديل القطعة',
    'store.titleAr': 'اسم القطعة (عربي)', 'store.titleEn': 'اسم القطعة (إنجليزي)', 'store.category': 'التصنيف', 'store.sku': 'رمز المخزون SKU',
    'store.photos': 'صور القطعة', 'store.addPhotos': 'إضافة صور', 'store.compat': 'التوافق', 'store.addCompat': 'إضافة سيارة متوافقة', 'store.donor': 'السيارة المصدر',
    'store.donors': 'السيارات المفككة', 'store.addDonor': 'تسجيل سيارة مفككة', 'store.chassis': 'رقم الهيكل', 'store.adjustStock': 'تعديل المخزون',
    'store.intake': 'إدخال', 'store.writeOff': 'شطب', 'store.movements': 'حركات المخزون', 'store.archive': 'أرشفة', 'store.vehicles': 'المركبات',
    'store.drivers': 'السائقون', 'store.liveMap': 'الخريطة', 'store.addVehicle': 'إضافة مركبة', 'store.addDriver': 'إضافة سائق', 'store.plate': 'رقم اللوحة',
    'store.vehicleType': 'نوع المركبة', 'store.assignVehicle': 'تعيين مركبة', 'store.license': 'رقم الرخصة', 'store.finance': 'التقارير المالية',
    'store.staff': 'الطاقم', 'store.cashWithDrivers': 'نقد لدى السائقين', 'store.settle': 'استلام', 'store.grossSales': 'إجمالي المبيعات',
    'store.deliveryFees': 'رسوم التوصيل', 'store.commission': 'عمولة المنصة', 'store.net': 'صافي الإيراد', 'store.unpaid': 'غير محصّل',
    'store.issues': 'بلاغات الأعطال', 'store.announce': 'إعلان للسائقين', 'store.role': 'الدور', 'store.noPermission': 'لا تملك صلاحية لهذا القسم',
    'role.owner': 'مالك', 'role.manager': 'مدير', 'role.inventory': 'موظف مخزون', 'role.sales': 'موظف مبيعات',
    'vt.motorcycle': 'دراجة نارية', 'vt.car': 'سيارة', 'vt.pickup': 'بيك أب', 'vt.van': 'فان', 'vt.truck': 'شاحنة',
    'drv.today': 'مهام اليوم', 'drv.startShift': 'بدء الدوام', 'drv.endShift': 'إنهاء الدوام', 'drv.onShift': 'في الدوام', 'drv.offShift': 'خارج الدوام',
    'drv.worked': 'ساعات العمل اليوم', 'drv.myVehicle': 'مركبتي', 'drv.noTasks': 'لا توجد مهام حالياً', 'drv.noTasksSub': 'ستصلك المهام من إدارة المحل',
    'drv.delivered': 'تم تسليمها', 'drv.failed': 'تعذرت', 'drv.cash': 'نقد بحوزتك', 'drv.ack': 'تأكيد استلام المهمة', 'drv.pickedUp': 'استلمت الطلب من المحل',
    'drv.onTheWay': 'انطلقت نحو الزبون', 'drv.deliver': 'تسليم الطلب', 'drv.fail': 'تعذر التسليم', 'drv.codeTitle': 'رمز تأكيد الزبون',
    'drv.codeHint': 'اطلب الرمز المكون من 6 أرقام من الزبون', 'drv.proof': 'صورة إثبات التسليم', 'drv.takePhoto': 'التقاط صورة', 'drv.cashCollected': 'المبلغ المحصّل',
    'drv.failReason': 'سبب التعذر', 'fr.customer_unreachable': 'الزبون لا يرد', 'fr.wrong_address': 'العنوان غير صحيح', 'fr.refused': 'رفض الاستلام',
    'fr.vehicle_issue': 'عطل في المركبة', 'fr.other': 'سبب آخر', 'drv.history': 'السجل', 'drv.inspection': 'فحص المركبة', 'drv.preShift': 'قبل الدوام',
    'drv.postShift': 'بعد الدوام', 'drv.odometer': 'قراءة العداد', 'drv.fuel': 'مستوى الوقود', 'drv.reportIssue': 'الإبلاغ عن عطل', 'drv.severity': 'الخطورة',
    'drv.sev.low': 'بسيط', 'drv.sev.medium': 'متوسط', 'drv.sev.high': 'خطير – توقف المركبة', 'drv.kind.mechanical': 'ميكانيكي', 'drv.kind.fuel': 'وقود',
    'drv.kind.tyre': 'إطارات', 'drv.kind.accident': 'حادث', 'drv.kind.electrical': 'كهرباء', 'drv.kind.other': 'أخرى', 'drv.announcements': 'إعلانات المحل',
    'drv.navigate': 'الملاحة', 'drv.customer': 'الزبون', 'drv.pickupFrom': 'الاستلام من', 'drv.deliverTo': 'التسليم إلى', 'drv.collect': 'تحصيل عند التسليم',
    'drv.sharing': 'يتم مشاركة موقعك أثناء هذا التوصيل فقط', 'drv.tasks': 'المهام', 'drv.vehicle': 'المركبة', 'drv.profile': 'حسابي',
    'chk.tyres': 'الإطارات', 'chk.lights': 'الأضواء', 'chk.brakes': 'الفرامل', 'chk.oil': 'الزيت', 'chk.body': 'الهيكل', 'chk.cargo': 'صندوق الحمولة',
  },
  'en': {
    'app.customer': 'Rabbish', 'app.store': 'Rabbish for Stores', 'app.driver': 'Rabbish Driver',
    'common.save': 'Save', 'common.cancel': 'Cancel', 'common.confirm': 'Confirm', 'common.add': 'Add', 'common.edit': 'Edit',
    'common.retry': 'Retry', 'common.empty': 'Nothing here yet', 'common.all': 'All', 'common.search': 'Search',
    'common.filters': 'Filters', 'common.apply': 'Apply', 'common.reset': 'Reset', 'common.call': 'Call', 'common.total': 'Total',
    'common.qty': 'Qty', 'common.price': 'Price', 'common.language': 'Language', 'common.logout': 'Sign out', 'common.next': 'Next',
    'common.done': 'Done', 'common.notifications': 'Notifications', 'common.settings': 'Settings', 'common.km': 'km', 'common.min': 'min',
    'common.demo': 'Demo mode – sample data', 'common.phone': 'Phone number', 'common.password': 'Password', 'common.name': 'Name',
    'common.notes': 'Notes', 'common.status': 'Status', 'common.seeAll': 'See all', 'common.details': 'Details', 'common.saved': 'Saved',
    'auth.welcome': 'Welcome to Rabbish', 'auth.welcomeSub': 'Genuine used parts from salvage yards across Libya', 'auth.phoneHint': '91 234 5678',
    'auth.sendCode': 'Send code', 'auth.otpTitle': 'Enter verification code', 'auth.otpSub': 'We sent a 6-digit code to', 'auth.verify': 'Verify',
    'auth.resend': 'Resend', 'auth.yourName': 'Your name', 'auth.staffLogin': 'Store staff sign in', 'auth.staffSub': 'For accounts created by the platform or your store owner',
    'auth.driverLogin': 'Driver sign in', 'auth.driverSub': 'For drivers whose store created their account', 'auth.signIn': 'Sign in',
    'tab.home': 'Home', 'tab.search': 'Search', 'tab.cart': 'Cart', 'tab.orders': 'Orders', 'tab.account': 'Account',
    'home.fitsYour': 'Parts for your car', 'home.addCar': 'Add your car to see compatible parts', 'home.categories': 'Categories', 'home.latest': 'Just arrived',
    'home.searchHint': 'Search part name or OEM number', 'home.change': 'Change',
    'part.condition': 'Condition', 'part.oem': 'OEM part number', 'part.fits': 'Compatible vehicles', 'part.donor': 'Source vehicle',
    'part.store': 'Store', 'part.available': 'In stock', 'part.unavailable': 'Out of stock', 'part.addToCart': 'Add to cart', 'part.inCart': 'In cart',
    'part.warranty': 'Warranty', 'part.days': 'days', 'part.ask': 'Ask about this part', 'part.mileage': 'Mileage', 'part.description': 'Description',
    'part.fitsYourCar': 'Fits your car', 'part.left': 'left',
    'cond.like_new': 'Like new', 'cond.excellent': 'Excellent', 'cond.good': 'Good', 'cond.fair': 'Fair', 'cond.needs_inspection': 'Needs inspection',
    'cart.title': 'Cart', 'cart.empty': 'Your cart is empty', 'cart.emptySub': 'Browse parts and add what you need', 'cart.checkout': 'Checkout',
    'cart.fromStore': 'From', 'cart.separate': 'A separate order is created for each store', 'checkout.title': 'Checkout', 'checkout.address': 'Delivery address',
    'checkout.payment': 'Payment method', 'checkout.cod': 'Cash on delivery', 'checkout.place': 'Place order', 'checkout.delivery': 'Delivery',
    'checkout.subtotal': 'Parts', 'checkout.success': 'Order sent', 'checkout.successSub': 'The store will confirm availability shortly', 'checkout.note': 'Note to store',
    'orders.active': 'Active', 'orders.past': 'Past', 'orders.track': 'Track driver', 'orders.cancel': 'Cancel order', 'orders.code': 'Delivery code',
    'orders.codeHint': 'Give this code to the driver at hand-over', 'orders.report': 'Report a problem', 'orders.contact': 'Contact store', 'orders.items': 'Items',
    'orders.timeline': 'Timeline', 'orders.cancelReason': 'Reason for cancelling', 'orders.eta': 'Arriving in', 'orders.driver': 'Driver',
    'account.garage': 'My garage', 'account.addresses': 'My addresses', 'account.support': 'Support & inquiries', 'account.addVehicle': 'Add vehicle',
    'account.make': 'Make', 'account.model': 'Model', 'account.year': 'Year', 'account.engine': 'Engine', 'account.default': 'Default',
    'account.addAddress': 'Add address', 'account.label': 'Label', 'account.city': 'City', 'account.district': 'District', 'account.street': 'Street / landmark',
    'support.new': 'New message', 'support.subject': 'Subject', 'support.message': 'Message', 'support.send': 'Send', 'support.kind.inquiry': 'Part inquiry',
    'support.kind.order_problem': 'Order problem', 'support.kind.general': 'General',
    'filter.condition': 'Condition', 'filter.price': 'Price', 'filter.inStock': 'In stock only', 'filter.myCar': 'Fits my car', 'filter.sort': 'Sort',
    'sort.newest': 'Newest', 'sort.price_asc': 'Price: low to high', 'sort.price_desc': 'Price: high to low',
    'st.pending': 'Pending', 'st.accepted': 'Accepted', 'st.rejected': 'Rejected', 'st.preparing': 'Preparing', 'st.ready_for_delivery': 'Ready',
    'st.out_for_delivery': 'On the way', 'st.delivered': 'Delivered', 'st.completed': 'Completed', 'st.cancelled': 'Cancelled', 'st.returned': 'Returned',
    'st.assigned': 'Assigned', 'st.acknowledged': 'Acknowledged', 'st.picked_up': 'Picked up', 'st.on_the_way': 'On the way', 'st.failed': 'Failed',
    'st.available': 'Available', 'st.in_use': 'In use', 'st.maintenance': 'Maintenance', 'st.out_of_service': 'Out of service', 'st.off_duty': 'Off duty',
    'st.on_delivery': 'On delivery', 'st.suspended': 'Suspended', 'st.active': 'Active', 'st.draft': 'Draft', 'st.archived': 'Archived',
    'store.dashboard': 'Dashboard', 'store.orders': 'Orders', 'store.inventory': 'Inventory', 'store.fleet': 'Fleet', 'store.more': 'More',
    'store.todaySales': "Today's sales", 'store.todayOrders': "Today's orders", 'store.pending': 'Awaiting reply', 'store.inProgress': 'In progress',
    'store.completed': 'Completed', 'store.lowStock': 'Stock alerts', 'store.fleetStatus': 'Fleet status', 'store.deliveries': 'Deliveries today',
    'store.activeDeliveries': 'Active deliveries', 'store.avgDelivery': 'Avg. delivery time', 'store.revenue7d': 'Revenue – last 7 days',
    'store.accept': 'Accept order', 'store.reject': 'Reject', 'store.rejectReason': 'Reason for rejection', 'store.startPreparing': 'Start preparing', 'store.markReady': 'Ready for delivery',
    'store.assign': 'Assign driver', 'store.reassign': 'Change driver', 'store.complete': 'Close order', 'store.chooseDriver': "Choose a driver from your store's fleet",
    'store.stockCheck': 'Current stock', 'store.reserved': 'Reserved', 'store.onHand': 'On hand', 'store.addPart': 'Add part', 'store.editPart': 'Edit part',
    'store.titleAr': 'Part name (Arabic)', 'store.titleEn': 'Part name (English)', 'store.category': 'Category', 'store.sku': 'SKU',
    'store.photos': 'Photos', 'store.addPhotos': 'Add photos', 'store.compat': 'Compatibility', 'store.addCompat': 'Add compatible vehicle', 'store.donor': 'Source vehicle',
    'store.donors': 'Dismantled vehicles', 'store.addDonor': 'Register dismantled vehicle', 'store.chassis': 'Chassis / VIN', 'store.adjustStock': 'Adjust stock',
    'store.intake': 'Intake', 'store.writeOff': 'Write-off', 'store.movements': 'Stock movements', 'store.archive': 'Archive', 'store.vehicles': 'Vehicles',
    'store.drivers': 'Drivers', 'store.liveMap': 'Map', 'store.addVehicle': 'Add vehicle', 'store.addDriver': 'Add driver', 'store.plate': 'Plate number',
    'store.vehicleType': 'Vehicle type', 'store.assignVehicle': 'Assign vehicle', 'store.license': 'License no.', 'store.finance': 'Finance',
    'store.staff': 'Staff', 'store.cashWithDrivers': 'Cash held by drivers', 'store.settle': 'Settle', 'store.grossSales': 'Gross sales',
    'store.deliveryFees': 'Delivery fees', 'store.commission': 'Platform commission', 'store.net': 'Net revenue', 'store.unpaid': 'Uncollected',
    'store.issues': 'Vehicle issues', 'store.announce': 'Announce to drivers', 'store.role': 'Role', 'store.noPermission': "You don't have access to this section",
    'role.owner': 'Owner', 'role.manager': 'Manager', 'role.inventory': 'Inventory', 'role.sales': 'Sales',
    'vt.motorcycle': 'Motorcycle', 'vt.car': 'Car', 'vt.pickup': 'Pickup', 'vt.van': 'Van', 'vt.truck': 'Truck',
    'drv.today': "Today's tasks", 'drv.startShift': 'Start shift', 'drv.endShift': 'End shift', 'drv.onShift': 'On shift', 'drv.offShift': 'Off shift',
    'drv.worked': 'Worked today', 'drv.myVehicle': 'My vehicle', 'drv.noTasks': 'No tasks right now', 'drv.noTasksSub': 'Your store will assign deliveries to you',
    'drv.delivered': 'Delivered', 'drv.failed': 'Failed', 'drv.cash': 'Cash on hand', 'drv.ack': 'Acknowledge task', 'drv.pickedUp': 'Picked up from store',
    'drv.onTheWay': 'Heading to customer', 'drv.deliver': 'Complete delivery', 'drv.fail': 'Delivery failed', 'drv.codeTitle': 'Customer code',
    'drv.codeHint': 'Ask the customer for their 6-digit code', 'drv.proof': 'Proof-of-delivery photo', 'drv.takePhoto': 'Take photo', 'drv.cashCollected': 'Cash collected',
    'drv.failReason': 'Reason', 'fr.customer_unreachable': 'Customer unreachable', 'fr.wrong_address': 'Wrong address', 'fr.refused': 'Customer refused',
    'fr.vehicle_issue': 'Vehicle issue', 'fr.other': 'Other', 'drv.history': 'History', 'drv.inspection': 'Vehicle inspection', 'drv.preShift': 'Pre-shift',
    'drv.postShift': 'Post-shift', 'drv.odometer': 'Odometer', 'drv.fuel': 'Fuel level', 'drv.reportIssue': 'Report an issue', 'drv.severity': 'Severity',
    'drv.sev.low': 'Low', 'drv.sev.medium': 'Medium', 'drv.sev.high': 'High – vehicle stopped', 'drv.kind.mechanical': 'Mechanical', 'drv.kind.fuel': 'Fuel',
    'drv.kind.tyre': 'Tyres', 'drv.kind.accident': 'Accident', 'drv.kind.electrical': 'Electrical', 'drv.kind.other': 'Other', 'drv.announcements': 'Store announcements',
    'drv.navigate': 'Navigate', 'drv.customer': 'Customer', 'drv.pickupFrom': 'Pick up from', 'drv.deliverTo': 'Deliver to', 'drv.collect': 'Collect on delivery',
    'drv.sharing': 'Your location is shared only during this delivery', 'drv.tasks': 'Tasks', 'drv.vehicle': 'Vehicle', 'drv.profile': 'Profile',
    'chk.tyres': 'Tyres', 'chk.lights': 'Lights', 'chk.brakes': 'Brakes', 'chk.oil': 'Oil', 'chk.body': 'Body', 'chk.cargo': 'Cargo bed',
  },
};

class LocaleController extends ChangeNotifier {
  LocaleController([String code = 'ar']) : _locale = Locale(code);
  Locale _locale;

  /// Arabic unless the person chose English before.
  static Future<LocaleController> load() async =>
      LocaleController((await SharedPreferences.getInstance()).getString('rabbish.lang') ?? 'ar');

  Locale get locale => _locale;
  String get lang => _locale.languageCode;
  bool get isAr => lang == 'ar';

  void set(String code) {
    _locale = Locale(code);
    notifyListeners();
    SharedPreferences.getInstance().then((p) => p.setString('rabbish.lang', code));
  }

  void toggle() => set(isAr ? 'en' : 'ar');

  String t(String key) => _strings[lang]?[key] ?? accountStrings[lang]?[key] ?? _strings['en']?[key] ?? key;

  /// Picks `name_ar` / `name_en` from an API map.
  String pick(Map<String, dynamic>? m, String field) => (m?['${field}_$lang'] ?? m?['${field}_ar'] ?? '').toString();
}

/// Usable both in build() and in callbacks. Apps key their root on the language,
/// so a language switch rebuilds the whole tree (see RabbishApp).
extension I18nContext on BuildContext {
  LocaleController get i18n => Provider.of<LocaleController>(this, listen: false);
  String t(String key) => i18n.t(key);
  String get lang => i18n.lang;
}
