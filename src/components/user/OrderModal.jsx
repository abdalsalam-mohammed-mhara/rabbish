import React, { useState } from 'react';
import { motion } from 'framer-motion';
import Modal from '../common/Modal';
import { useAuth } from '../../contexts/AuthContext';
import { useOrders } from '../../contexts/OrderContext';
import { useStore } from '../../contexts/StoreContext';
import { Send, CheckCircle, Package, MapPin, FileText, Hash, AlertTriangle } from 'lucide-react';
import './OrderModal.css';

const OrderModal = ({ isOpen, onClose, product }) => {
  const { currentUser } = useAuth();
  const { addOrder } = useOrders();
  const { getStoreById } = useStore();
  const [quantity, setQuantity] = useState(1);
  const [deliveryAddress, setDeliveryAddress] = useState('');
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [isSuccess, setIsSuccess] = useState(false);
  const [notes, setNotes] = useState('');

  const isOnDemand = product?.priceType === 'on_demand' || product?.priceType === 'dynamic';

  const handleSubmit = (e) => {
    e.preventDefault();
    if (!currentUser) return;
    setIsSubmitting(true);
    const store = getStoreById(product.storeId);
    addOrder({
      productId: product.id,
      productName: product.name,
      storeId: product.storeId,
      storeName: store?.name || product.storeName || 'المتجر',
      userId: currentUser.id,
      userName: currentUser.name,
      quantity: Number(quantity),
      price: isOnDemand ? null : Number(product.price) * Number(quantity),
      priceType: product.priceType,
      notes,
      deliveryAddress
    });
    setIsSubmitting(false);
    setIsSuccess(true);
  };

  if (!product) return null;

  if (isSuccess) {
    return (
      <Modal isOpen={isOpen} onClose={onClose} title="تم الطلب بنجاح">
        <div className="order-success-v2">
          <motion.div
            initial={{ scale: 0 }}
            animate={{ scale: 1 }}
            transition={{ type: 'spring', stiffness: 200, delay: 0.1 }}
            className="success-icon-wrapper"
          >
            <CheckCircle size={48} />
          </motion.div>
          <motion.h3
            initial={{ opacity: 0, y: 10 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.25 }}
          >
            تم إرسال طلبك بنجاح! 🎉
          </motion.h3>
          <motion.p
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            transition={{ delay: 0.35 }}
          >
            يمكنك متابعة حالة الطلب من صفحة <strong>طلباتي</strong>.
          </motion.p>
          <motion.button
            initial={{ opacity: 0, y: 10 }}
            animate={{ opacity: 1, y: 0 }}
            transition={{ delay: 0.45 }}
            className="btn-success-close"
            onClick={onClose}
          >
            حسناً
          </motion.button>
        </div>
      </Modal>
    );
  }

  return (
    <Modal isOpen={isOpen} onClose={onClose} title="تأكيد الطلب">
      <form onSubmit={handleSubmit} className="order-form-v2">
        {/* Product Summary */}
        <div className="order-product-summary">
          <div className="order-product-img-wrap">
            {(product.imageUrl || product.image) ? (
              <img
                src={product.imageUrl || product.image}
                alt={product.name}
                className="order-product-img"
              />
            ) : (
              <div className="order-product-img-placeholder">
                <Package size={28} />
              </div>
            )}
          </div>
          <div className="order-product-details">
            <h4>{product.name}</h4>
            <p>{product.storeName || 'متجر غير معروف'}</p>
          </div>
        </div>

        {/* Price Info */}
        {isOnDemand ? (
          <div className="order-price-info on-demand">
            <AlertTriangle size={18} />
            <span>سيحدد المتجر السعر ويرسل لك عرضاً للموافقة عليه.</span>
          </div>
        ) : (
          <div className="order-price-info fixed">
            <span className="price-label">السعر الإجمالي</span>
            <span className="price-amount">{Number(product.price) * Number(quantity)} <small>د.ل</small></span>
          </div>
        )}

        {/* Quantity */}
        <div className="order-field">
          <label>
            <Hash size={15} />
            الكمية
          </label>
          <div className="quantity-control">
            <button type="button" className="qty-btn" onClick={() => setQuantity(Math.max(1, quantity - 1))}>−</button>
            <input
              type="number"
              min="1"
              max={product.stock || 99}
              value={quantity}
              onChange={e => setQuantity(e.target.value)}
              required
            />
            <button type="button" className="qty-btn" onClick={() => setQuantity(Math.min(product.stock || 99, Number(quantity) + 1))}>+</button>
          </div>
        </div>

        {/* Delivery Address */}
        <div className="order-field">
          <label>
            <MapPin size={15} />
            عنوان التوصيل
          </label>
          <input
            type="text"
            className="order-input"
            placeholder="المدينة، المنطقة، أقرب نقطة دالة"
            value={deliveryAddress}
            onChange={e => setDeliveryAddress(e.target.value)}
            required
          />
        </div>

        {/* Notes */}
        <div className="order-field">
          <label>
            <FileText size={15} />
            ملاحظات إضافية <span className="optional-tag">(اختياري)</span>
          </label>
          <textarea
            className="order-input"
            placeholder="أي تفاصيل أو أسئلة إضافية للمتجر..."
            value={notes}
            onChange={(e) => setNotes(e.target.value)}
            rows="3"
          />
        </div>

        {/* Auth Warning */}
        {!currentUser && (
          <div className="order-auth-warning">
            <AlertTriangle size={16} />
            <p>أنت غير مسجل الدخول. يلزم تسجيل الدخول لإتمام الطلب.</p>
          </div>
        )}

        {/* Actions */}
        <div className="order-form-actions">
          <button type="button" className="order-cancel-btn" onClick={onClose} disabled={isSubmitting}>
            إلغاء
          </button>
          <motion.button
            type="submit"
            className="order-submit-btn"
            disabled={isSubmitting || !currentUser}
            whileHover={{ scale: 1.02 }}
            whileTap={{ scale: 0.98 }}
          >
            {isSubmitting ? 'جاري الإرسال...' : (
              <>
                <Send size={17} />
                <span>إرسال الطلب</span>
              </>
            )}
          </motion.button>
        </div>
      </form>
    </Modal>
  );
};

export default OrderModal;
