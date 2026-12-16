import React from 'react';
import { motion } from 'framer-motion';
import {
  DollarSign,
  ShoppingBag,
  TrendingUp,
  Package,
  PlusCircle,
  Clock,
  CheckCircle2,
  Truck,
  ArrowUpRight,
  Store,
  Users,
  Settings,
  AlertCircle,
  ChevronLeft,
  Calendar,
  Layers
} from 'lucide-react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { useOrders } from '../../contexts/OrderContext';
import { useStore } from '../../contexts/StoreContext';
import './StoreDashboard.css';

const containerVariants = {
  hidden: { opacity: 0 },
  visible: {
    opacity: 1,
    transition: {
      staggerChildren: 0.08,
      delayChildren: 0.1
    }
  }
};

const itemVariants = {
  hidden: { opacity: 0, y: 20 },
  visible: {
    opacity: 1,
    y: 0,
    transition: { duration: 0.5, ease: [0.16, 1, 0.3, 1] }
  }
};

const statusConfig = {
  pending: { label: 'بانتظار التسعير/التأكيد', color: 'warning', icon: Clock },
  priced: { label: 'بانتظار رد العميل', color: 'info', icon: AlertCircle },
  accepted: { label: 'مقبول وجاهز', color: 'primary', icon: CheckCircle2 },
  delivering: { label: 'قيد التوصيل', color: 'purple', icon: Truck },
  delivered: { label: 'تم التسليم', color: 'success', icon: CheckCircle2 },
  rejected: { label: 'ملغي / مرفوض', color: 'error', icon: AlertCircle }
};

const StoreDashboard = () => {
  const { currentUser } = useAuth();
  const { orders } = useOrders();
  const { products, stores } = useStore();

  const storeId = currentUser?.storeId || 's1';
  const currentStore = stores.find(s => s.id === storeId);
  const storeOrders = orders.filter(order => order.storeId === storeId);
  const storeProducts = products.filter(product => product.storeId === storeId);
  const completedOrders = storeOrders.filter(order => order.status === 'delivered');

  const sales = completedOrders.reduce((total, order) => total + Number(order.price || order.proposedPrice || 0), 0);
  const cost = completedOrders.reduce((total, order) => {
    const product = storeProducts.find(item => item.id === order.productId);
    return total + Number(product?.purchasePrice || 0) * Number(order.quantity || 1);
  }, 0);

  const profit = sales - cost;
  const activeOrders = storeOrders.filter(order => ['pending', 'priced', 'accepted', 'delivering'].includes(order.status)).length;
  const pendingQuotes = storeOrders.filter(order => order.status === 'pending').length;
  const outOfStockCount = storeProducts.filter(p => Number(p.stock) <= 0).length;

  const currency = new Intl.NumberFormat('ar-LY');

  const stats = [
    {
      title: 'إجمالي المبيعات المحققة',
      value: `${currency.format(sales)} د.ل`,
      subtext: `${completedOrders.length} طلب مكتمل`,
      icon: <DollarSign size={26} />,
      gradient: 'gradient-teal',
      trend: '+12% مقارنة بالماضي'
    },
    {
      title: 'الطلبات النشطة والجارية',
      value: activeOrders,
      subtext: `${pendingQuotes} بحاجة لإجراء فوري`,
      icon: <ShoppingBag size={26} />,
      gradient: 'gradient-amber',
      trend: activeOrders > 0 ? 'نشطة الآن' : 'لا توجد طلبات جارية'
    },
    {
      title: 'أصناف المخزون المسجلة',
      value: storeProducts.length,
      subtext: outOfStockCount > 0 ? `${outOfStockCount} صنف نفد من المخزن` : 'جميع الأصناف متوفرة',
      icon: <Package size={26} />,
      gradient: 'gradient-purple',
      trend: `${storeProducts.reduce((sum, p) => sum + (Number(p.stock) || 0), 0)} قطعة إجمالاً`
    },
    {
      title: 'صافي الأرباح التقديرية',
      value: `${currency.format(profit)} د.ل`,
      subtext: 'محسوبة بناءً على سعر الشراء',
      icon: <TrendingUp size={26} />,
      gradient: 'gradient-emerald',
      trend: sales > 0 ? `هامش ${Math.round((profit / sales) * 100)}%` : 'بانتظار مبيعات'
    }
  ];

  const recentOrders = [...storeOrders]
    .sort((a, b) => new Date(b.createdAt) - new Date(a.createdAt))
    .slice(0, 5);

  return (
    <motion.div
      className="store-dashboard-container"
      variants={containerVariants}
      initial="hidden"
      animate="visible"
    >
      {/* Welcome Banner */}
      <motion.div variants={itemVariants} className="dashboard-hero-banner glass-panel">
        <div className="hero-content">
          <div className="hero-badge">
            <Store size={15} />
            <span>{currentStore?.name || 'متجر رابش المعتمد'}</span>
          </div>
          <h1>أهلاً بك، {currentUser?.name || 'مدير المتجر'} 👋</h1>
          <p>
            إليك نظرة شاملة على مؤشرات الأداء، تدفق الطلبات وحالة المخزون اليوم.
          </p>
        </div>
        <div className="hero-actions">
          <Link to="/store-admin/products" className="btn btn-secondary hero-btn">
            <PlusCircle size={18} />
            إضافة قطعة جديدة
          </Link>
          <Link to="/store-admin/orders" className="btn btn-outline hero-btn-outline">
            عرض الطلبات
            <ArrowUpRight size={18} />
          </Link>
        </div>
      </motion.div>

      {/* Quick Action Pills */}
      <motion.div variants={itemVariants} className="quick-actions-bar">
        <Link to="/store-admin/products" className="quick-action-chip">
          <div className="chip-icon teal"><Package size={18} /></div>
          <span>إدارة المنتجات ({storeProducts.length})</span>
        </Link>
        <Link to="/store-admin/orders" className="quick-action-chip">
          <div className="chip-icon amber"><ShoppingBag size={18} /></div>
          <span>طلبات العملاء ({activeOrders} نشطة)</span>
        </Link>
        <Link to="/store-admin/team" className="quick-action-chip">
          <div className="chip-icon purple"><Users size={18} /></div>
          <span>الفريق والفروع</span>
        </Link>
        <Link to="/store-admin/settings" className="quick-action-chip">
          <div className="chip-icon slate"><Settings size={18} /></div>
          <span>إعدادات المتجر</span>
        </Link>
      </motion.div>

      {/* Stats Cards Grid */}
      <div className="stats-grid">
        {stats.map((stat, index) => (
          <motion.div
            key={index}
            variants={itemVariants}
            whileHover={{ y: -4, transition: { duration: 0.2 } }}
            className="stat-card glass-card"
          >
            <div className="stat-card-top">
              <div className={`stat-icon-wrapper ${stat.gradient}`}>
                {stat.icon}
              </div>
              <span className="stat-badge">{stat.trend}</span>
            </div>
            <div className="stat-details">
              <span className="stat-title">{stat.title}</span>
              <h2 className="stat-value">{stat.value}</h2>
              <p className="stat-subtext">{stat.subtext}</p>
            </div>
          </motion.div>
        ))}
      </div>

      {/* Dashboard Main Content Grid */}
      <div className="dashboard-content-grid">
        {/* Recent Orders Section */}
        <motion.div variants={itemVariants} className="recent-orders-card glass-panel">
          <div className="section-card-header">
            <div>
              <h3>أحدث طلبات العملاء</h3>
              <p>آخر التحديثات على طلبات قطع الغيار المسجلة</p>
            </div>
            <Link to="/store-admin/orders" className="view-all-link">
              عرض كل الطلبات
              <ChevronLeft size={16} />
            </Link>
          </div>

          <div className="recent-orders-list">
            {recentOrders.length > 0 ? (
              recentOrders.map(order => {
                const conf = statusConfig[order.status] || {
                  label: order.status,
                  color: 'slate',
                  icon: Clock
                };
                const StatusIcon = conf.icon;
                const orderPrice = order.price ?? order.proposedPrice;

                return (
                  <motion.div
                    key={order.id}
                    className="order-row-item"
                    whileHover={{ x: -4 }}
                    transition={{ duration: 0.2 }}
                  >
                    <div className="order-product-info">
                      <div className="order-avatar">
                        <Package size={20} />
                      </div>
                      <div className="order-texts">
                        <h4 className="order-product-name">{order.productName || 'طلب قطعة غيار'}</h4>
                        <div className="order-meta">
                          <span className="order-customer">{order.userName || 'عميل رابش'}</span>
                          <span className="order-dot">•</span>
                          <span className="order-date">
                            <Calendar size={13} style={{ display: 'inline', verticalAlign: 'middle', marginLeft: '3px' }} />
                            {new Date(order.createdAt).toLocaleDateString('ar-LY', {
                              month: 'short',
                              day: 'numeric'
                            })}
                          </span>
                        </div>
                      </div>
                    </div>

                    <div className="order-status-and-price">
                      <span className={`order-pill-badge ${conf.color}`}>
                        <StatusIcon size={13} />
                        {conf.label}
                      </span>
                      <div className="order-price-display">
                        {orderPrice ? (
                          <>
                            <strong>{currency.format(orderPrice)}</strong>
                            <span className="currency-label">د.ل</span>
                          </>
                        ) : (
                          <span className="unpriced-text">بانتظار تسعيرك</span>
                        )}
                      </div>
                    </div>
                  </motion.div>
                );
              })
            ) : (
              <div className="empty-state-modern">
                <div className="empty-icon-wrap">
                  <ShoppingBag size={48} />
                </div>
                <h4>لا توجد طلبات واردة حالياً</h4>
                <p>فور قيام أحد العملاء بطلب قطعة من متجرك ستظهر تفاصيلها هنا فوراً.</p>
              </div>
            )}
          </div>
        </motion.div>

        {/* Store Performance & Quick Insights Widget */}
        <motion.div variants={itemVariants} className="insights-card glass-panel">
          <div className="section-card-header">
            <div>
              <h3>حالة الأداء السريع</h3>
              <p>نظرة ملخصة على سير عمليات المتجر</p>
            </div>
            <Layers size={20} className="header-icon-muted" />
          </div>

          <div className="insights-body">
            <div className="insight-metric-box">
              <div className="metric-header">
                <span>جاهزية المخزون</span>
                <strong>{storeProducts.length > 0 ? Math.round(((storeProducts.length - outOfStockCount) / storeProducts.length) * 100) : 100}%</strong>
              </div>
              <div className="progress-bar-bg">
                <div
                  className="progress-bar-fill"
                  style={{
                    width: `${storeProducts.length > 0 ? Math.round(((storeProducts.length - outOfStockCount) / storeProducts.length) * 100) : 100}%`
                  }}
                />
              </div>
              <span className="metric-note">
                {outOfStockCount > 0 ? `تحذير: يوجد ${outOfStockCount} أصناف بحاجة لإعادة تعبئة` : 'مخزونك بحالة ممتازة ومكتمل'}
              </span>
            </div>

            <div className="insight-stats-split">
              <div className="split-item">
                <span className="split-label">طلبات التوصيل النشطة</span>
                <span className="split-val">{storeOrders.filter(o => o.status === 'delivering').length}</span>
              </div>
              <div className="split-item">
                <span className="split-label">طلبات بانتظار العميل</span>
                <span className="split-val">{storeOrders.filter(o => o.status === 'priced').length}</span>
              </div>
              <div className="split-item">
                <span className="split-label">الطلبات المكتملة</span>
                <span className="split-val">{completedOrders.length}</span>
              </div>
              <div className="split-item">
                <span className="split-label">نسبة الإنجاز</span>
                <span className="split-val">
                  {storeOrders.length > 0 ? `${Math.round((completedOrders.length / storeOrders.length) * 100)}%` : '0%'}
                </span>
              </div>
            </div>

            <div className="store-tip-banner">
              <AlertCircle size={18} className="tip-icon" />
              <p>
                <strong>نصيحة للبائع:</strong> الاستجابة السريعة لعروض الأسعار ترفع نسبة موافقة العملاء بنسبة 45%.
              </p>
            </div>
          </div>
        </motion.div>
      </div>
    </motion.div>
  );
};

export default StoreDashboard;
