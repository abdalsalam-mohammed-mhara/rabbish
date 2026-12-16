import React, { useState, useMemo } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { 
  Package, 
  Clock, 
  CheckCircle, 
  XCircle, 
  Truck, 
  BadgeCheck, 
  Check, 
  Store, 
  Calendar, 
  FileText, 
  ArrowLeft, 
  LogIn, 
  DollarSign, 
  Tag, 
  Filter, 
  ShoppingBag,
  AlertTriangle
} from 'lucide-react';
import { Link } from 'react-router-dom';
import { useAuth } from '../../contexts/AuthContext';
import { useOrders } from '../../contexts/OrderContext';
import './MyOrders.css';

const ORDER_STEPS = [
  { key: 'pending', label: 'تم الإرسال', icon: Package },
  { key: 'priced', label: 'عرض السعر', icon: Tag },
  { key: 'accepted', label: 'تم التأكيد', icon: CheckCircle },
  { key: 'delivering', label: 'جاري التوصيل', icon: Truck },
  { key: 'delivered', label: 'تم الاستلام', icon: BadgeCheck }
];

const containerVariants = {
  hidden: { opacity: 0 },
  visible: {
    opacity: 1,
    transition: {
      staggerChildren: 0.1
    }
  }
};

const itemVariants = {
  hidden: { opacity: 0, y: 20 },
  visible: { 
    opacity: 1, 
    y: 0,
    transition: { type: 'spring', stiffness: 300, damping: 24 }
  }
};

const MyOrders = () => {
  const { currentUser } = useAuth();
  const { orders, acceptPrice, rejectOrder } = useOrders();
  const [activeFilter, setActiveFilter] = useState('all');

  const userOrders = useMemo(() => {
    return orders
      .filter(order => order.userId === currentUser?.id)
      .sort((a, b) => new Date(b.createdAt || 0).getTime() - new Date(a.createdAt || 0).getTime());
  }, [orders, currentUser?.id]);

  const filteredOrders = useMemo(() => {
    if (activeFilter === 'all') return userOrders;
    if (activeFilter === 'pending') return userOrders.filter(o => o.status === 'pending');
    if (activeFilter === 'priced') return userOrders.filter(o => o.status === 'priced');
    if (activeFilter === 'delivering') return userOrders.filter(o => o.status === 'accepted' || o.status === 'delivering');
    if (activeFilter === 'delivered') return userOrders.filter(o => o.status === 'delivered');
    if (activeFilter === 'rejected') return userOrders.filter(o => o.status === 'rejected');
    return userOrders;
  }, [userOrders, activeFilter]);

  const stats = useMemo(() => {
    return {
      total: userOrders.length,
      priced: userOrders.filter(o => o.status === 'priced').length,
      delivering: userOrders.filter(o => o.status === 'accepted' || o.status === 'delivering').length,
      delivered: userOrders.filter(o => o.status === 'delivered').length
    };
  }, [userOrders]);

  const getStatusMeta = (status) => {
    switch (status) {
      case 'pending':
        return {
          text: 'قيد الانتظار',
          className: 'status-pending',
          icon: <Clock size={16} />
        };
      case 'priced':
        return {
          text: 'عرض سعر بانتظار موافقتك',
          className: 'status-priced',
          icon: <Tag size={16} />
        };
      case 'accepted':
        return {
          text: 'تم التأكيد، بانتظار مندوب',
          className: 'status-accepted',
          icon: <CheckCircle size={16} />
        };
      case 'delivering':
        return {
          text: 'قيد التوصيل الآن',
          className: 'status-delivering',
          icon: <Truck size={16} />
        };
      case 'delivered':
        return {
          text: 'تم التسليم بنجاح',
          className: 'status-delivered',
          icon: <BadgeCheck size={16} />
        };
      case 'rejected':
        return {
          text: 'طلب مرفوض / ملغي',
          className: 'status-rejected',
          icon: <XCircle size={16} />
        };
      default:
        return {
          text: 'حالة غير معروفة',
          className: 'status-pending',
          icon: <Package size={16} />
        };
    }
  };

  const getStepProgressIndex = (status) => {
    switch (status) {
      case 'pending': return 0;
      case 'priced': return 1;
      case 'accepted': return 2;
      case 'delivering': return 3;
      case 'delivered': return 4;
      default: return -1;
    }
  };

  const formatDate = (dateString) => {
    if (!dateString) return 'الآن';
    const date = new Date(dateString);
    return date.toLocaleDateString('ar-LY', {
      year: 'numeric',
      month: 'short',
      day: 'numeric',
      hour: '2-digit',
      minute: '2-digit'
    });
  };

  const formatPrice = (val) => {
    if (val === undefined || val === null || val === '') return null;
    return Number(val).toLocaleString('ar-LY');
  };

  if (!currentUser) {
    return (
      <div className="orders-page">
        <motion.div 
          className="orders-empty-state"
          initial={{ opacity: 0, scale: 0.95 }}
          animate={{ opacity: 1, scale: 1 }}
          transition={{ duration: 0.4 }}
        >
          <div className="empty-state-illustration">
            <LogIn size={44} />
          </div>
          <h3>تسجيل الدخول مطلوب</h3>
          <p>يرجى تسجيل الدخول إلى حسابك لعرض وتتبع جميع طلبات قطع الغيار الخاصة بك.</p>
          <Link to="/login" className="btn btn-primary btn-lg">
            <LogIn size={18} />
            <span>تسجيل الدخول الآن</span>
          </Link>
        </motion.div>
      </div>
    );
  }

  return (
    <div className="orders-page">
      {/* ═══ Page Header Hero ═══ */}
      <motion.div 
        className="orders-hero"
        initial={{ opacity: 0, y: -20 }}
        animate={{ opacity: 1, y: 0 }}
        transition={{ duration: 0.5 }}
      >
        <div className="orders-hero-content">
          <div className="orders-hero-title-group">
            <h1>
              <span className="hero-icon-pill">
                <Package size={26} />
              </span>
              طلباتي ومشترياتي
            </h1>
            <p>تتبع مراحل طلبات قطع الغيار، ووافق على عروض الأسعار من محلات الرابش بكل سهولة</p>
          </div>
          
          <div className="orders-hero-action">
            <Link to="/" className="btn btn-primary">
              <ShoppingBag size={18} />
              <span>تصفح المحلات</span>
            </Link>
          </div>
        </div>
      </motion.div>

      {/* ═══ Stats Summary Cards ═══ */}
      <div className="orders-stats-grid">
        <div className="stat-metric-card">
          <div className="stat-metric-icon total">
            <Package size={22} />
          </div>
          <div className="stat-metric-info">
            <span className="stat-metric-value">{stats.total}</span>
            <span className="stat-metric-label">إجمالي الطلبات</span>
          </div>
        </div>

        <div className="stat-metric-card">
          <div className="stat-metric-icon priced">
            <Tag size={22} />
          </div>
          <div className="stat-metric-info">
            <span className="stat-metric-value">{stats.priced}</span>
            <span className="stat-metric-label">عروض بانتظار موافقتك</span>
          </div>
        </div>

        <div className="stat-metric-card">
          <div className="stat-metric-icon delivering">
            <Truck size={22} />
          </div>
          <div className="stat-metric-info">
            <span className="stat-metric-value">{stats.delivering}</span>
            <span className="stat-metric-label">قيد التجهيز والتوصيل</span>
          </div>
        </div>

        <div className="stat-metric-card">
          <div className="stat-metric-icon delivered">
            <CheckCircle size={22} />
          </div>
          <div className="stat-metric-info">
            <span className="stat-metric-value">{stats.delivered}</span>
            <span className="stat-metric-label">طلبات مكتملة</span>
          </div>
        </div>
      </div>

      {/* ═══ Filter Tabs Bar ═══ */}
      {userOrders.length > 0 && (
        <div className="orders-filter-bar">
          <button 
            type="button"
            className={`orders-tab-btn ${activeFilter === 'all' ? 'active' : ''}`}
            onClick={() => setActiveFilter('all')}
          >
            <span>جميع الطلبات</span>
            <span className="tab-count">{userOrders.length}</span>
          </button>

          <button 
            type="button"
            className={`orders-tab-btn ${activeFilter === 'priced' ? 'active' : ''}`}
            onClick={() => setActiveFilter('priced')}
          >
            <span>عروض الأسعار</span>
            {stats.priced > 0 && <span className="tab-count">{stats.priced}</span>}
          </button>

          <button 
            type="button"
            className={`orders-tab-btn ${activeFilter === 'pending' ? 'active' : ''}`}
            onClick={() => setActiveFilter('pending')}
          >
            <span>بانتظار التسعير</span>
          </button>

          <button 
            type="button"
            className={`orders-tab-btn ${activeFilter === 'delivering' ? 'active' : ''}`}
            onClick={() => setActiveFilter('delivering')}
          >
            <span>قيد التوصيل</span>
            {stats.delivering > 0 && <span className="tab-count">{stats.delivering}</span>}
          </button>

          <button 
            type="button"
            className={`orders-tab-btn ${activeFilter === 'delivered' ? 'active' : ''}`}
            onClick={() => setActiveFilter('delivered')}
          >
            <span>المكتملة</span>
          </button>

          <button 
            type="button"
            className={`orders-tab-btn ${activeFilter === 'rejected' ? 'active' : ''}`}
            onClick={() => setActiveFilter('rejected')}
          >
            <span>الملغية</span>
          </button>
        </div>
      )}

      {/* ═══ Main Orders List ═══ */}
      {userOrders.length === 0 ? (
        <motion.div 
          className="orders-empty-state"
          initial={{ opacity: 0, scale: 0.95 }}
          animate={{ opacity: 1, scale: 1 }}
          transition={{ duration: 0.4 }}
        >
          <div className="empty-state-illustration">
            <Package size={48} />
          </div>
          <h3>لا توجد طلبات حتى الآن</h3>
          <p>لم تقم بإرسال أي طلب للحصول على قطع غيار. تصفح محلات الرابش المعتمدة واطلب قطعتك بكل سهولة.</p>
          <Link to="/" className="btn btn-primary btn-lg">
            <ShoppingBag size={20} />
            <span>تصفح المحلات المعتمدة</span>
          </Link>
        </motion.div>
      ) : filteredOrders.length === 0 ? (
        <div className="orders-empty-state">
          <div className="empty-state-illustration">
            <Filter size={40} />
          </div>
          <h3>لا توجد نتائج في هذا التصنيف</h3>
          <p>لا توجد طلبات مطابقة لهذا الفلتر حالياً. يمكنك التحويل لعرض كل الطلبات.</p>
          <button 
            type="button" 
            className="btn btn-primary"
            onClick={() => setActiveFilter('all')}
          >
            عرض جميع الطلبات
          </button>
        </div>
      ) : (
        <motion.div 
          className="orders-list"
          variants={containerVariants}
          initial="hidden"
          animate="visible"
        >
          <AnimatePresence>
            {filteredOrders.map((order) => {
              const statusMeta = getStatusMeta(order.status);
              const currentStepIdx = getStepProgressIndex(order.status);
              const isRejected = order.status === 'rejected';
              const displayPrice = order.price ?? order.proposedPrice;

              return (
                <motion.div
                  key={order.id}
                  className="order-card-wrapper"
                  variants={itemVariants}
                  layout
                >
                  <div className="modern-order-card">
                    {/* Header Row */}
                    <div className="card-header-row">
                      <div className="order-meta-info">
                        <span className="order-code-badge">
                          #{String(order.id).slice(-6)}
                        </span>
                        <span className="order-date-text">
                          <Calendar size={14} />
                          {formatDate(order.createdAt)}
                        </span>
                      </div>

                      <div className={`status-pill ${statusMeta.className}`}>
                        <span className="status-dot-pulse" />
                        {statusMeta.icon}
                        <span>{statusMeta.text}</span>
                      </div>
                    </div>

                    {/* Content Grid */}
                    <div className="card-content-grid">
                      <div className="product-info-block">
                        <div className="product-icon-avatar">
                          <Package size={28} />
                        </div>
                        <div className="product-title-area">
                          <h3>{order.productName}</h3>
                          <Link 
                            to={`/store/${order.storeId}`} 
                            className="store-attribution-link"
                          >
                            <Store size={15} />
                            <span>المتجر: {order.storeName || 'متجر معتمد'}</span>
                          </Link>
                        </div>
                      </div>

                      {/* Price Box */}
                      <div className="order-pricing-box">
                        <span className="price-title-label">
                          {order.status === 'priced' ? 'عرض السعر المقترح' : 'الإجمالي'}
                        </span>
                        {displayPrice ? (
                          <div className="price-numerical-val">
                            <span>{formatPrice(displayPrice)}</span>
                            <span className="currency-symbol">د.ل</span>
                          </div>
                        ) : (
                          <div className="price-numerical-val awaiting">
                            <Clock size={16} />
                            <span>بانتظار التسعير</span>
                          </div>
                        )}
                      </div>
                    </div>

                    {/* Progress Timeline */}
                    {!isRejected && (
                      <div className="order-tracker-container">
                        <div className="order-timeline-track">
                          {/* Progress Line */}
                          <div className="timeline-progress-bar">
                            <div 
                              className="timeline-progress-fill" 
                              style={{ 
                                width: `${Math.max(0, Math.min(100, (currentStepIdx / (ORDER_STEPS.length - 1)) * 100))}%` 
                              }} 
                            />
                          </div>

                          {ORDER_STEPS.map((step, sIdx) => {
                            const isCompleted = sIdx < currentStepIdx;
                            const isActive = sIdx === currentStepIdx;
                            const StepIcon = step.icon;

                            let stepClass = '';
                            if (isCompleted) stepClass = 'completed';
                            else if (isActive) stepClass = 'active';

                            return (
                              <div key={step.key} className={`timeline-step-item ${stepClass}`}>
                                <div className="timeline-step-circle">
                                  {isCompleted ? <Check size={16} /> : <StepIcon size={16} />}
                                </div>
                                <span className="timeline-step-label">{step.label}</span>
                              </div>
                            );
                          })}
                        </div>
                      </div>
                    )}

                    {/* Rejected Notice */}
                    {isRejected && (
                      <div className="order-rejected-notice">
                        <AlertTriangle size={20} />
                        <div>
                          تم إلغاء هذا الطلب أو رفض عرض السعر. يمكنك تقديم طلب جديد لأي قطعة أخرى عبر محلات رابش.
                        </div>
                      </div>
                    )}

                    {/* Order Notes */}
                    {order.notes && (
                      <div className="order-user-notes-box">
                        <span className="notes-caption-label">
                          <FileText size={14} />
                          ملاحظاتك للطلب:
                        </span>
                        <p className="notes-body-text">{order.notes}</p>
                      </div>
                    )}

                    {/* Action Buttons Row */}
                    <div className="order-action-footer">
                      <Link to={`/store/${order.storeId}`} className="store-link-btn">
                        <Store size={16} />
                        <span>عرض تفاصيل المتجر</span>
                        <ArrowLeft size={14} />
                      </Link>

                      {order.status === 'priced' && (
                        <div style={{ display: 'flex', gap: '0.75rem', flexWrap: 'wrap' }}>
                          <button 
                            type="button"
                            className="btn-price-reject" 
                            onClick={() => rejectOrder(order.id)}
                          >
                            <XCircle size={18} />
                            <span>رفض العرض</span>
                          </button>
                          
                          <button 
                            type="button"
                            className="btn-price-accept" 
                            onClick={() => acceptPrice(order.id)}
                          >
                            <CheckCircle size={18} />
                            <span>موافقة على السعر وتأكيد الطلب</span>
                          </button>
                        </div>
                      )}
                    </div>
                  </div>
                </motion.div>
              );
            })}
          </AnimatePresence>
        </motion.div>
      )}
    </div>
  );
};

export default MyOrders;
