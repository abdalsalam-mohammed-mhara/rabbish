import React, { useState, useMemo } from 'react';
import {
  Plus,
  Edit3,
  Trash2,
  X,
  Image as ImageIcon,
  Search,
  Filter,
  LayoutGrid,
  List,
  Package,
  Calendar,
  Car,
  AlertTriangle,
  CheckCircle,
  Tag,
  DollarSign,
  Layers,
  Info
} from 'lucide-react';
import { motion, AnimatePresence } from 'framer-motion';
import { useAuth } from '../../contexts/AuthContext';
import { useStore } from '../../contexts/StoreContext';
import { prepareLocalImage } from '../../utils/prepareLocalImage';
import './ProductManager.css';

const defaultForm = {
  name: '',
  description: '',
  categoryId: '',
  image: '',
  stock: '',
  priceType: 'fixed',
  price: '',
  purchasePrice: '',
  purchaseDate: '',
  condition: 'used',
  carType: '',
  carModel: '',
  year: ''
};

const ProductManager = () => {
  const { currentUser } = useAuth();
  const { products, categories, addProduct, updateProduct, deleteProduct } = useStore();

  const storeId = currentUser?.storeId || 's1';
  const storeProducts = products.filter(product => product.storeId === storeId);

  // UI States
  const [viewMode, setViewMode] = useState('grid'); // 'grid' | 'table'
  const [searchQuery, setSearchQuery] = useState('');
  const [categoryFilter, setCategoryFilter] = useState('all');
  const [conditionFilter, setConditionFilter] = useState('all');
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingProduct, setEditingProduct] = useState(null);
  const [activeModalTab, setActiveModalTab] = useState('basic'); // 'basic' | 'pricing' | 'car'
  const [imageUploadMessage, setImageUploadMessage] = useState('');

  const [formData, setFormData] = useState(defaultForm);

  // Filtered products list
  const filteredProducts = useMemo(() => {
    return storeProducts.filter(product => {
      const matchesSearch =
        (product.name || '').toLowerCase().includes(searchQuery.toLowerCase()) ||
        (product.carType || '').toLowerCase().includes(searchQuery.toLowerCase()) ||
        (product.carModel || '').toLowerCase().includes(searchQuery.toLowerCase()) ||
        (product.description || '').toLowerCase().includes(searchQuery.toLowerCase());

      const matchesCategory = categoryFilter === 'all' || product.categoryId === categoryFilter;
      const matchesCondition = conditionFilter === 'all' || product.condition === conditionFilter;

      return matchesSearch && matchesCategory && matchesCondition;
    });
  }, [storeProducts, searchQuery, categoryFilter, conditionFilter]);

  const openModal = (product = null) => {
    setActiveModalTab('basic');
    if (product) {
      setEditingProduct(product);
      setFormData({
        name: product.name || '',
        description: product.description || '',
        categoryId: product.categoryId || (categories[0]?.id || ''),
        image: product.image || product.imageUrl || '',
        stock: product.stock ?? '',
        priceType: product.priceType || 'fixed',
        price: product.price ?? '',
        purchasePrice: product.purchasePrice ?? '',
        purchaseDate: product.purchaseDate || '',
        condition: product.condition || 'used',
        carType: product.carType || '',
        carModel: product.carModel || '',
        year: product.year || ''
      });
    } else {
      setEditingProduct(null);
      setFormData({
        ...defaultForm,
        categoryId: categories[0]?.id || '',
        purchaseDate: new Date().toISOString().split('T')[0]
      });
    }
    setIsModalOpen(true);
  };

  const closeModal = () => {
    setIsModalOpen(false);
    setEditingProduct(null);
  };

  const handleChange = (e) => {
    const { name, value } = e.target;
    setFormData(prev => ({ ...prev, [name]: value }));
  };

  const handleImageUpload = async (event) => {
    const file = event.target.files?.[0];
    if (!file) return;
    setImageUploadMessage('جاري تجهيز الصورة...');
    try {
      const image = await prepareLocalImage(file);
      setFormData(current => ({ ...current, image }));
      setImageUploadMessage('تم تجهيز الصورة وحفظها مع بيانات القطعة.');
    } catch (error) {
      setImageUploadMessage(error.message || 'تعذر رفع الصورة.');
    } finally {
      event.target.value = '';
    }
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    const productData = {
      ...formData,
      storeId,
      stock: Number(formData.stock),
      price: formData.priceType === 'fixed' ? Number(formData.price) : 0,
      purchasePrice: Number(formData.purchasePrice)
    };
    if (editingProduct) {
      updateProduct(editingProduct.id, productData);
    } else {
      addProduct(productData);
    }
    closeModal();
  };

  const handleDelete = (id) => {
    if (window.confirm('هل أنت متأكد من رغبتك في حذف هذا المنتج من المخزون؟')) {
      deleteProduct(id);
    }
  };

  const currency = new Intl.NumberFormat('ar-LY');

  const getConditionLabel = (condition) => {
    switch (condition) {
      case 'new': return { label: 'جديدة تماماً', className: 'cond-new' };
      case 'refurbished': return { label: 'مجددة ومفحوصة', className: 'cond-refurbished' };
      default: return { label: 'مستعملة نظيفة', className: 'cond-used' };
    }
  };

  return (
    <div className="product-manager-root">
      {/* Header with Title and Add Button */}
      <div className="product-manager-header glass-panel">
        <div className="header-text-group">
          <div className="header-subtitle-badge">
            <Package size={15} />
            <span>المخزون والقطع</span>
          </div>
          <h1>إدارة منتجات وقطع المتجر</h1>
          <p>أضف قطع الغيار الجديدة، حدث الأسعار، وراقب حالة التوفر في المستودع.</p>
        </div>
        <button className="btn btn-primary add-product-btn" onClick={() => openModal()}>
          <Plus size={19} />
          <span>إضافة قطعة جديدة</span>
        </button>
      </div>

      {/* Control Bar: Search, Category, Condition, View Toggle */}
      <div className="product-control-bar glass-panel">
        <div className="search-input-wrapper">
          <Search size={18} className="search-icon" />
          <input
            type="text"
            className="search-input"
            placeholder="بحث بالاسم، موديل السيارة أو الوصف..."
            value={searchQuery}
            onChange={(e) => setSearchQuery(e.target.value)}
          />
          {searchQuery && (
            <button className="clear-search-btn" onClick={() => setSearchQuery('')}>
              <X size={15} />
            </button>
          )}
        </div>

        <div className="filters-and-views">
          <div className="filter-select-wrapper">
            <Filter size={15} className="filter-icon" />
            <select
              value={categoryFilter}
              onChange={(e) => setCategoryFilter(e.target.value)}
              className="filter-select"
            >
              <option value="all">جميع التصنيفات</option>
              {categories.map(cat => (
                <option key={cat.id} value={cat.id}>{cat.name}</option>
              ))}
            </select>
          </div>

          <div className="filter-select-wrapper">
            <select
              value={conditionFilter}
              onChange={(e) => setConditionFilter(e.target.value)}
              className="filter-select"
            >
              <option value="all">كل الحالات</option>
              <option value="new">جديد</option>
              <option value="used">مستعمل</option>
              <option value="refurbished">مجدد</option>
            </select>
          </div>

          <div className="view-toggle-group">
            <button
              className={`view-toggle-btn ${viewMode === 'grid' ? 'active' : ''}`}
              onClick={() => setViewMode('grid')}
              title="عرض كشبكة بطاقات"
              type="button"
            >
              <LayoutGrid size={18} />
            </button>
            <button
              className={`view-toggle-btn ${viewMode === 'table' ? 'active' : ''}`}
              onClick={() => setViewMode('table')}
              title="عرض كجدول"
              type="button"
            >
              <List size={18} />
            </button>
          </div>
        </div>
      </div>

      {/* Products Display (Grid or Table) */}
      {filteredProducts.length === 0 ? (
        <div className="glass-panel empty-products-state">
          <div className="empty-icon-box">
            <Package size={52} />
          </div>
          <h3>لم يتم العثور على أي منتجات</h3>
          <p>
            {storeProducts.length === 0
              ? 'لم تقم بإضافة أي قطع غيار للمتجر حتى الآن. ابدأ بالضغط على "إضافة قطعة جديدة" أعلاه.'
              : 'لا توجد نتائج تطابق معايير البحث أو التصفية الحالية.'}
          </p>
          {storeProducts.length === 0 && (
            <button className="btn btn-primary" onClick={() => openModal()} style={{ marginTop: '1rem' }}>
              <Plus size={18} />
              إضافة أول قطعة للمتجر
            </button>
          )}
        </div>
      ) : viewMode === 'grid' ? (
        /* GRID VIEW */
        <motion.div
          layout
          className="products-cards-grid"
          initial={{ opacity: 0 }}
          animate={{ opacity: 1 }}
          transition={{ duration: 0.3 }}
        >
          {filteredProducts.map(product => {
            const cond = getConditionLabel(product.condition);
            const categoryName = categories.find(c => c.id === product.categoryId)?.name || 'عام';
            const isOutOfStock = Number(product.stock) <= 0;
            const isLowStock = Number(product.stock) > 0 && Number(product.stock) <= 3;

            return (
              <motion.div
                layout
                key={product.id}
                className="product-card glass-card"
              >
                <div className="product-card-media">
                  {product.image || product.imageUrl ? (
                    <img src={product.image || product.imageUrl} alt={product.name} className="product-media-img" />
                  ) : (
                    <div className="product-media-placeholder">
                      <ImageIcon size={38} />
                      <span>بدون صورة</span>
                    </div>
                  )}

                  <div className="media-overlay-tags">
                    <span className={`condition-chip ${cond.className}`}>
                      {cond.label}
                    </span>
                    <span className="category-chip">
                      {categoryName}
                    </span>
                  </div>
                </div>

                <div className="product-card-body">
                  <h3 className="product-card-title">{product.name}</h3>

                  {(product.carType || product.carModel || product.year) && (
                    <div className="car-compatibility-pill">
                      <Car size={13} />
                      <span>
                        {[product.carType, product.carModel, product.year].filter(Boolean).join(' - ')}
                      </span>
                    </div>
                  )}

                  <div className="product-stock-row">
                    <span className={`stock-status-badge ${isOutOfStock ? 'out' : isLowStock ? 'low' : 'ok'}`}>
                      {isOutOfStock ? (
                        <>
                          <AlertTriangle size={13} />
                          نفد من المخزون
                        </>
                      ) : isLowStock ? (
                        <>
                          <AlertTriangle size={13} />
                          متبقي {product.stock} فقط
                        </>
                      ) : (
                        <>
                          <CheckCircle size={13} />
                          متوفر ({product.stock} قطعة)
                        </>
                      )}
                    </span>

                    {product.purchasePrice ? (
                      <span className="cost-hint" title="سعر الشراء">
                        تكلفة: {product.purchasePrice} د.ل
                      </span>
                    ) : null}
                  </div>

                  <div className="product-card-footer">
                    <div className="product-price-box">
                      {product.priceType === 'fixed' ? (
                        <>
                          <span className="price-amount">{currency.format(product.price)}</span>
                          <span className="price-currency">د.ل</span>
                        </>
                      ) : (
                        <span className="price-on-demand">سعر عند الطلب</span>
                      )}
                    </div>

                    <div className="card-actions-group">
                      <button
                        className="action-icon-btn edit-btn"
                        onClick={() => openModal(product)}
                        title="تعديل القطعة"
                      >
                        <Edit3 size={17} />
                      </button>
                      <button
                        className="action-icon-btn delete-btn"
                        onClick={() => handleDelete(product.id)}
                        title="حذف القطعة"
                      >
                        <Trash2 size={17} />
                      </button>
                    </div>
                  </div>
                </div>
              </motion.div>
            );
          })}
        </motion.div>
      ) : (
        /* TABLE VIEW */
        <div className="glass-panel products-table-container">
          <table className="products-table">
            <thead>
              <tr>
                <th>القطعة</th>
                <th>التصنيف</th>
                <th>التوافق</th>
                <th>المخزون</th>
                <th>نوع السعر</th>
                <th>سعر البيع</th>
                <th>سعر الشراء</th>
                <th>الإجراءات</th>
              </tr>
            </thead>
            <tbody>
              {filteredProducts.map(product => {
                const cond = getConditionLabel(product.condition);
                const categoryName = categories.find(c => c.id === product.categoryId)?.name || 'عام';
                const isOutOfStock = Number(product.stock) <= 0;

                return (
                  <tr key={product.id}>
                    <td>
                      <div className="product-image-cell">
                        {product.image || product.imageUrl ? (
                          <img src={product.image || product.imageUrl} alt={product.name} className="product-img-thumb" />
                        ) : (
                          <div className="product-img-thumb placeholder">
                            <ImageIcon size={18} />
                          </div>
                        )}
                        <div className="table-name-group">
                          <strong>{product.name}</strong>
                          <span className={`table-cond-tag ${cond.className}`}>{cond.label}</span>
                        </div>
                      </div>
                    </td>
                    <td>
                      <span className="table-category-badge">{categoryName}</span>
                    </td>
                    <td>
                      <span className="table-car-text">
                        {[product.carType, product.carModel, product.year].filter(Boolean).join(' ') || 'غير محدد'}
                      </span>
                    </td>
                    <td>
                      <span className={`table-stock-badge ${isOutOfStock ? 'out' : 'ok'}`}>
                        {product.stock} قطعة
                      </span>
                    </td>
                    <td>
                      <span className="table-price-type">
                        {product.priceType === 'fixed' ? 'سعر ثابت' : 'بعد الطلب'}
                      </span>
                    </td>
                    <td>
                      <span className="table-price-value">
                        {product.priceType === 'fixed' ? `${currency.format(product.price)} د.ل` : '-'}
                      </span>
                    </td>
                    <td>
                      <span className="table-cost-value">
                        {product.purchasePrice ? `${currency.format(product.purchasePrice)} د.ل` : '-'}
                      </span>
                    </td>
                    <td>
                      <div className="actions-cell">
                        <button className="icon-btn edit" onClick={() => openModal(product)} title="تعديل">
                          <Edit3 size={17} />
                        </button>
                        <button className="icon-btn delete" onClick={() => handleDelete(product.id)} title="حذف">
                          <Trash2 size={17} />
                        </button>
                      </div>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      )}

      {/* Modern Add / Edit Product Modal */}
      <AnimatePresence>
        {isModalOpen && (
          <div className="modal-overlay" onClick={closeModal}>
            <motion.div
              initial={{ opacity: 0, scale: 0.94, y: 15 }}
              animate={{ opacity: 1, scale: 1, y: 0 }}
              exit={{ opacity: 0, scale: 0.94, y: 15 }}
              transition={{ duration: 0.25, ease: [0.16, 1, 0.3, 1] }}
              className="modal-content glass-panel"
              onClick={(e) => e.stopPropagation()}
            >
              <div className="modal-header">
                <div className="modal-title-wrap">
                  <div className="modal-icon-badge">
                    <Package size={22} />
                  </div>
                  <div>
                    <h2>{editingProduct ? 'تعديل بيانات القطعة' : 'إضافة قطعة غيار جديدة'}</h2>
                    <p>قم بملء البيانات الخاصة بالقطعة وتفاصيل السيارة وسعر التكلفة.</p>
                  </div>
                </div>
                <button className="close-btn" onClick={closeModal} title="إغلاق">
                  <X size={20} />
                </button>
              </div>

              {/* Modal Tabs Navigation */}
              <div className="modal-tabs-bar">
                <button
                  type="button"
                  className={`modal-tab-btn ${activeModalTab === 'basic' ? 'active' : ''}`}
                  onClick={() => setActiveModalTab('basic')}
                >
                  <Info size={16} />
                  <span>المعلومات الأساسية</span>
                </button>
                <button
                  type="button"
                  className={`modal-tab-btn ${activeModalTab === 'pricing' ? 'active' : ''}`}
                  onClick={() => setActiveModalTab('pricing')}
                >
                  <DollarSign size={16} />
                  <span>التسعير والمخزون</span>
                </button>
                <button
                  type="button"
                  className={`modal-tab-btn ${activeModalTab === 'car' ? 'active' : ''}`}
                  onClick={() => setActiveModalTab('car')}
                >
                  <Car size={16} />
                  <span>توافق السيارة</span>
                </button>
              </div>

              <form onSubmit={handleSubmit} className="modal-form-element">
                <div className="modal-body-scrollable">
                  {/* TAB 1: BASIC INFO */}
                  {activeModalTab === 'basic' && (
                    <div className="form-tab-content">
                      <div className="form-grid">
                        <div className="form-group full-width">
                          <label className="form-label">
                            <Tag size={15} />
                            اسم القطعة أو الصنف *
                          </label>
                          <input
                            type="text"
                            name="name"
                            className="form-control"
                            placeholder="مثال: كمبروسر مكيف أصلي، باب أمامي أيمن..."
                            value={formData.name}
                            onChange={handleChange}
                            required
                          />
                        </div>

                        <div className="form-group">
                          <label className="form-label">
                            <Layers size={15} />
                            التصنيف الرئيسي *
                          </label>
                          <select
                            name="categoryId"
                            className="form-control"
                            value={formData.categoryId}
                            onChange={handleChange}
                            required
                          >
                            <option value="">اختر التصنيف</option>
                            {categories.map(category => (
                              <option key={category.id} value={category.id}>{category.name}</option>
                            ))}
                          </select>
                        </div>

                        <div className="form-group">
                          <label className="form-label">
                            <CheckCircle size={15} />
                            حالة القطعة *
                          </label>
                          <select
                            name="condition"
                            className="form-control"
                            value={formData.condition}
                            onChange={handleChange}
                          >
                            <option value="new">جديدة (أصلية أو تجارية)</option>
                            <option value="used">مستعملة نظيفة</option>
                            <option value="refurbished">مجددة ومفحوصة</option>
                          </select>
                        </div>

                        <div className="form-group full-width product-image-upload-field">
                          <label className="form-label" htmlFor="product-image-upload">
                            <ImageIcon size={15} />
                            صورة القطعة
                          </label>
                          <input
                            id="product-image-upload"
                            type="file"
                            accept="image/*"
                            className="form-control product-image-file-input"
                            onChange={handleImageUpload}
                          />
                          <small>ارفع صورة من جهازك؛ تُضغط تلقائيًا حتى تناسب التخزين المحلي (حد الملف 12 MB).</small>
                          {imageUploadMessage && <span className="image-upload-message" role="status">{imageUploadMessage}</span>}
                          {formData.image && (
                            <div className="image-preview-strip">
                              <img src={formData.image} alt="معاينة" />
                              <span>معاينة الصورة المرفقة</span>
                              <button type="button" className="remove-product-image" onClick={() => setFormData(current => ({ ...current, image: '' }))}>إزالة الصورة</button>
                            </div>
                          )}
                        </div>

                        <div className="form-group full-width">
                          <label className="form-label">وصف وتفاصيل القطعة</label>
                          <textarea
                            name="description"
                            className="form-control"
                            placeholder="اكتب وصفاً مفصلاً عن حالة القطعة، الكود، وبلد المنشأ..."
                            rows="3"
                            value={formData.description}
                            onChange={handleChange}
                          />
                        </div>
                      </div>
                    </div>
                  )}

                  {/* TAB 2: PRICING & INVENTORY */}
                  {activeModalTab === 'pricing' && (
                    <div className="form-tab-content">
                      <div className="form-grid">
                        <div className="form-group">
                          <label className="form-label">
                            <Package size={15} />
                            الكمية المتوفرة بالمستودع *
                          </label>
                          <input
                            type="number"
                            name="stock"
                            className="form-control"
                            value={formData.stock}
                            onChange={handleChange}
                            required
                            min="0"
                            placeholder="0"
                          />
                        </div>

                        <div className="form-group">
                          <label className="form-label">نوع التسعير للزبون</label>
                          <select
                            name="priceType"
                            className="form-control"
                            value={formData.priceType}
                            onChange={handleChange}
                          >
                            <option value="fixed">سعر بيع ثابت ومعلن</option>
                            <option value="on_demand">السعر يتحدد عند الطلب</option>
                          </select>
                        </div>

                        {formData.priceType === 'fixed' && (
                          <div className="form-group">
                            <label className="form-label">
                              <DollarSign size={15} />
                              سعر البيع للزبون (د.ل) *
                            </label>
                            <input
                              type="number"
                              name="price"
                              className="form-control"
                              value={formData.price}
                              onChange={handleChange}
                              required
                              min="0"
                              step="0.01"
                              placeholder="0.00"
                            />
                          </div>
                        )}

                        <div className="form-group">
                          <label className="form-label">سعر الشراء / التكلفة عليك (د.ل) *</label>
                          <input
                            type="number"
                            name="purchasePrice"
                            className="form-control"
                            value={formData.purchasePrice}
                            onChange={handleChange}
                            required
                            min="0"
                            step="0.01"
                            placeholder="لحساب الأرباح بدقة"
                          />
                        </div>

                        <div className="form-group">
                          <label className="form-label">
                            <Calendar size={15} />
                            تاريخ الشراء / دخول المخزن *
                          </label>
                          <input
                            type="date"
                            name="purchaseDate"
                            className="form-control"
                            value={formData.purchaseDate}
                            onChange={handleChange}
                            required
                          />
                        </div>
                      </div>
                    </div>
                  )}

                  {/* TAB 3: CAR COMPATIBILITY */}
                  {activeModalTab === 'car' && (
                    <div className="form-tab-content">
                      <div className="form-grid">
                        <div className="form-group">
                          <label className="form-label">نوع / ماركة السيارة</label>
                          <input
                            type="text"
                            name="carType"
                            className="form-control"
                            placeholder="مثال: تويوتا، هيونداي، مرسيدس..."
                            value={formData.carType}
                            onChange={handleChange}
                          />
                        </div>

                        <div className="form-group">
                          <label className="form-label">موديل / طراز السيارة</label>
                          <input
                            type="text"
                            name="carModel"
                            className="form-control"
                            placeholder="مثال: كامري، سوناتا، كورولا..."
                            value={formData.carModel}
                            onChange={handleChange}
                          />
                        </div>

                        <div className="form-group">
                          <label className="form-label">سنة الصنع / الموديل</label>
                          <input
                            type="text"
                            name="year"
                            className="form-control"
                            placeholder="مثال: 2018 - 2022"
                            value={formData.year}
                            onChange={handleChange}
                          />
                        </div>
                      </div>
                    </div>
                  )}
                </div>

                <div className="modal-footer">
                  <div className="modal-footer-nav">
                    {activeModalTab !== 'basic' && (
                      <button
                        type="button"
                        className="btn btn-ghost"
                        onClick={() => {
                          if (activeModalTab === 'car') setActiveModalTab('pricing');
                          else if (activeModalTab === 'pricing') setActiveModalTab('basic');
                        }}
                      >
                        السابق
                      </button>
                    )}
                    {activeModalTab !== 'car' && (
                      <button
                        type="button"
                        className="btn btn-outline btn-sm"
                        onClick={() => {
                          if (activeModalTab === 'basic') setActiveModalTab('pricing');
                          else if (activeModalTab === 'pricing') setActiveModalTab('car');
                        }}
                      >
                        التالي
                      </button>
                    )}
                  </div>

                  <div className="modal-footer-actions">
                    <button type="button" className="btn btn-outline" onClick={closeModal}>
                      إلغاء
                    </button>
                    <button type="submit" className="btn btn-primary">
                      {editingProduct ? 'حفظ التعديلات' : 'إضافة القطعة للمخزون'}
                    </button>
                  </div>
                </div>
              </form>
            </motion.div>
          </div>
        )}
      </AnimatePresence>
    </div>
  );
};

export default ProductManager;
