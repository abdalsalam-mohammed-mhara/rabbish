import React, { useState, useMemo } from 'react';
import {
  Check,
  X,
  Clock,
  PackageCheck,
  Send,
  User,
  MapPin,
  FileText,
  DollarSign,
  AlertCircle,
  Package,
  Calendar,
  Truck,
  CheckCircle2,
  Phone,
  Filter
} from 'lucide-react';
import { motion, AnimatePresence } from 'framer-motion';
import { useAuth } from '../../contexts/AuthContext';
import { useOrders } from '../../contexts/OrderContext';
import { useStore } from '../../contexts/StoreContext';
import './OrderManager.css';

const statusConfig = {
  pending: {
    label: 'بانتظار المعالجة / التسعير',
    badgeClass: 'badge-pending',
    step: 1
  },
  priced: {
    label: 'تم إرسال العرض (بانتظار العميل)',
    badgeClass: 'badge-priced',
    step: 2
  },
  accepted: {
    label: 'مقبول وجاهز للتوصيل',
    badgeClass: 'badge-accepted',
    step: 3
  },
  delivering: {
    label: 'قيد التوصيل مع المندوب',
    badgeClass: 'badge-delivering',
    step: 4
  },
  delivered: {
    label: 'تم التسليم بنجاح',
    badgeClass: 'badge-delivered',
    step: 5
  },
  rejected: {
    label: 'تم الرفض / الإلغاء',
    badgeClass: 'badge-rejected',
    step: 0
  }
};

const timelineSteps = [
  { id: 'placed', label: 'تم الطلب' },
  { id: 'pricing', label: 'التسعير والتأكيد' },
  { id: 'ready', label: 'جاهز للاستلام' },
  { id: 'shipping', label: 'جاري التوصيل' },
  { id: 'delivered', label: 'تم التسليم' }
];

const OrderManager = () => {
  const { currentUser } = useAuth();
  const { orders, proposePrice, updateOrderStatus } = useOrders();
  const { products } = useStore();

  const [proposedPrices, setProposedPrices] = useState({});
  const [activeFilter, setActiveFilter] = useState('all');
  const [rejectConfirmId, setRejectConfirmId] = useState(null);

  const storeId = currentUser?.storeId || 's1';
  const storeOrders = orders.filter(order => order.storeId === storeId);

  const filteredOrders = useMemo(() => {
    if (activeFilter === 'all') return storeOrders;
    if (activeFilter === 'action_needed') {
      return storeOrders.filter(o => o.status === 'pending');
    }
    return storeOrders.filter(o => o.status === activeFilter);
  }, [storeOrders, activeFilter]);

  const sendPrice = (order) => {
    const amount = Number(proposedPrices[order.id]);
    if (!Number.isFinite(amount) || amount <= 0) return;
    proposePrice(order.id, amount);
    setProposedPrices(current => ({ ...current, [order.id]: '' }));
  };

  const handleConfirmReject = (orderId) => {
    updateOrderStatus(orderId, 'rejected');
    setRejectConfirmId(null);
  };

  const currency = new Intl.NumberFormat('ar-LY');

  const pendingCount = storeOrders.filter(o => o.status === 'pending').length;
  const pricedCount = storeOrders.filter(o => o.status === 'priced').length;
  const acceptedCount = storeOrders.filter(o => o.status === 'accepted').length;
  const deliveringCount = storeOrders.filter(o => o.status === 'delivering').length;
  const deliveredCount = storeOrders.filter(o => o.status === 'delivered').length;

  return (
    <div className="order-manager-root">
      {/* Header Banner */}
      <div className="order-manager-header glass-panel">
        <div className="header-info-group">
          <div className="header-badge">
            <PackageCheck size={15} />
            <span>لوحة المبيعات والطلبات</span>
          </div>
          <h1>إدارة طلبات المتجر</h1>
          <p>تابع طلبات قطع الغيار، قدّم عروض الأسعار التنافسية، وجهز الشحنات للتوصيل.</p>
        </div>

        {pendingCount > 0 && (
          <div className="action-needed-alert">
            <AlertCircle size={18} />
            <span>يوجد {pendingCount} طلبات بانتظار استجابتك السريعة!</span>
          </div>
        )}
      </div>

      {/* Filter Tabs */}
      <div className="orders-filter-bar glass-panel">
        <div className="filter-tabs-scroll">
          <button
            className={`filter-tab-chip ${activeFilter === 'all' ? 'active' : ''}`}
            onClick={() => setActiveFilter('all')}
          >
            الكل
            <span className="count-pill">{storeOrders.length}</span>
          </button>
          <button
            className={`filter-tab-chip ${activeFilter === 'pending' ? 'active' : ''}`}
            onClick={() => setActiveFilter('pending')}
          >
            بانتظار التسعير/التأكيد
            {pendingCount > 0 && <span className="count-pill highlight">{pendingCount}</span>}
          </button>
          <button
            className={`filter-tab-chip ${activeFilter === 'priced' ? 'active' : ''}`}
            onClick={() => setActiveFilter('priced')}
          >
            عروض مرسلة
            <span className="count-pill">{pricedCount}</span>
          </button>
          <button
            className={`filter-tab-chip ${activeFilter === 'accepted' ? 'active' : ''}`}
            onClick={() => setActiveFilter('accepted')}
          >
            جاهز للتوصيل
            <span className="count-pill">{acceptedCount}</span>
          </button>
          <button
            className={`filter-tab-chip ${activeFilter === 'delivering' ? 'active' : ''}`}
            onClick={() => setActiveFilter('delivering')}
          >
            قيد التوصيل
            <span className="count-pill">{deliveringCount}</span>
          </button>
          <button
            className={`filter-tab-chip ${activeFilter === 'delivered' ? 'active' : ''}`}
            onClick={() => setActiveFilter('delivered')}
          >
            مكتمل
            <span className="count-pill">{deliveredCount}</span>
          </button>
        </div>
      </div>

      {/* Orders List */}
      <div className="orders-cards-stack">
        {filteredOrders.length === 0 ? (
          <div className="glass-panel empty-orders-state">
            <div className="empty-icon-circle">
              <PackageCheck size={52} />
            </div>
            <h3>لا توجد طلبات في هذا القسم</h3>
            <p>
              {activeFilter === 'all'
                ? 'لم يتم تسجيل أي طلبات حتى الآن. ستظهر طلبات الزبائن فور اعتمادها.'
                : 'لا توجد طلبات تطابق الفلتر المحدد حالياً.'}
            </p>
          </div>
        ) : (
          filteredOrders.map((order, index) => {
            const product = products.find(item => item.id === order.productId);
            const needsQuote =
              (product?.priceType === 'on_demand' || product?.priceType === 'dynamic') &&
              order.status === 'pending';
            const statusInfo = statusConfig[order.status] || {
              label: order.status,
              badgeClass: 'badge-pending',
              step: 1
            };

            const orderDate = new Date(order.createdAt).toLocaleDateString('ar-LY', {
              year: 'numeric',
              month: 'long',
              day: 'numeric'
            });

            return (
              <motion.div
                key={order.id}
                initial={{ opacity: 0, y: 16 }}
                animate={{ opacity: 1, y: 0 }}
                transition={{ duration: 0.35, delay: index * 0.04 }}
                className="order-card glass-panel"
              >
                {/* Order Top Bar */}
                <div className="order-card-header">
                  <div className="order-id-meta">
                    <span className="order-number-tag">طلب #{String(order.id).slice(-6)}</span>
                    <span className="order-date-text">
                      <Calendar size={13} />
                      {orderDate}
                    </span>
                  </div>

                  <span className={`order-status-pill ${statusInfo.badgeClass}`}>
                    <span className="status-indicator-dot" />
                    {statusInfo.label}
                  </span>
                </div>

                {/* Progress Timeline (if not rejected) */}
                {order.status !== 'rejected' && (
                  <div className="order-timeline-bar">
                    {timelineSteps.map((step, idx) => {
                      const stepNumber = idx + 1;
                      const isCompleted = statusInfo.step >= stepNumber;
                      const isCurrent = statusInfo.step === stepNumber;

                      return (
                        <div
                          key={step.id}
                          className={`timeline-step ${isCompleted ? 'completed' : ''} ${isCurrent ? 'current' : ''}`}
                        >
                          <div className="timeline-node">
                            {isCompleted ? <Check size={12} /> : <span>{stepNumber}</span>}
                          </div>
                          <span className="timeline-label">{step.label}</span>
                        </div>
                      );
                    })}
                  </div>
                )}

                {/* Main Order Details Body */}
                <div className="order-card-body-grid">
                  {/* Left: Product Information */}
                  <div className="order-product-card-view">
                    <div className="product-summary-top">
                      <div className="product-icon-box">
                        <Package size={24} />
                      </div>
                      <div className="product-details-text">
                        <h4 className="product-title">{order.productName}</h4>
                        <div className="quantity-tag">
                          <span>الكمية المطلوبة: {order.quantity || 1} قطعة</span>
                        </div>
                      </div>
                    </div>

                    <div className="order-price-summary-box">
                      <span className="price-label">السعر الإجمالي:</span>
                      <div className="price-val">
                        {order.price ? (
                          <>
                            <strong>{currency.format(order.price)}</strong>
                            <span> د.ل</span>
                          </>
                        ) : order.proposedPrice ? (
                          <>
                            <strong className="proposed-highlight">{currency.format(order.proposedPrice)}</strong>
                            <span> د.ل (عرض مقترح)</span>
                          </>
                        ) : (
                          <span className="unquoted-badge">في انتظار تحديد السعر</span>
                        )}
                      </div>
                    </div>
                  </div>

                  {/* Right: Customer & Delivery Info */}
                  <div className="order-customer-card-view">
                    <div className="info-row">
                      <User size={16} className="info-icon" />
                      <div className="info-content">
                        <span className="info-label">العميل</span>
                        <strong className="info-val">{order.userName || 'عميل رابش'}</strong>
                      </div>
                    </div>

                    <div className="info-row">
                      <MapPin size={16} className="info-icon" />
                      <div className="info-content">
                        <span className="info-label">عنوان التوصيل</span>
                        <span className="info-val">{order.deliveryAddress || 'لم يحدد العميل العنوان'}</span>
                      </div>
                    </div>

                    {order.notes && (
                      <div className="info-row notes-row">
                        <FileText size={16} className="info-icon" />
                        <div className="info-content">
                          <span className="info-label">ملاحظات إضافية</span>
                          <span className="info-val notes-text">{order.notes}</span>
                        </div>
                      </div>
                    )}
                  </div>
                </div>

                {/* Price Proposal Box (For on-demand products) */}
                {needsQuote && (
                  <div className="price-proposal-panel">
                    <div className="proposal-desc">
                      <div className="proposal-icon-wrap">
                        <DollarSign size={20} />
                      </div>
                      <div>
                        <h5>إرسال تسعيرة فورية للعميل</h5>
                        <p>هذا الصنف محدد بـ "السعر عند الطلب". أدخل السعر الشامل لإرساله إلى العميل مباشرة.</p>
                      </div>
                    </div>

                    <div className="proposal-input-group">
                      <div className="input-with-currency">
                        <input
                          id={`quote-${order.id}`}
                          type="number"
                          min="1"
                          step="1"
                          className="form-control proposal-input"
                          placeholder="مثال: 150"
                          value={proposedPrices[order.id] || ''}
                          onChange={event =>
                            setProposedPrices(current => ({
                              ...current,
                              [order.id]: event.target.value
                            }))
                          }
                        />
                        <span className="input-currency-tag">د.ل</span>
                      </div>

                      <button
                        className="btn btn-primary send-proposal-btn"
                        onClick={() => sendPrice(order)}
                        disabled={!proposedPrices[order.id] || Number(proposedPrices[order.id]) <= 0}
                      >
                        <Send size={16} />
                        إرسال عرض السعر
                      </button>
                    </div>
                  </div>
                )}

                {/* Order Action Buttons */}
                <div className="order-actions-footer">
                  {order.status === 'pending' && !needsQuote && (
                    <div className="action-buttons-flex">
                      {rejectConfirmId === order.id ? (
                        <div className="confirm-reject-box">
                          <span>هل أنت متأكد من رفض الطلب؟</span>
                          <button
                            className="btn btn-danger btn-sm"
                            onClick={() => handleConfirmReject(order.id)}
                          >
                            نعم، تأكيد الرفض
                          </button>
                          <button
                            className="btn btn-outline btn-sm"
                            onClick={() => setRejectConfirmId(null)}
                          >
                            تراجع
                          </button>
                        </div>
                      ) : (
                        <button
                          className="btn btn-outline-danger"
                          onClick={() => setRejectConfirmId(order.id)}
                        >
                          <X size={17} />
                          رفض الطلب
                        </button>
                      )}

                      <button
                        className="btn btn-primary"
                        onClick={() => updateOrderStatus(order.id, 'accepted', { price: order.price })}
                      >
                        <Check size={18} />
                        قبول وتجهيز الطلب
                      </button>
                    </div>
                  )}

                  {order.status === 'priced' && (
                    <div className="order-status-notice">
                      <Clock size={17} />
                      <span>تم تقديم عرض السعر للعميل بنجاح، وننتظر اعتماده للمتابعة.</span>
                    </div>
                  )}

                  {order.status === 'accepted' && (
                    <div className="order-status-notice success">
                      <CheckCircle2 size={17} />
                      <span>تم قبول الطلب، والآن جاهز للاستلام بواسطة مندوب التوصيل.</span>
                    </div>
                  )}

                  {order.status === 'delivering' && (
                    <div className="order-status-notice delivering">
                      <Truck size={17} />
                      <span>الطلب حالياً في الطريق مع مندوب التوصيل للعميل.</span>
                    </div>
                  )}

                  {order.status === 'delivered' && (
                    <div className="order-status-notice success">
                      <CheckCircle2 size={17} />
                      <span>تم تسليم الطلب للعميل واستلام المبلغ بنجاح.</span>
                    </div>
                  )}

                  {order.status === 'rejected' && (
                    <div className="order-status-notice rejected">
                      <AlertCircle size={17} />
                      <span>تم رفض هذا الطلب أو إلغاؤه.</span>
                    </div>
                  )}
                </div>
              </motion.div>
            );
          })
        )}
      </div>
    </div>
  );
};

export default OrderManager;
