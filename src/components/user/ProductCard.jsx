import React, { useState } from 'react';
import { motion } from 'framer-motion';
import { Package, Tag, ShoppingCart, Eye, Car } from 'lucide-react';
import OrderModal from './OrderModal';
import './ProductCard.css';

const ProductCard = ({ product }) => {
  const [showOrder, setShowOrder] = useState(false);
  const [imgError, setImgError] = useState(false);

  const isOnDemand = product.priceType === 'on_demand' || product.priceType === 'dynamic';
  const conditionLabel = product.condition === 'new' ? 'جديد' : product.condition === 'used' ? 'مستعمل' : 'مجدد';
  const conditionClass = product.condition === 'new' ? 'condition-new' : product.condition === 'used' ? 'condition-used' : 'condition-refurbished';

  return (
    <>
      <motion.div
        className="product-card-v2"
      >
        {/* Image */}
        <div className="product-card-image">
          {!imgError && (product.imageUrl || product.image) ? (
            <img
              src={product.imageUrl || product.image}
              alt={product.name}
              onError={() => setImgError(true)}
            />
          ) : (
            <div className="product-card-placeholder">
              <Package size={36} />
            </div>
          )}

          {/* Condition Badge */}
          <span className={`product-condition-badge ${conditionClass}`}>
            {conditionLabel}
          </span>

          {/* Stock Indicator */}
          {product.stock !== undefined && (
            <span className={`product-stock-badge ${product.stock <= 0 ? 'out' : product.stock <= 3 ? 'low' : 'in'}`}>
              {product.stock <= 0 ? 'نفد' : product.stock <= 3 ? `${product.stock} فقط` : 'متوفر'}
            </span>
          )}
        </div>

        {/* Content */}
        <div className="product-card-content">
          <h4 className="product-card-name">{product.name}</h4>

          {/* Car Info */}
          {(product.brand || product.carType) && (
            <p className="product-card-car">
              <Car size={14} />
              {[product.brand || product.carType, product.model || product.carModel, product.year].filter(Boolean).join(' • ')}
            </p>
          )}

          {/* Price */}
          <div className="product-card-price-row">
            {isOnDemand ? (
              <span className="product-price on-demand">
                <Tag size={15} />
                السعر حسب الطلب
              </span>
            ) : (
              <span className="product-price fixed">
                {product.price} <small>د.ل</small>
              </span>
            )}
          </div>

          {/* Actions */}
          <div className="product-card-actions">
            <motion.button
              className="product-order-btn"
              onClick={() => setShowOrder(true)}
              disabled={product.stock <= 0}
            >
              <ShoppingCart size={16} />
              {isOnDemand ? 'اطلب عرض سعر' : 'اطلب الآن'}
            </motion.button>
          </div>
        </div>
      </motion.div>

      <OrderModal
        isOpen={showOrder}
        onClose={() => setShowOrder(false)}
        product={product}
      />
    </>
  );
};

export default ProductCard;
