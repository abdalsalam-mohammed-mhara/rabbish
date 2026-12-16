import React, { useMemo, useState } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { 
  Search, 
  MapPin, 
  Car, 
  Settings, 
  Store, 
  ShieldCheck, 
  SlidersHorizontal, 
  PackageSearch, 
  X,
  Sparkles,
  Shield,
  Truck,
  Zap,
  CheckCircle2,
  Calendar,
  Layers,
  Award
} from 'lucide-react';
import StoreCard from '../../components/user/StoreCard';
import { useStore } from '../../contexts/StoreContext';
import './HomePage.css';

const containerVariants = {
  hidden: { opacity: 0 },
  visible: {
    opacity: 1,
    transition: {
      staggerChildren: 0.08
    }
  }
};

const storeItemVariants = {
  hidden: { opacity: 0, y: 25 },
  visible: { 
    opacity: 1, 
    y: 0,
    transition: { type: 'spring', stiffness: 280, damping: 22 }
  }
};

const POPULAR_CAR_BRANDS = ['تويوتا', 'هيونداي', 'كيا', 'مرسيدس', 'نيسان'];
const POPULAR_CITIES = ['طرابلس', 'بنغازي', 'مصراتة'];

const HomePage = () => {
  const { stores, products } = useStore();
  const [filters, setFilters] = useState({ car: '', model: '', part: '', city: '', store: '' });

  const availableStores = useMemo(() => stores
    .filter(store => store.status === 'approved' && store.isActive !== false)
    .map(store => {
      const storeProducts = products.filter(product => product.storeId === store.id);
      return {
        ...store,
        image: store.coverImage || store.logo || '',
        location: [store.city, store.address].filter(Boolean).join('، ') || 'الموقع غير محدد',
        specialties: [...new Set(storeProducts.map(product => product.carType).filter(Boolean))].slice(0, 3),
        storeProducts
      };
    }), [stores, products]);

  const filteredStores = useMemo(() => availableStores.filter(store => {
    const storeText = `${store.name} ${store.city || ''} ${store.address || ''}`.toLocaleLowerCase();
    const productText = store.storeProducts.map(product =>
      `${product.name} ${product.carType || product.brand || ''} ${product.carModel || product.model || ''} ${product.year || ''}`
    ).join(' ').toLocaleLowerCase();
    return (!filters.car || productText.includes(filters.car.toLocaleLowerCase()))
      && (!filters.model || productText.includes(filters.model.toLocaleLowerCase()))
      && (!filters.part || productText.includes(filters.part.toLocaleLowerCase()))
      && (!filters.city || storeText.includes(filters.city.toLocaleLowerCase()))
      && (!filters.store || storeText.includes(filters.store.toLocaleLowerCase()));
  }), [availableStores, filters]);

  const updateFilter = (field, value) => setFilters(current => ({ ...current, [field]: value }));

  const hasActiveFilters = Object.values(filters).some(Boolean);

  const clearFilters = () => setFilters({ car: '', model: '', part: '', city: '', store: '' });

  return (
    <div className="home-container">
      
      {/* ═══ Dramatic Hero Section ═══ */}
      <section id="search" className="hero-wrapper">
        <div className="hero-bg-texture" />
        
        {/* Floating Geometric Elements */}
        <div className="floating-shape shape-1" />
        <div className="floating-shape shape-2" />
        <div className="floating-shape shape-3" />
        <div className="floating-shape shape-ring" />

        <div className="hero-content">
          <motion.div 
            className="hero-trust-badge"
            initial={{ opacity: 0, y: -15 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ duration: 0.5 }}
          >
            <span className="badge-dot" />
            <ShieldCheck size={18} />
            <span>المنصة الأولى المعتمدة لقطع غيار السيارات والتشليح في ليبيا</span>
          </motion.div>

          <motion.h1 
            className="hero-title"
            initial={{ y: 25, opacity: 0 }}
            animate={{ y: 0, opacity: 1 }}
            transition={{ duration: 0.6, delay: 0.1 }}
          >
            قطع سيارتك، من{' '}
            <span className="text-gradient-highlight">محلات الرابش</span>{' '}
            القريبة منك
          </motion.h1>

          <motion.p 
            className="hero-subtitle"
            initial={{ y: 25, opacity: 0 }}
            animate={{ y: 0, opacity: 1 }}
            transition={{ duration: 0.6, delay: 0.2 }}
          >
            ابحث عن أي قطعة لسيارتك، تصفح المتاجر المعتمدة، قارن الأسعار، واتفق مع المحل مباشرة قبل التوصيل حتى باب منزلك.
          </motion.p>

          {/* Advanced Glassmorphism Search Panel */}
          <motion.div 
            className="hero-search-card"
            initial={{ y: 35, opacity: 0 }}
            animate={{ y: 0, opacity: 1 }}
            transition={{ duration: 0.7, delay: 0.3 }}
          >
            <div className="search-card-header">
              <div className="search-header-title">
                <span className="search-icon-badge">
                  <Search size={18} />
                </span>
                <span>البحث الذكي المتقدم في المحلات</span>
              </div>
              <div className="live-results-indicator">
                <span className="live-pulse-dot" />
                <span>النتائج تتحدث تلقائياً</span>
              </div>
            </div>

            <div className="search-fields-grid">
              {/* Car Make Field */}
              <div className="search-input-wrapper">
                <span className="input-icon-adornment">
                  <Car size={18} />
                </span>
                <input 
                  value={filters.car} 
                  onChange={event => updateFilter('car', event.target.value)} 
                  className="form-control" 
                  placeholder="ماركة السيارة (تويوتا..)" 
                />
              </div>

              {/* Part Name Field */}
              <div className="search-input-wrapper">
                <span className="input-icon-adornment">
                  <Settings size={18} />
                </span>
                <input 
                  value={filters.part} 
                  onChange={event => updateFilter('part', event.target.value)} 
                  type="text" 
                  className="form-control" 
                  placeholder="اسم القطعة (محرك، باب..)" 
                />
              </div>

              {/* Model / Year Field */}
              <div className="search-input-wrapper">
                <span className="input-icon-adornment">
                  <Calendar size={18} />
                </span>
                <input 
                  value={filters.model} 
                  onChange={event => updateFilter('model', event.target.value)} 
                  className="form-control" 
                  placeholder="الموديل أو سنة الصنع" 
                />
              </div>

              {/* City / Location Field */}
              <div className="search-input-wrapper city-input-wrapper">
                <span className="input-icon-adornment">
                  <MapPin size={18} />
                </span>
                <input 
                  value={filters.city} 
                  onChange={event => updateFilter('city', event.target.value)} 
                  className="form-control" 
                  placeholder="المدينة" 
                />
              </div>

              {/* Store Name Field */}
              <div className="search-input-wrapper">
                <span className="input-icon-adornment">
                  <Store size={18} />
                </span>
                <input 
                  value={filters.store} 
                  onChange={event => updateFilter('store', event.target.value)} 
                  className="form-control" 
                  placeholder="اسم المحل" 
                />
              </div>
            </div>

            {/* Quick Filter Shortcuts */}
            <div className="quick-chips-row">
              <span className="quick-chips-label">
                <Sparkles size={14} color="var(--color-primary)" />
                اختصارات سريعة:
              </span>
              {POPULAR_CAR_BRANDS.map(brand => (
                <button
                  key={brand}
                  type="button"
                  className="quick-chip-btn"
                  onClick={() => updateFilter('car', filters.car === brand ? '' : brand)}
                  style={{
                    backgroundColor: filters.car === brand ? 'var(--color-primary-100)' : undefined,
                    borderColor: filters.car === brand ? 'var(--color-primary)' : undefined,
                    color: filters.car === brand ? 'var(--color-primary)' : undefined
                  }}
                >
                  {brand}
                </button>
              ))}
              {POPULAR_CITIES.map(city => (
                <button
                  key={city}
                  type="button"
                  className="quick-chip-btn"
                  onClick={() => updateFilter('city', filters.city === city ? '' : city)}
                  style={{
                    backgroundColor: filters.city === city ? 'var(--color-primary-100)' : undefined,
                    borderColor: filters.city === city ? 'var(--color-primary)' : undefined,
                    color: filters.city === city ? 'var(--color-primary)' : undefined
                  }}
                >
                  {city}
                </button>
              ))}
            </div>

            {/* Footer with Clear Action */}
            <div className="search-card-footer">
              <span style={{ color: 'var(--color-text-secondary)', fontSize: '0.88rem', display: 'flex', alignItems: 'center', gap: '0.4rem' }}>
                <SlidersHorizontal size={15} />
                تم العثور على <strong>{filteredStores.length}</strong> متجر مطابق لمعاييرك
              </span>

              {hasActiveFilters && (
                <button 
                  type="button" 
                  className="btn-clear-filters" 
                  onClick={clearFilters}
                >
                  <X size={16} />
                  <span>مسح جميع الفلاتر</span>
                </button>
              )}
            </div>
          </motion.div>
        </div>
      </section>

      {/* ═══ Trust Badges / Stats Section ═══ */}
      <section className="trust-stats-section">
        <motion.div 
          className="trust-card"
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true }}
          transition={{ duration: 0.4 }}
        >
          <div className="trust-icon-box teal">
            <Store size={24} />
          </div>
          <div className="trust-card-body">
            <h4>محلات معتمدة وموثوقة</h4>
            <p>شبكة واسعة من محلات السكراب والرابش المرخصة والمعتمدة داخل ليبيا</p>
          </div>
        </motion.div>

        <motion.div 
          className="trust-card"
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true }}
          transition={{ duration: 0.4, delay: 0.1 }}
        >
          <div className="trust-icon-box orange">
            <Zap size={24} />
          </div>
          <div className="trust-card-body">
            <h4>تسعير فوري ومباشر</h4>
            <p>أرسل طلب القطعة واستلم عرض سعر من صاحب المتجر مباشرة دون وسيط</p>
          </div>
        </motion.div>

        <motion.div 
          className="trust-card"
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true }}
          transition={{ duration: 0.4, delay: 0.2 }}
        >
          <div className="trust-icon-box purple">
            <Truck size={24} />
          </div>
          <div className="trust-card-body">
            <h4>توصيل سريع لباب بيتك</h4>
            <p>مناديب توصيل متخصصين لنقل قطع الغيار إلى مختلف المدن الليبية بأمان</p>
          </div>
        </motion.div>

        <motion.div 
          className="trust-card"
          initial={{ opacity: 0, y: 20 }}
          whileInView={{ opacity: 1, y: 0 }}
          viewport={{ once: true }}
          transition={{ duration: 0.4, delay: 0.3 }}
        >
          <div className="trust-icon-box blue">
            <Shield size={24} />
          </div>
          <div className="trust-card-body">
            <h4>معاينة ومطابقة قبل الدفع</h4>
            <p>تأكد من مطابقة وجودة القطعة قبل إتمام عملية الدفع النهائي للمندوب</p>
          </div>
        </motion.div>
      </section>

      {/* ═══ How It Works Step Banner ═══ */}
      <section className="how-it-works-banner">
        <div className="how-step">
          <div className="how-step-num">1</div>
          <div className="how-step-content">
            <h5>ابحث عن سيارتك وقطعتك</h5>
            <p>حدد موديل السيارة ونوع القطعة المطلوبة من قائمة المتاجر</p>
          </div>
        </div>

        <div className="how-step">
          <div className="how-step-num">2</div>
          <div className="how-step-content">
            <h5>استلم عرض السعر المخصص</h5>
            <p>يقوم صاحب المحل بتسعير القطعة المتوفرة لديه وتأكيد حالتها</p>
          </div>
        </div>

        <div className="how-step">
          <div className="how-step-num">3</div>
          <div className="how-step-content">
            <h5>وافق واستلم عند بابك</h5>
            <p>وافق على السعر المناسب لك واستلم قطعتك من مندوب التوصيل</p>
          </div>
        </div>
      </section>

      {/* ═══ Stores Grid Section ═══ */}
      <section id="stores">
        <div className="stores-section-header">
          <div className="section-title-wrap">
            <h2>
              <span className="section-icon-badge">
                <Store size={22} />
              </span>
              محلات الرابش المعتمدة
            </h2>
            <p>تصفح قطع الغيار المتوفرة بالمحلات واطلب عرض السعر مباشرة</p>
          </div>

          <div className="stores-count-badge">
            <span>المتاجر المتاحة:</span>
            <span className="count-number">{filteredStores.length}</span>
            <span>من أصل {availableStores.length}</span>
          </div>
        </div>

        {filteredStores.length > 0 ? (
          <motion.div 
            className="stores-grid"
            variants={containerVariants}
            initial="hidden"
            animate="visible"
          >
            {filteredStores.map((store) => (
              <motion.div
                key={store.id}
                variants={storeItemVariants}
              >
                <StoreCard store={store} />
              </motion.div>
            ))}
          </motion.div>
        ) : (
          <motion.div 
            className="empty-stores-card"
            initial={{ opacity: 0, scale: 0.95 }}
            animate={{ opacity: 1, scale: 1 }}
            transition={{ duration: 0.4 }}
          >
            <div className="empty-stores-icon-ring">
              <PackageSearch size={42} />
            </div>
            <h3>لا توجد محلات مطابقة لبحثك</h3>
            <p>لم نجد أي متجر يطابق الكلمات أو الفلاتر التي أدخلتها. جرب تعديل كلمات البحث أو امسح الفلاتر لعرض كافة المتاجر.</p>
            <button 
              type="button" 
              className="btn btn-primary btn-lg"
              onClick={clearFilters}
            >
              <X size={18} />
              <span>إلغاء الفلاتر وعرض الكل</span>
            </button>
          </motion.div>
        )}
      </section>

    </div>
  );
};

export default HomePage;
