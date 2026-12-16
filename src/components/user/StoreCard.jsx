import React, { useState } from 'react';
import { motion } from 'framer-motion';
import { Star, MapPin, BadgeCheck, ChevronLeft, Sparkles } from 'lucide-react';
import { Link } from 'react-router-dom';

const StoreCard = ({ store }) => {
  const [imgError, setImgError] = useState(false);

  return (
    <motion.div
      className="store-card-v2"
      style={{
        padding: 0,
        overflow: 'hidden',
        display: 'flex',
        flexDirection: 'column',
        height: '100%',
        position: 'relative',
        background: 'var(--color-surface)',
        border: '1px solid var(--color-border)',
        borderRadius: '16px',
        boxShadow: 'var(--shadow-sm)',
      }}
    >
      {/* Card Image */}
      <div style={{ height: '170px', width: '100%', position: 'relative', backgroundColor: '#111b23' }}>
        {!imgError ? (
          <img
            src={store.image || 'https://images.unsplash.com/photo-1486262715619-67b85e0b08d3?auto=format&fit=crop&w=900&q=80'}
            alt={store.name}
            onError={() => setImgError(true)}
            style={{ width: '100%', height: '100%', objectFit: 'cover' }}
          />
        ) : (
          <div style={{
            width: '100%',
            height: '100%',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            background: 'linear-gradient(135deg, #17232c, #22313b)',
          }}>
            <span style={{
              fontSize: '3rem',
              fontWeight: '900',
              color: 'var(--color-primary)',
              opacity: 0.2,
            }}>
              {store.name.charAt(0)}
            </span>
          </div>
        )}

        {/* Gradient Overlay */}
        <div style={{
          position: 'absolute',
          bottom: 0,
          left: 0,
          right: 0,
          height: '60%',
          background: 'linear-gradient(180deg, transparent 0%, rgba(15, 23, 42, 0.4) 100%)',
        }} />

        {/* Rating Badge */}
        <div style={{
          position: 'absolute',
          top: '0.85rem',
          left: '0.85rem',
          background: 'rgba(17, 27, 35, 0.94)',
          backdropFilter: 'blur(8px)',
          padding: '0.3rem 0.7rem',
          borderRadius: 'var(--radius-full)',
          display: 'flex',
          alignItems: 'center',
          gap: '0.3rem',
          boxShadow: '0 2px 8px rgba(0,0,0,0.35)',
        }}>
          <Star size={14} fill="#f59e0b" color="#f59e0b" />
          <span style={{ fontWeight: '800', fontSize: '0.85rem', color: '#ffd17a' }}>{store.rating}</span>
        </div>

        {/* Verified Badge */}
        {store.isVerified && (
          <div style={{
            position: 'absolute',
            top: '0.85rem',
            right: '0.85rem',
            background: 'rgba(15, 118, 110, 0.9)',
            backdropFilter: 'blur(8px)',
            padding: '0.3rem 0.65rem',
            borderRadius: 'var(--radius-full)',
            display: 'flex',
            alignItems: 'center',
            gap: '0.25rem',
            color: 'white',
            fontSize: '0.75rem',
            fontWeight: '700',
          }}>
            <BadgeCheck size={14} />
            معتمد
          </div>
        )}
      </div>

      {/* Card Content */}
      <div style={{ padding: '1.25rem 1.25rem 1rem', display: 'flex', flexDirection: 'column', flex: 1 }}>
        <h3 style={{
          margin: '0 0 0.5rem',
          fontSize: '1.15rem',
          fontWeight: '800',
          display: 'flex',
          alignItems: 'center',
          gap: '0.4rem',
          color: 'var(--color-text)',
          lineHeight: 1.3,
        }}>
          {store.name}
        </h3>

        <p style={{
          display: 'flex',
          alignItems: 'center',
          gap: '0.4rem',
          fontSize: '0.85rem',
          marginBottom: '0.85rem',
          color: 'var(--color-text-secondary)',
        }}>
          <MapPin size={15} color="var(--color-primary)" style={{ flexShrink: 0 }} />
          {store.location}
        </p>

        {/* Specialties Tags */}
        <div style={{ display: 'flex', flexWrap: 'wrap', gap: '0.4rem', marginBottom: '1.15rem' }}>
          {(store.specialties || []).map((spec, idx) => (
            <span key={idx} style={{
              fontSize: '0.75rem',
              padding: '0.25rem 0.65rem',
              background: 'linear-gradient(135deg, rgba(15,118,110,0.06), rgba(20,184,166,0.06))',
              color: 'var(--color-primary)',
              borderRadius: 'var(--radius-full)',
              border: '1px solid rgba(15, 118, 110, 0.1)',
              fontWeight: '600',
            }}>
              {spec}
            </span>
          ))}
        </div>

        {/* Card Footer */}
        <div style={{
          marginTop: 'auto',
          borderTop: '1px solid var(--color-border)',
          paddingTop: '0.85rem',
        }}>
          <Link to={`/store/${store.id}`} style={{
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'space-between',
            color: 'var(--color-primary)',
            fontWeight: '700',
            width: '100%',
            fontSize: '0.9rem',
            textDecoration: 'none',
            transition: 'all 0.2s',
          }}>
            <span style={{ display: 'flex', alignItems: 'center', gap: '0.35rem' }}>
              <Sparkles size={15} />
              زيارة المتجر
            </span>
            <motion.span
              style={{
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                width: '32px',
                height: '32px',
                borderRadius: '10px',
                background: 'rgba(57, 201, 184, 0.12)',
              }}
            >
              <ChevronLeft size={18} />
            </motion.span>
          </Link>
        </div>
      </div>
    </motion.div>
  );
};

export default StoreCard;
