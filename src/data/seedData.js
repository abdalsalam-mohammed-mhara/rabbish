export const initialUsers = [
  {
    id: 'u1',
    name: 'المدير العام',
    email: 'admin@rabsh.com',
    password: 'admin123',
    role: 'admin',
    avatar: null
  },
  {
    id: 'u2',
    name: 'خالد العمري',
    email: 'khalid@rabsh.com',
    password: '123456',
    role: 'store_manager',
    storeId: 's1',
    avatar: null
  },
  {
    id: 'u3',
    name: 'سالم المهدي',
    email: 'salem@rabsh.com',
    password: '123456',
    role: 'store_manager',
    storeId: 's2',
    avatar: null
  },
  {
    id: 'u4',
    name: 'أحمد الزاوي',
    email: 'ahmed@rabsh.com',
    password: '123456',
    role: 'customer',
    avatar: null
  },
  {
    id: 'u5',
    name: 'يوسف بائع',
    email: 'yousef@rabsh.com',
    password: '123456',
    role: 'seller',
    storeId: 's1',
    permissions: ['products', 'orders'],
    avatar: null
  },
  {
    id: 'u6',
    name: 'علي المندوب',
    email: 'ali@rabsh.com',
    password: '123456',
    role: 'driver',
    location: { lat: 32.9, lng: 13.18 },
    avatar: null
  },
  {
    id: 'u7',
    name: 'محمد المندوب',
    email: 'mohamed@rabsh.com',
    password: '123456',
    role: 'driver',
    location: { lat: 32.85, lng: 13.1 },
    avatar: null
  },
  {
    id: 'u8',
    name: 'فاطمة الزبون',
    email: 'fatima@rabsh.com',
    password: '123456',
    role: 'customer',
    avatar: null
  },
  {
    id: 'u9',
    name: 'عمر بن خلدون',
    email: 'omar@rabsh.com',
    password: '123456',
    role: 'store_manager',
    storeId: 's3',
    avatar: null
  },
  {
    id: 'u10',
    name: 'حسين التاجر',
    email: 'hussein@rabsh.com',
    password: '123456',
    role: 'store_manager',
    storeId: 's4',
    status: 'pending',
    avatar: null
  }
];

export const initialCategories = [
  { id: 'c1', name: 'محركات وقطع المحرك', icon: '⚙️', color: '#ef4444' },
  { id: 'c2', name: 'أجزاء الهيكل والبودي', icon: '🚗', color: '#3b82f6' },
  { id: 'c3', name: 'كهرباء وإضاءة', icon: '💡', color: '#f59e0b' },
  { id: 'c4', name: 'مكابح وفرامل', icon: '🛑', color: '#10b981' },
  { id: 'c5', name: 'زيوت وفلاتر', icon: '🛢️', color: '#8b5cf6' },
  { id: 'c6', name: 'إطارات وجنوط', icon: '🔘', color: '#06b6d4' },
  { id: 'c7', name: 'تعليق وتوجيه', icon: '🔧', color: '#ec4899' },
  { id: 'c8', name: 'ناقل الحركة (قير)', icon: '⚡', color: '#f97316' },
  { id: 'c9', name: 'تكييف وتبريد', icon: '❄️', color: '#14b8a6' },
  { id: 'c10', name: 'اكسسوارات داخلية', icon: '🪑', color: '#a855f7' }
];

export const initialStores = [
  {
    id: 's1',
    ownerId: 'u2',
    ownerName: 'خالد العمري',
    name: 'رابش الجنوب لقطع الغيار',
    description: 'متخصصون في قطع غيار السيارات اليابانية والكورية المستعملة بحالة ممتازة. خبرة أكثر من 15 سنة.',
    phone: '0912345678',
    city: 'طرابلس',
    address: 'طريق المطار، بجانب محطة النور',
    logo: null,
    coverImage: null,
    rating: 4.7,
    isActive: true,
    status: 'approved',
    createdAt: '2024-01-15T10:00:00Z',
    subscriptionEnd: '2027-01-15T10:00:00Z'
  },
  {
    id: 's2',
    ownerId: 'u3',
    ownerName: 'سالم المهدي',
    name: 'قطع الخليج للسيارات',
    description: 'نوفر جميع قطع غيار السيارات الأمريكية والأوروبية. أسعار منافسة وجودة عالية.',
    phone: '0923456789',
    city: 'بنغازي',
    address: 'شارع جمال عبدالناصر',
    logo: null,
    coverImage: null,
    rating: 4.3,
    isActive: true,
    status: 'approved',
    createdAt: '2024-03-20T10:00:00Z',
    subscriptionEnd: '2027-03-20T10:00:00Z'
  },
  {
    id: 's3',
    ownerId: 'u9',
    ownerName: 'عمر بن خلدون',
    name: 'التميز لقطع الغيار',
    description: 'مؤسسة التميز لبيع قطع غيار السيارات الجديدة والمستعملة. ضمان على جميع القطع.',
    phone: '0934567890',
    city: 'مصراتة',
    address: 'المنطقة الصناعية، شارع 7',
    logo: null,
    coverImage: null,
    rating: 4.5,
    isActive: true,
    status: 'approved',
    createdAt: '2024-06-10T10:00:00Z',
    subscriptionEnd: '2027-06-10T10:00:00Z'
  },
  {
    id: 's4',
    ownerId: 'u10',
    ownerName: 'حسين التاجر',
    name: 'الأمانة للتشليح',
    description: 'تشليح سيارات متكامل مع ورشة فك وتركيب.',
    phone: '0945678901',
    city: 'زليتن',
    address: 'طريق الساحل',
    logo: null,
    coverImage: null,
    rating: 0,
    isActive: false,
    status: 'pending',
    createdAt: '2025-09-01T10:00:00Z',
    subscriptionEnd: null
  },
  {
    id: 's5',
    ownerId: 'u2',
    ownerName: 'خالد العمري',
    name: 'فرع رابش الجنوب - تاجوراء',
    description: 'فرع تاجوراء لمتجر رابش الجنوب. نفس الجودة أقرب إليك.',
    phone: '0956789012',
    city: 'تاجوراء',
    address: 'الطريق الرئيسي، بجانب جامع النور',
    logo: null,
    coverImage: null,
    rating: 4.2,
    isActive: true,
    status: 'approved',
    parentStoreId: 's1',
    createdAt: '2025-02-01T10:00:00Z',
    subscriptionEnd: '2027-02-01T10:00:00Z'
  }
];

export const initialProducts = [
  {
    id: 'p1', storeId: 's1', categoryId: 'c1',
    name: 'محرك تويوتا كامري 2.5',
    description: 'محرك مستعمل بحالة ممتازة - تويوتا كامري 2018-2022 سعة 2500 سي سي',
    price: 8500, priceType: 'fixed', purchasePrice: 5000, purchaseDate: '2025-06-15',
    condition: 'used', stock: 1, carType: 'تويوتا', carModel: 'كامري', year: '2018-2022',
    image: null
  },
  {
    id: 'p2', storeId: 's1', categoryId: 'c4',
    name: 'فحمات فرامل أمامية سيراميك',
    description: 'فحمات فرامل أصلية سيراميك تناسب تويوتا كامري وRAV4',
    price: 150, priceType: 'fixed', purchasePrice: 80, purchaseDate: '2025-07-01',
    condition: 'new', stock: 25, carType: 'تويوتا', carModel: 'كامري', year: '2015-2023',
    image: null
  },
  {
    id: 'p3', storeId: 's1', categoryId: 'c5',
    name: 'فلتر زيت محرك K&N',
    description: 'فلتر زيت عالي الأداء يناسب أغلب السيارات اليابانية',
    price: 35, priceType: 'fixed', purchasePrice: 15, purchaseDate: '2025-08-10',
    condition: 'new', stock: 50, carType: 'متعدد', carModel: 'متعدد', year: '2010-2024',
    image: null
  },
  {
    id: 'p4', storeId: 's1', categoryId: 'c3',
    name: 'شمعة إشعال NGK إيريديوم',
    description: 'طقم 4 شمعات إشعال NGK إيريديوم ياباني أصلي',
    price: 120, priceType: 'fixed', purchasePrice: 65, purchaseDate: '2025-07-20',
    condition: 'new', stock: 30, carType: 'متعدد', carModel: 'متعدد', year: '2008-2024',
    image: null
  },
  {
    id: 'p5', storeId: 's1', categoryId: 'c2',
    name: 'صدام أمامي كامري',
    description: 'صدام أمامي مستعمل بحالة جيدة جداً - تويوتا كامري 2018',
    price: 0, priceType: 'on_demand', purchasePrice: 200, purchaseDate: '2025-05-01',
    condition: 'used', stock: 1, carType: 'تويوتا', carModel: 'كامري', year: '2018',
    image: null
  },
  {
    id: 'p6', storeId: 's2', categoryId: 'c2',
    name: 'كبوت هيونداي سوناتا',
    description: 'كبوت (غطاء محرك) هيونداي سوناتا 2020 أصلي مستعمل',
    price: 650, priceType: 'fixed', purchasePrice: 350, purchaseDate: '2025-04-15',
    condition: 'used', stock: 1, carType: 'هيونداي', carModel: 'سوناتا', year: '2020',
    image: null
  },
  {
    id: 'p7', storeId: 's2', categoryId: 'c1',
    name: 'رأس محرك فورد F150',
    description: 'رأس محرك (سلندر هيد) فورد F150 ايكوبوست 3.5 لتر',
    price: 0, priceType: 'on_demand', purchasePrice: 1200, purchaseDate: '2025-03-10',
    condition: 'used', stock: 1, carType: 'فورد', carModel: 'F150', year: '2017-2021',
    image: null
  },
  {
    id: 'p8', storeId: 's2', categoryId: 'c8',
    name: 'قير أوتوماتيك شيفروليه',
    description: 'ناقل حركة أوتوماتيك شيفروليه ماليبو 2019 - مفحوص ومجرب',
    price: 4500, priceType: 'fixed', purchasePrice: 2500, purchaseDate: '2025-06-01',
    condition: 'used', stock: 1, carType: 'شيفروليه', carModel: 'ماليبو', year: '2019',
    image: null
  },
  {
    id: 'p9', storeId: 's2', categoryId: 'c6',
    name: 'طقم جنوط BMW أصلية 18"',
    description: 'طقم 4 جنوط BMW الفئة الخامسة مقاس 18 إنش أصلية',
    price: 3200, priceType: 'fixed', purchasePrice: 1800, purchaseDate: '2025-07-10',
    condition: 'used', stock: 1, carType: 'بي ام دبليو', carModel: 'الفئة الخامسة', year: '2018-2023',
    image: null
  },
  {
    id: 'p10', storeId: 's3', categoryId: 'c7',
    name: 'مقص أمامي نيسان باترول',
    description: 'مقص تعليق أمامي علوي نيسان باترول Y62 أصلي',
    price: 280, priceType: 'fixed', purchasePrice: 140, purchaseDate: '2025-08-01',
    condition: 'new', stock: 8, carType: 'نيسان', carModel: 'باترول', year: '2014-2024',
    image: null
  },
  {
    id: 'p11', storeId: 's3', categoryId: 'c9',
    name: 'كمبروسر تكييف تويوتا',
    description: 'كمبروسر (ضاغط) تكييف تويوتا لاندكروزر مجدد بضمان 6 أشهر',
    price: 850, priceType: 'fixed', purchasePrice: 400, purchaseDate: '2025-05-20',
    condition: 'refurbished', stock: 3, carType: 'تويوتا', carModel: 'لاندكروزر', year: '2012-2021',
    image: null
  },
  {
    id: 'p12', storeId: 's3', categoryId: 'c3',
    name: 'طقم فوانيس خلفية LED',
    description: 'طقم فوانيس خلفية LED لتويوتا هايلكس 2021+ تصميم سبورت',
    price: 0, priceType: 'on_demand', purchasePrice: 300, purchaseDate: '2025-09-01',
    condition: 'new', stock: 5, carType: 'تويوتا', carModel: 'هايلكس', year: '2021-2024',
    image: null
  },
  {
    id: 'p13', storeId: 's1', categoryId: 'c10',
    name: 'طبلون كامل كامري',
    description: 'طبلون (لوحة عدادات) كامل تويوتا كامري 2019 بحالة ممتازة',
    price: 1200, priceType: 'fixed', purchasePrice: 600, purchaseDate: '2025-04-01',
    condition: 'used', stock: 1, carType: 'تويوتا', carModel: 'كامري', year: '2019',
    image: null
  },
  {
    id: 'p14', storeId: 's2', categoryId: 'c4',
    name: 'ديسكات فرامل خلفية مرسيدس',
    description: 'ديسكات فرامل خلفية أصلية مرسيدس C-Class W205',
    price: 380, priceType: 'fixed', purchasePrice: 200, purchaseDate: '2025-06-20',
    condition: 'new', stock: 6, carType: 'مرسيدس', carModel: 'C-Class', year: '2015-2021',
    image: null
  },
  {
    id: 'p15', storeId: 's3', categoryId: 'c5',
    name: 'زيت محرك موبيل 1 5W-30',
    description: 'زيت محرك موبيل 1 تخليقي بالكامل 5W-30 - 4 لتر',
    price: 95, priceType: 'fixed', purchasePrice: 55, purchaseDate: '2025-09-10',
    condition: 'new', stock: 40, carType: 'متعدد', carModel: 'متعدد', year: 'الكل',
    image: null
  }
];

export const initialOrders = [
  {
    id: 'ord1', userId: 'u4', userName: 'أحمد الزاوي', storeId: 's1', storeName: 'رابش الجنوب لقطع الغيار',
    productId: 'p2', productName: 'فحمات فرامل أمامية سيراميك',
    quantity: 2, price: 300, status: 'delivered', driverId: 'u6', driverName: 'علي المندوب',
    createdAt: '2025-09-20T10:00:00Z', updatedAt: '2025-09-21T14:00:00Z',
    deliveryAddress: 'طرابلس، حي الأندلس'
  },
  {
    id: 'ord2', userId: 'u8', userName: 'فاطمة الزبون', storeId: 's2', storeName: 'قطع الخليج للسيارات',
    productId: 'p6', productName: 'كبوت هيونداي سوناتا',
    quantity: 1, price: 650, status: 'delivering', driverId: 'u7', driverName: 'محمد المندوب',
    createdAt: '2025-10-05T08:00:00Z', updatedAt: '2025-10-06T09:00:00Z',
    deliveryAddress: 'بنغازي، شارع فينيسيا'
  },
  {
    id: 'ord3', userId: 'u4', userName: 'أحمد الزاوي', storeId: 's1', storeName: 'رابش الجنوب لقطع الغيار',
    productId: 'p5', productName: 'صدام أمامي كامري',
    quantity: 1, price: null, proposedPrice: 450, status: 'priced',
    createdAt: '2025-10-07T12:00:00Z', updatedAt: '2025-10-07T15:00:00Z',
    deliveryAddress: 'طرابلس، السراج'
  },
  {
    id: 'ord4', userId: 'u8', userName: 'فاطمة الزبون', storeId: 's3', storeName: 'التميز لقطع الغيار',
    productId: 'p10', productName: 'مقص أمامي نيسان باترول',
    quantity: 2, price: 560, status: 'accepted',
    createdAt: '2025-10-08T09:00:00Z', updatedAt: '2025-10-08T10:00:00Z',
    deliveryAddress: 'مصراتة، المنطقة التجارية'
  },
  {
    id: 'ord5', userId: 'u4', userName: 'أحمد الزاوي', storeId: 's2', storeName: 'قطع الخليج للسيارات',
    productId: 'p7', productName: 'رأس محرك فورد F150',
    quantity: 1, price: null, status: 'pending',
    createdAt: '2025-10-08T14:00:00Z',
    deliveryAddress: 'طرابلس، عين زارة'
  }
];

export const seedDatabase = () => {
  if (!localStorage.getItem('rabsh_users')) {
    localStorage.setItem('rabsh_users', JSON.stringify(initialUsers));
  }
  if (!localStorage.getItem('rabsh_categories')) {
    localStorage.setItem('rabsh_categories', JSON.stringify(initialCategories));
  }
  if (!localStorage.getItem('rabsh_products')) {
    localStorage.setItem('rabsh_products', JSON.stringify(initialProducts));
  }
  if (!localStorage.getItem('rabsh_stores')) {
    localStorage.setItem('rabsh_stores', JSON.stringify(initialStores));
  }
  if (!localStorage.getItem('rabsh_orders')) {
    localStorage.setItem('rabsh_orders', JSON.stringify(initialOrders));
  }
};
