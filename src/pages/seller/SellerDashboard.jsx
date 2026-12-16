import React, { useState } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import {
  Package,
  ShoppingCart,
  TrendingUp,
  Search,
  Filter,
  CheckCircle,
  Clock,
  Truck,
  AlertCircle,
  Car,
  Image as ImageIcon,
  DollarSign,
  User,
  Calendar,
  Layers,
  ArrowUpRight
} from 'lucide-react';
import { useStore } from '../../contexts/StoreContext';
import { useOrders } from '../../contexts/OrderContext';
import { useAuth } from '../../contexts/AuthContext';
import './SellerDashboard.css';

const statusConfig = {
  pending: { label: 'قيد الانتظار', color: 'warning', icon: Clock },
  priced: { label: 'تم اقتراح السعر', color: 'info', icon: AlertCircle },
  accepted: { label: 'مقبول وجاهز', color: 'primary', icon: CheckCircle },
  delivering: { label: 'جاري التوصيل', color: 'purple', icon: Truck },
  delivered: { label: 'تم التسليم', color: 'success', icon: CheckCircle },
  rejected: { label: 'مرفوض', color: 'error', icon: AlertCircle }
};

const SellerDashboard = () => {
  const { products, categories } = useStore();
  const { orders, proposePrice, updateOrderStatus } = useOrders();
  const { currentUser } = useAuth();
  const [activeTab, setActiveTab] = useState('orders');
  const [searchTerm, setSearchTerm] = useState('');
  const [orderFilter, setOrderFilter] = useState('all');

  const storeId = currentUser?.storeId || 's1';
  const permissions = currentUser?.permissions || ['products', 'orders'];

  const storeProducts = products.filter(p => p.storeId === storeId);
  const storeOrders = orders.filter(o => o.storeId === storeId);

  const filteredProducts = storeProducts.filter(p =>
    (p.name || '').toLowerCase().includes(searchTerm.toLowerCase()) ||
    (p.description || '').toLowerCase().includes(searchTerm.toLowerCase()) ||
    (p.carType || '').toLowerCase().includes(searchTerm.toLowerCase()) ||
    (p.carModel || '').toLowerCase().includes(searchTerm.toLowerCase())
  );

  const filteredOrders = storeOrders.filter(order => {
    if (orderFilter === 'all') return true;
    if (orderFilter === 'active') return ['pending', 'priced', 'accepted', 'delivering'].includes(order.status);
    return order.status === orderFilter;
  });

  const activeOrdersCount = storeOrders.filter(o => ['pending', 'priced', 'accepted'].includes(o.status)).length;
  const completedOrdersCount = storeOrders.filter(o => o.status === 'delivered').length;

  const stats = [
    {
      title: 'إجمالي منتجات المخزون',
      value: storeProducts.length,
      subtext: `${storeProducts.reduce((sum, p) => sum + (Number(p.stock) || 0), 0)} قطعة متوفرة`,
      icon: Package,
      gradient: 'gradient-teal',
      trend: 'أصناف مسجلة'
    },
    {
      title: 'الطلبات النشطة والجارية',
      value: activeOrdersCount,
      subtext: 'بحاجة للمتابعة والتجهيز',
      icon: ShoppingCart,
      gradient: 'gradient-amber',
      trend: activeOrdersCount > 0 ? 'نشطة الآن' : 'لا توجد طلبات جارية'
    },
    {
      title: 'الطلبات المكتملة المسلّمة',
      value: completedOrdersCount,
      subtext: 'تم تسليمها للعملاء',
      icon: TrendingUp,
      gradient: 'gradient-emerald',
      trend: `${storeOrders.length > 0 ? Math.round((completedOrdersCount / storeOrders.length) * 100) : 0}% نسبة الإنجاز`
    },
  ];

  const currency = new Intl.NumberFormat('ar-LY');

  return (
    <div className="seller-dashboard-root">
      {/* Header Banner */}
      <motion.div
        className="seller-hero-banner glass-panel"
        initial={{ y: -20, opacity: 0 }}
        animate={{ y: 0, opacity: 1 }}
        transition={{ duration: 0.4 }}
      >
        <div className="seller-header-text">
          <div className="seller-role-badge">
            <span className="seller-status-dot" />
            <span>لوحة البائع والمبيعات</span>
          </div>
          <h2>أهلاً بك، {currentUser?.name || 'البائع'} 👋</h2>
          <p>
            تابع الطلبات الواردة، راجع حركة المخزون، وتحكم في عروض الأسعار المسجلة لمتجرك.
          </p>
        </div>

        <div className="seller-perms-banner">
          <span className="perms-title">صلاحيات حسابك:</span>
          <div className="perms-chips">
            {permissions.includes('orders') && <span className="p-chip">الطلبات والتسعير</span>}
            {permissions.includes('products') && <span className="p-chip">المنتجات والمخزون</span>}
          </div>
        </div>
      </motion.div>

      {/* Stats Cards */}
      <div className="seller-stats-grid">
        {stats.map((stat, i) => (
          <motion.div
            key={i}
            className="glass-card seller-stat-card"
            initial={{ y: 20, opacity: 0 }}
            animate={{ y: 0, opacity: 1 }}
            transition={{ delay: i * 0.08, duration: 0.4 }}
            whileHover={{ y: -4 }}
          >
            <div className="seller-stat-header">
              <div className={`seller-stat-icon ${stat.gradient}`}>
                <stat.icon size={24} />
              </div>
              <span className="stat-trend-tag">{stat.trend}</span>
            </div>
            <div className="seller-stat-info">
              <span className="stat-title">{stat.title}</span>
              <h3 className="stat-value">{stat.value}</h3>
              <p className="stat-subtext">{stat.subtext}</p>
            </div>
          </motion.div>
        ))}
      </div>

      {/* Modern Tabs Navigation */}
      <div className="seller-tabs-container">
        <div className="seller-nav-tabs glass-panel">
          {permissions.includes('orders') && (
            <button
              className={`seller-tab-btn ${activeTab === 'orders' ? 'active' : ''}`}
              onClick={() => setActiveTab('orders')}
            >
              <ShoppingCart size={18} />
              <span>الطلبات الواردة</span>
              <span className="tab-pill">{storeOrders.length}</span>
              {activeTab === 'orders' && (
                <motion.div layoutId="sellerActiveIndicator" className="active-tab-indicator" />
              )}
            </button>
          )}

          {permissions.includes('products') && (
            <button
              className={`seller-tab-btn ${activeTab === 'products' ? 'active' : ''}`}
              onClick={() => setActiveTab('products')}
            >
              <Package size={18} />
              <span>أصناف المخزون</span>
              <span className="tab-pill">{storeProducts.length}</span>
              {activeTab === 'products' && (
                <motion.div layoutId="sellerActiveIndicator" className="active-tab-indicator" />
              )}
            </button>
          )}
        </div>
      </div>

      {/* TAB 1: ORDERS */}
      {activeTab === 'orders' && permissions.includes('orders') && (
        <motion.div
          className="seller-tab-pane"
          initial={{ opacity: 0, y: 15 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.3 }}
        >
          <div className="orders-panel-header glass-panel">
            <div className="panel-title-group">
              <h3>قائمة طلبات العملاء ({filteredOrders.length})</h3>
              <p>استعرض الطلبات وتابع حالتها مع العملاء والمناديب</p>
            </div>

            <div className="orders-filter-chips">
              <button
                className={`order-filter-chip ${orderFilter === 'all' ? 'active' : ''}`}
                onClick={() => setOrderFilter('all')}
              >
                الكل ({storeOrders.length})
              </button>
              <button
                className={`order-filter-chip ${orderFilter === 'active' ? 'active' : ''}`}
                onClick={() => setOrderFilter('active')}
              >
                النشطة ({activeOrdersCount})
              </button>
              <button
                className={`order-filter-chip ${orderFilter === 'delivered' ? 'active' : ''}`}
                onClick={() => setOrderFilter('delivered')}
              >
                المكتملة ({completedOrdersCount})
              </button>
            </div>
          </div>

          {filteredOrders.length === 0 ? (
            <div className="glass-panel seller-empty-state">
              <div className="empty-icon-box">
                <ShoppingCart size={48} />
              </div>
              <h4>لا توجد طلبات تطابق هذا القسم</h4>
              <p>ستظهر الطلبات الجديدة هنا فور قيام الزبائن بطلب قطع الغيار من متجرك.</p>
            </div>
          ) : (
            <div className="seller-orders-stack">
              {filteredOrders.map(order => {
                const conf = statusConfig[order.status] || {
                  label: order.status,
                  color: 'slate',
                  icon: Clock
                };
                const StatusIcon = conf.icon;
                const orderDate = new Date(order.createdAt).toLocaleDateString('ar-LY', {
                  month: 'short',
                  day: 'numeric'
                });

                return (
                  <motion.div
                    key={order.id}
                    className="seller-order-card glass-panel"
                    whileHover={{ y: -2 }}
                    transition={{ duration: 0.2 }}
                  >
                    <div className="order-left-summary">
                      <div className="order-icon-avatar">
                        <Package size={22} />
                      </div>
                      <div className="order-text-details">
                        <div className="order-title-row">
                          <h4 className="order-item-title">{order.productName}</h4>
                          <span className="order-qty-badge">الكمية: {order.quantity || 1}</span>
                        </div>
                        <div className="order-sub-meta">
                          <span className="order-user-name">
                            <User size={13} style={{ display: 'inline', verticalAlign: 'middle', marginLeft: '3px' }} />
                            {order.userName || 'عميل'}
                          </span>
                          <span className="meta-sep">•</span>
                          <span className="order-date-text">
                            <Calendar size={13} style={{ display: 'inline', verticalAlign: 'middle', marginLeft: '3px' }} />
                            {orderDate}
                          </span>
                          {order.deliveryAddress && (
                            <>
                              <span className="meta-sep">•</span>
                              <span className="order-addr-text">{order.deliveryAddress}</span>
                            </>
                          )}
                        </div>
                      </div>
                    </div>

                    <div className="order-right-actions">
                      <span className={`seller-status-pill ${conf.color}`}>
                        <StatusIcon size={13} />
                        {conf.label}
                      </span>

                      <div className="order-pricing-box">
                        {order.price ? (
                          <div className="final-price-box">
                            <span className="price-num">{currency.format(order.price)}</span>
                            <span className="currency-tag">د.ل</span>
                          </div>
                        ) : order.proposedPrice ? (
                          <div className="proposed-price-box">
                            <span className="proposed-num">{currency.format(order.proposedPrice)} د.ل</span>
                            <small className="proposed-note">(عرض مقترح)</small>
                          </div>
                        ) : (
                          <span className="pending-quote-tag">بانتظار التسعير</span>
                        )}
                      </div>
                    </div>
                  </motion.div>
                );
              })}
            </div>
          )}
        </motion.div>
      )}

      {/* TAB 2: PRODUCTS */}
      {activeTab === 'products' && permissions.includes('products') && (
        <motion.div
          className="seller-tab-pane"
          initial={{ opacity: 0, y: 15 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.3 }}
        >
          <div className="products-panel-header glass-panel">
            <div className="panel-title-group">
              <h3>قطع ومخزون المتجر ({filteredProducts.length})</h3>
              <p>تصفح الأصناف المعروضة وحالة توفرها في المستودع</p>
            </div>

            <div className="seller-search-box">
              <Search size={17} className="search-ico" />
              <input
                type="text"
                placeholder="بحث بالاسم، التصنيف، الموديل..."
                value={searchTerm}
                onChange={(e) => setSearchTerm(e.target.value)}
                className="seller-search-input"
              />
            </div>
          </div>

          {filteredProducts.length === 0 ? (
            <div className="glass-panel seller-empty-state">
              <div className="empty-icon-box">
                <Package size={48} />
              </div>
              <h4>لا توجد منتجات تطابق البحث</h4>
              <p>جرب كتابة اسم قطعة أخرى أو تفقد قائمة المنتجات الكاملة في لوحة التحكم.</p>
            </div>
          ) : (
            <div className="seller-products-cards-grid">
              {filteredProducts.map(product => {
                const catName = categories.find(c => c.id === product.categoryId)?.name || 'عام';
                const isOutOfStock = Number(product.stock) <= 0;

                return (
                  <motion.div
                    key={product.id}
                    className="seller-product-item-card glass-panel"
                    whileHover={{ y: -4 }}
                    transition={{ duration: 0.2 }}
                  >
                    <div className="product-card-top-media">
                      {product.image || product.imageUrl ? (
                        <img
                          src={product.image || product.imageUrl}
                          alt={product.name}
                          className="product-thumbnail-img"
                        />
                      ) : (
                        <div className="product-media-empty">
                          <Package size={34} />
                        </div>
                      )}

                      <span className="cat-badge-overlay">{catName}</span>
                    </div>

                    <div className="product-card-details">
                      <h4 className="product-item-title">{product.name}</h4>

                      {(product.carType || product.carModel || product.year) && (
                        <div className="car-badge-line">
                          <Car size={13} />
                          <span>
                            {[product.carType, product.carModel, product.year].filter(Boolean).join(' ')}
                          </span>
                        </div>
                      )}

                      <div className="product-meta-chips-row">
                        <span className={`condition-tag ${product.condition}`}>
                          {product.condition === 'new' ? 'جديد' : product.condition === 'used' ? 'مستعمل' : 'مجدد'}
                        </span>
                        <span className={`stock-tag ${isOutOfStock ? 'out' : 'ok'}`}>
                          {isOutOfStock ? 'نفد من المخزون' : `المخزون: ${product.stock}`}
                        </span>
                      </div>

                      <div className="product-price-row-footer">
                        {product.priceType === 'fixed' ? (
                          <div className="price-container">
                            <strong className="price-val">{currency.format(product.price)}</strong>
                            <span className="curr">د.ل</span>
                          </div>
                        ) : (
                          <span className="on-demand-label">السعر عند الطلب</span>
                        )}

                        {product.purchasePrice ? (
                          <span className="cost-tag" title="سعر الشراء">
                            تكلفة: {product.purchasePrice} د.ل
                          </span>
                        ) : null}
                      </div>
                    </div>
                  </motion.div>
                );
              })}
            </div>
          )}
        </motion.div>
      )}
    </div>
  );
};

export default SellerDashboard;
