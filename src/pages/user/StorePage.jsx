import React, { useState } from 'react';
import { Link, useParams } from 'react-router-dom';
import { motion } from 'framer-motion';
import { MapPin, Phone, Star, Filter, Store as StoreIcon, Search, X, Package, ChevronRight, BadgeCheck } from 'lucide-react';
import { useStore } from '../../contexts/StoreContext';
import ProductCard from '../../components/user/ProductCard';
import './StorePage.css';

const coverFallback = 'https://images.unsplash.com/photo-1486262715619-67b85e0b08d3?auto=format&fit=crop&w=1500&q=85';

const StorePage = () => {
  const { id } = useParams();
  const { stores, products, categories } = useStore();
  const [activeCategory, setActiveCategory] = useState('all');
  const [searchTerm, setSearchTerm] = useState('');
  const store = stores.find(item => String(item.id) === String(id));
  const storeProducts = products.filter(product => String(product.storeId) === String(id));

  if (!store) {
    return (
      <div className="store-not-found">
        <motion.div
          initial={{ scale: 0.8, opacity: 0 }}
          animate={{ scale: 1, opacity: 1 }}
          transition={{ type: 'spring', stiffness: 200 }}
          className="not-found-card"
        >
          <div className="not-found-icon"><StoreIcon size={48} /></div>
          <h2>المتجر غير متاح</h2>
          <p>قد يكون المتجر غير موجود أو لم تتم الموافقة عليه بعد.</p>
          <Link to="/" className="btn btn-primary">العودة للمتاجر</Link>
        </motion.div>
      </div>
    );
  }

  const filteredProducts = storeProducts.filter(product => {
    const matchesCategory = activeCategory === 'all' || product.categoryId === activeCategory;
    const searchableText = `${product.name || ''} ${product.carType || product.brand || ''} ${product.carModel || product.model || ''} ${product.year || ''}`.toLocaleLowerCase();
    return matchesCategory && searchableText.includes(searchTerm.trim().toLocaleLowerCase());
  });

  const storeCategoryIds = [...new Set(storeProducts.map(product => product.categoryId).filter(Boolean))];
  const storeCategories = [{ id: 'all', name: 'كل القطع' }, ...categories.filter(category => storeCategoryIds.includes(category.id))];
  const location = store.location || [store.city, store.address].filter(Boolean).join('، ');

  return (
    <div className="store-page-v2">
      {/* Breadcrumb */}
      <motion.nav
        initial={{ opacity: 0, y: -10 }}
        animate={{ opacity: 1, y: 0 }}
        className="store-breadcrumb"
      >
        <Link to="/">الرئيسية</Link>
        <ChevronRight size={14} />
        <Link to="/">المتاجر</Link>
        <ChevronRight size={14} />
        <span>{store.name}</span>
      </motion.nav>

      {/* Store Banner */}
      <motion.header
        initial={{ opacity: 0, y: 20 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.5 }}
        className="store-banner-v2"
      >
        <div className="store-cover-v2">
          <img src={store.coverImage || store.coverUrl || coverFallback} alt={`واجهة ${store.name}`} />
          <div className="store-cover-gradient" />
        </div>

        <div className="store-info-v2">
          <div className="store-logo-v2">
            <img
              src={store.logo || store.logoUrl || store.coverImage || coverFallback}
              alt={store.name}
            />
          </div>

          <div className="store-details-v2">
            <div className="store-title-row-v2">
              <h1>{store.name}</h1>
              <div className="store-rating-v2">
                <Star size={18} fill="#f59e0b" color="#f59e0b" />
                <span>{store.rating || 'جديد'}</span>
              </div>
            </div>
            <p className="store-desc-v2">{store.description || 'قطع غيار مختارة وخدمة مباشرة من فريق المتجر.'}</p>

            <div className="store-meta-v2">
              {location && (
                <div className="meta-item">
                  <MapPin size={15} />
                  <span>{location}</span>
                </div>
              )}
              {store.phone && (
                <a className="meta-item clickable" href={`tel:${store.phone}`}>
                  <Phone size={15} />
                  <span>{store.phone}</span>
                </a>
              )}
              <div className="meta-item">
                <Package size={15} />
                <span>{storeProducts.length} قطعة</span>
              </div>
            </div>
          </div>
        </div>
      </motion.header>

      {/* Products Section */}
      <section className="store-products-v2">
        {/* Search & Filter Header */}
        <motion.div
          initial={{ opacity: 0, y: 10 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.2 }}
          className="products-toolbar"
        >
          <div className="toolbar-top">
            <div>
              <h2>قطع المتجر</h2>
              <p className="results-count">{filteredProducts.length} قطعة مطابقة من أصل {storeProducts.length}</p>
            </div>

            <div className="search-box-v2">
              <Search size={17} />
              <input
                type="search"
                value={searchTerm}
                onChange={e => setSearchTerm(e.target.value)}
                placeholder="ابحث باسم القطعة أو السيارة..."
              />
              {searchTerm && (
                <button type="button" className="search-clear" onClick={() => setSearchTerm('')}>
                  <X size={15} />
                </button>
              )}
            </div>
          </div>

          {/* Category Filters */}
          <div className="category-filter-v2">
            <Filter size={17} className="filter-icon-v2" />
            <div className="filter-scroll">
              {storeCategories.map(category => (
                <button
                  key={category.id}
                  className={`filter-chip ${activeCategory === category.id ? 'active' : ''}`}
                  onClick={() => setActiveCategory(category.id)}
                >
                  {category.name}
                </button>
              ))}
            </div>
          </div>
        </motion.div>

        {/* Products Grid */}
        {filteredProducts.length > 0 ? (
          <motion.div
            className="products-grid-v2"
            initial="hidden"
            animate="visible"
            variants={{
              hidden: {},
              visible: { transition: { staggerChildren: 0.06 } }
            }}
          >
            {filteredProducts.map(product => (
              <motion.div
                key={product.id}
                variants={{
                  hidden: { opacity: 0, y: 20 },
                  visible: { opacity: 1, y: 0 }
                }}
              >
                <ProductCard
                  product={{
                    ...product,
                    imageUrl: product.image || product.imageUrl,
                    storeName: store.name,
                    brand: product.carType || product.brand,
                    model: product.carModel || product.model,
                  }}
                />
              </motion.div>
            ))}
          </motion.div>
        ) : (
          <div className="empty-products-v2">
            <StoreIcon size={42} />
            <h3>{searchTerm ? 'لم نعثر على قطعة مطابقة' : 'لا توجد قطع في هذا التصنيف'}</h3>
            <p>{searchTerm ? 'جرّب كلمة بحث أخرى أو امسح البحث.' : 'اختر تصنيفاً آخر أو عد لاحقاً للاطلاع على القطع الجديدة.'}</p>
          </div>
        )}
      </section>
    </div>
  );
};

export default StorePage;
