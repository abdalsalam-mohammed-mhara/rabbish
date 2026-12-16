import React, { useState } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import {
  Truck,
  Package,
  CheckCircle,
  Clock,
  MapPin,
  Phone,
  DollarSign,
  X,
  Navigation,
  Store,
  Calendar,
  CheckCircle2,
  TrendingUp,
  AlertCircle,
  ArrowRight,
  ShieldCheck,
  UserCheck
} from 'lucide-react';
import { useOrders } from '../../contexts/OrderContext';
import { useAuth } from '../../contexts/AuthContext';
import './DeliveryDashboard.css';

const statusLabels = {
  accepted: 'جاهز للاستلام',
  delivering: 'قيد التوصيل الآن',
  delivered: 'تم التسليم بنجاح',
};

const DeliveryDashboard = () => {
  const { orders, assignDelivery, declineDelivery, completeDelivery } = useOrders();
  const { currentUser } = useAuth();
  const userId = currentUser?.id || 'u6';

  const [activeTab, setActiveTab] = useState('available'); // 'available' | 'active' | 'completed'

  const myDeliveries = orders.filter(o => o.driverId === userId);
  const activeDeliveries = myDeliveries.filter(o => o.status === 'delivering');
  const completedDeliveries = myDeliveries.filter(o => o.status === 'delivered');

  const availableOrders = orders.filter(
    o => o.status === 'accepted' && !o.driverId && !(o.deliveryDeclinedBy || []).includes(userId)
  );

  const earnings = completedDeliveries.length * 15;

  const stats = [
    {
      title: 'طلبات متاحة للاستلام',
      value: availableOrders.length,
      subtext: 'جاهزة في المتاجر للتوصيل',
      icon: Package,
      gradient: 'gradient-teal',
      trend: `${availableOrders.length} طلب متاح`
    },
    {
      title: 'توصيلات قيد التنفيذ',
      value: activeDeliveries.length,
      subtext: 'جاري تسليمها للعملاء',
      icon: Truck,
      gradient: 'gradient-amber',
      trend: activeDeliveries.length > 0 ? 'نشط الآن' : 'لا توجد مهام جارية'
    },
    {
      title: 'إجمالي الشحنات المسلّمة',
      value: completedDeliveries.length,
      subtext: 'تم تسليمها بنجاح',
      icon: CheckCircle,
      gradient: 'gradient-emerald',
      trend: '100% نسبة الإنجاز'
    },
    {
      title: 'أرباح التوصيل المتراكمة',
      value: `${earnings} د.ل`,
      subtext: '15 د.ل لكل شحنة مكتملة',
      icon: DollarSign,
      gradient: 'gradient-orange',
      trend: '+15 د.ل لكل طلب'
    },
  ];

  const handleAcceptOrder = (orderId) => {
    assignDelivery(orderId, userId);
    setActiveTab('active');
  };

  const handleComplete = (orderId) => {
    completeDelivery(orderId);
  };

  return (
    <div className="delivery-dashboard-root">
      {/* Driver Header Banner */}
      <motion.div
        className="delivery-hero-banner glass-panel"
        initial={{ y: -20, opacity: 0 }}
        animate={{ y: 0, opacity: 1 }}
        transition={{ duration: 0.4 }}
      >
        <div className="hero-content">
          <div className="driver-status-badge">
            <span className="live-status-dot" />
            <span>مندوب توصيل معتمد</span>
          </div>
          <h2>مرحباً، {currentUser?.name || 'كابتن التوصيل'} 👋</h2>
          <p>إليك ملخص مهام التوصيل اليوم. استلم الطلبات القريبة منك وحقق عائداً مجزياً.</p>
        </div>

        <div className="driver-car-badge">
          <div className="icon-wrap">
            <Truck size={24} />
          </div>
          <div>
            <strong>جاهز لتلقي الطلبات</strong>
            <small>تسليم سريع وموثوق</small>
          </div>
        </div>
      </motion.div>

      {/* Driver Stats Grid */}
      <div className="delivery-stats-grid">
        {stats.map((stat, i) => (
          <motion.div
            key={i}
            className="glass-card delivery-stat-card"
            initial={{ y: 20, opacity: 0 }}
            animate={{ y: 0, opacity: 1 }}
            transition={{ delay: i * 0.08, duration: 0.4 }}
            whileHover={{ y: -4 }}
          >
            <div className="stat-card-header">
              <div className={`delivery-stat-icon ${stat.gradient}`}>
                <stat.icon size={24} />
              </div>
              <span className="stat-trend-tag">{stat.trend}</span>
            </div>
            <div className="stat-card-details">
              <span className="stat-card-title">{stat.title}</span>
              <h3 className="stat-card-value">{stat.value}</h3>
              <p className="stat-card-sub">{stat.subtext}</p>
            </div>
          </motion.div>
        ))}
      </div>

      {/* Dashboard Tabs */}
      <div className="delivery-nav-tabs glass-panel">
        <button
          className={`delivery-tab-btn ${activeTab === 'available' ? 'active' : ''}`}
          onClick={() => setActiveTab('available')}
        >
          <Package size={17} />
          <span>الطلبات المتاحة للتوصيل</span>
          {availableOrders.length > 0 && (
            <span className="tab-counter highlight">{availableOrders.length}</span>
          )}
        </button>

        <button
          className={`delivery-tab-btn ${activeTab === 'active' ? 'active' : ''}`}
          onClick={() => setActiveTab('active')}
        >
          <Truck size={17} />
          <span>توصيلاتي النشطة</span>
          {activeDeliveries.length > 0 && (
            <span className="tab-counter active-counter">{activeDeliveries.length}</span>
          )}
        </button>

        <button
          className={`delivery-tab-btn ${activeTab === 'completed' ? 'active' : ''}`}
          onClick={() => setActiveTab('completed')}
        >
          <CheckCircle size={17} />
          <span>الشحنات المكتملة</span>
          <span className="tab-counter">{completedDeliveries.length}</span>
        </button>
      </div>

      {/* TAB 1: AVAILABLE ORDERS */}
      {activeTab === 'available' && (
        <motion.div
          className="delivery-tab-pane"
          initial={{ opacity: 0, y: 15 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.3 }}
        >
          {availableOrders.length === 0 ? (
            <div className="glass-panel delivery-empty-state">
              <div className="empty-icon-wrap">
                <Truck size={48} />
              </div>
              <h3>لا توجد طلبات جديدة متاحة حالياً</h3>
              <p>ستظهر الشحنات فور تجهيزها واعتمادها من قبل المتاجر القريبة منك.</p>
            </div>
          ) : (
            <div className="delivery-cards-grid">
              {availableOrders.map(order => (
                <motion.div
                  key={order.id}
                  className="delivery-order-card map-card glass-panel"
                  whileHover={{ y: -4 }}
                  transition={{ duration: 0.2 }}
                >
                  <div className="map-card-header">
                    <div className="order-number-box">
                      <span className="order-tag">طلب #{String(order.id).slice(-4)}</span>
                      <span className="order-time-stamp">جاهز للشحن</span>
                    </div>
                    <div className="fare-badge">
                      <DollarSign size={15} />
                      <span>15 د.ل ربح المندوب</span>
                    </div>
                  </div>

                  {/* Route Visualizer (Store -> Destination) */}
                  <div className="route-visualizer-box">
                    <div className="route-node pickup">
                      <div className="node-marker store-marker">
                        <Store size={14} />
                      </div>
                      <div className="node-details">
                        <span className="node-type">موقع المتجر (الاستلام)</span>
                        <strong className="node-name">{order.storeName || 'متجر رابش المعتمد'}</strong>
                      </div>
                    </div>

                    <div className="route-line-connector">
                      <div className="connector-dot" />
                      <div className="connector-dot" />
                    </div>

                    <div className="route-node dropoff">
                      <div className="node-marker drop-marker">
                        <MapPin size={14} />
                      </div>
                      <div className="node-details">
                        <span className="node-type">عنوان العميل (التسليم)</span>
                        <strong className="node-name">{order.deliveryAddress || 'طرابلس - وسط البلاد'}</strong>
                      </div>
                    </div>
                  </div>

                  {/* Product & Payment Summary */}
                  <div className="order-package-info">
                    <div className="package-name-row">
                      <Package size={16} className="pkg-icon" />
                      <span>{order.productName}</span>
                    </div>
                    <div className="package-price-row">
                      <span className="price-label">المبلغ المطلوب تحصيله من الزبون:</span>
                      <strong className="customer-due-price">
                        {order.price || order.proposedPrice || 0} د.ل
                      </strong>
                    </div>
                  </div>

                  {/* Action Buttons: Accept & Decline */}
                  <div className="delivery-card-actions">
                    <button
                      className="btn btn-outline decline-btn"
                      onClick={() => declineDelivery(order.id, userId)}
                      title="تخطي هذا الطلب وعدم عرضه مجدداً"
                    >
                      <X size={16} />
                      تخطي
                    </button>
                    <button
                      className="btn btn-primary accept-btn"
                      onClick={() => handleAcceptOrder(order.id)}
                    >
                      <Truck size={17} />
                      قبول والبدء بالتوصيل
                    </button>
                  </div>
                </motion.div>
              ))}
            </div>
          )}
        </motion.div>
      )}

      {/* TAB 2: ACTIVE DELIVERIES */}
      {activeTab === 'active' && (
        <motion.div
          className="delivery-tab-pane"
          initial={{ opacity: 0, y: 15 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.3 }}
        >
          {activeDeliveries.length === 0 ? (
            <div className="glass-panel delivery-empty-state">
              <div className="empty-icon-wrap amber">
                <Clock size={48} />
              </div>
              <h3>لا توجد شحنات قيد التوصيل الآن</h3>
              <p>قم بالانتقال إلى تبويب "الطلبات المتاحة" واختر شحنة جديدة للبدء في توصيلها.</p>
            </div>
          ) : (
            <div className="delivery-cards-grid active-mode">
              {activeDeliveries.map(order => (
                <motion.div
                  key={order.id}
                  className="delivery-order-card active-card glass-panel"
                  whileHover={{ y: -3 }}
                >
                  <div className="active-card-top-alert">
                    <div className="pulsing-live-indicator">
                      <span className="pulse-ping" />
                      <span className="pulse-core" />
                      <span>الشحنة قيد التوصيل الآن</span>
                    </div>
                    <span className="order-tag">#{String(order.id).slice(-4)}</span>
                  </div>

                  {/* Active Delivery Progress Bar */}
                  <div className="active-progress-step-tracker">
                    <div className="step-point done">
                      <div className="point-icon"><CheckCircle2 size={13} /></div>
                      <span>تم الاستلام</span>
                    </div>
                    <div className="step-bar active" />
                    <div className="step-point current">
                      <div className="point-icon"><Truck size={13} /></div>
                      <span>في الطريق للعميل</span>
                    </div>
                    <div className="step-bar" />
                    <div className="step-point pending">
                      <div className="point-icon"><CheckCircle size={13} /></div>
                      <span>التسليم للزبون</span>
                    </div>
                  </div>

                  {/* Destination & Customer details */}
                  <div className="active-details-box">
                    <div className="active-info-line">
                      <Package size={17} className="muted-icon" />
                      <div>
                        <span className="label-dim">المنتج المشحون</span>
                        <strong className="content-bold">{order.productName}</strong>
                      </div>
                    </div>

                    <div className="active-info-line">
                      <MapPin size={17} className="muted-icon" />
                      <div>
                        <span className="label-dim">عنوان التسليم</span>
                        <strong className="content-bold">{order.deliveryAddress || 'طرابلس'}</strong>
                      </div>
                    </div>

                    <div className="active-info-line">
                      <Phone size={17} className="muted-icon" />
                      <div>
                        <span className="label-dim">اسم ورقم العميل</span>
                        <strong className="content-bold">{order.userName || 'زبون رابش'}</strong>
                      </div>
                    </div>

                    <div className="collection-amount-banner">
                      <span>المبلغ المطلوب استلامه نقداً:</span>
                      <strong>{order.price || order.proposedPrice || 0} د.ل</strong>
                    </div>
                  </div>

                  {/* Complete Delivery Button */}
                  <button
                    className="btn btn-success complete-delivery-btn"
                    onClick={() => handleComplete(order.id)}
                  >
                    <CheckCircle2 size={19} />
                    <span>تأكيد تسليم الشحنة واستلام المبلغ</span>
                  </button>
                </motion.div>
              ))}
            </div>
          )}
        </motion.div>
      )}

      {/* TAB 3: COMPLETED DELIVERIES */}
      {activeTab === 'completed' && (
        <motion.div
          className="delivery-tab-pane"
          initial={{ opacity: 0, y: 15 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ duration: 0.3 }}
        >
          {completedDeliveries.length === 0 ? (
            <div className="glass-panel delivery-empty-state">
              <div className="empty-icon-wrap green">
                <CheckCircle size={48} />
              </div>
              <h3>لم تكتمل أي شحنات بعد</h3>
              <p>ستظهر الشحنات التي قمت بتسليمها بنجاح مع تفاصيل الأرباح المحققة هنا.</p>
            </div>
          ) : (
            <div className="completed-deliveries-list">
              {completedDeliveries.map(order => (
                <div key={order.id} className="completed-row-card glass-panel">
                  <div className="completed-left-info">
                    <div className="completed-icon-badge">
                      <CheckCircle2 size={22} />
                    </div>
                    <div>
                      <h4 className="completed-product">{order.productName}</h4>
                      <div className="completed-meta">
                        <span>طلب #{String(order.id).slice(-4)}</span>
                        <span>•</span>
                        <span>العميل: {order.userName || 'عميل'}</span>
                        <span>•</span>
                        <span className="completed-address">
                          <MapPin size={12} style={{ display: 'inline' }} /> {order.deliveryAddress || 'طرابلس'}
                        </span>
                      </div>
                    </div>
                  </div>

                  <div className="completed-right-badge">
                    <span className="driver-earning-pill">+15 د.ل ربح التوصيل</span>
                    <span className="delivery-time-stamp">
                      {new Date(order.createdAt).toLocaleDateString('ar-LY')}
                    </span>
                  </div>
                </div>
              ))}
            </div>
          )}
        </motion.div>
      )}
    </div>
  );
};

export default DeliveryDashboard;
