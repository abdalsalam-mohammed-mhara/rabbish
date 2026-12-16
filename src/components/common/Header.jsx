import React from 'react';
import { Link, useNavigate } from 'react-router-dom';
import { Menu, User, Bell, LogOut, Sparkles } from 'lucide-react';
import { motion } from 'framer-motion';
import { useAuth } from '../../contexts/AuthContext';

const Header = ({ toggleSidebar }) => {
  const { currentUser, isAuthenticated, logout } = useAuth();
  const navigate = useNavigate();

  const handleLogout = () => {
    logout();
    navigate('/login');
  };

  const getDashboardLink = () => {
    if (!currentUser) return '/';
    if (currentUser.role === 'admin') return '/admin';
    if (currentUser.role === 'store_manager') return '/store-admin';
    if (currentUser.role === 'seller') return '/seller';
    if (currentUser.role === 'driver') return '/delivery';
    return '/my-orders';
  };

  return (
    <motion.header
      initial={{ y: -60, opacity: 0 }}
      animate={{ y: 0, opacity: 1 }}
      transition={{ type: 'spring', stiffness: 120, damping: 20 }}
      style={{
        position: 'sticky',
        top: 0,
        zIndex: 110,
        margin: 0,
        padding: '0.85rem 1.5rem',
        display: 'flex',
        justifyContent: 'space-between',
        alignItems: 'center',
        background: 'rgba(15, 24, 32, 0.97)',
        borderBottom: '1px solid rgba(226, 239, 244, 0.12)',
        boxShadow: '0 4px 20px rgba(0,0,0,0.28)',
      }}
    >
      {/* Right Side - Logo & Menu */}
      <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
        <button
          onClick={toggleSidebar}
          className="header-menu-btn"
          style={{
            background: 'none',
            border: 'none',
            color: 'var(--color-text)',
            cursor: 'pointer',
            display: 'flex',
            alignItems: 'center',
            justifyContent: 'center',
            padding: '0.5rem',
            borderRadius: 'var(--radius-sm)',
            transition: 'all 0.2s',
          }}
        >
          <Menu size={22} />
        </button>

        <style>{`
          @media (max-width: 1024px) {
            .header-menu-btn { display: flex !important; }
            .header-menu-btn:hover { background: var(--color-primary-50) !important; }
          }
          @media (min-width: 768px) {
            .header-user-name { display: block !important; }
          }
        `}</style>

        <Link to="/" style={{ display: 'flex', alignItems: 'center', gap: '0.6rem', textDecoration: 'none' }}>
          <motion.div
            style={{
              width: '42px',
              height: '42px',
              borderRadius: '14px',
              background: 'var(--gradient-primary)',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              color: 'white',
              fontWeight: '900',
              fontSize: '1.2rem',
              boxShadow: '0 4px 14px rgba(15, 118, 110, 0.3)',
              position: 'relative',
            }}
          >
            ر
            <div style={{
              position: 'absolute',
              inset: '-2px',
              borderRadius: '16px',
              background: 'var(--gradient-primary)',
              opacity: 0.15,
              filter: 'blur(8px)',
              zIndex: -1,
            }} />
          </motion.div>
          <div>
            <h2 style={{
              margin: 0,
              fontSize: '1.4rem',
              fontWeight: '900',
              background: 'linear-gradient(135deg, #39c9b8, #15998d)',
              WebkitBackgroundClip: 'text',
              WebkitTextFillColor: 'transparent',
              backgroundClip: 'text',
              lineHeight: 1.2,
            }}>رابش</h2>
          </div>
        </Link>
      </div>

      {/* Left Side - Actions */}
      <div style={{ display: 'flex', alignItems: 'center', gap: '0.6rem' }}>
        {isAuthenticated ? (
          <>
            {/* Notification Bell */}
            <motion.button
              style={{
                background: 'none',
                border: 'none',
                color: 'var(--color-text-secondary)',
                cursor: 'pointer',
                position: 'relative',
                padding: '0.5rem',
                borderRadius: 'var(--radius-sm)',
                transition: 'color 0.2s',
              }}
            >
              <Bell size={20} />
              <span style={{
                position: 'absolute',
                top: '6px',
                right: '6px',
                width: '9px',
                height: '9px',
                background: 'linear-gradient(135deg, #ef4444, #f97316)',
                borderRadius: '50%',
                border: '2px solid white',
                animation: 'pulse 2s infinite',
              }} />
            </motion.button>

            {/* Divider */}
            <div style={{
              width: '1px',
              height: '28px',
              background: 'linear-gradient(180deg, transparent, var(--color-border-strong), transparent)',
            }} />

            {/* User Profile */}
            <Link to={getDashboardLink()} style={{
              display: 'flex',
              alignItems: 'center',
              gap: '0.6rem',
              color: 'var(--color-text)',
              textDecoration: 'none',
              padding: '0.35rem 0.6rem',
              borderRadius: 'var(--radius-md)',
              transition: 'all 0.2s',
            }}>
              <div style={{
                width: '34px',
                height: '34px',
                borderRadius: '12px',
                background: 'linear-gradient(135deg, rgba(15,118,110,0.1), rgba(20,184,166,0.1))',
                border: '2px solid rgba(15,118,110,0.15)',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                color: 'var(--color-primary)',
              }}>
                <User size={16} />
              </div>
              <span
                className="header-user-name"
                style={{
                  fontSize: '0.88rem',
                  fontWeight: '600',
                  display: 'none',
                  maxWidth: '120px',
                  overflow: 'hidden',
                  textOverflow: 'ellipsis',
                  whiteSpace: 'nowrap',
                }}
              >
                {currentUser.name}
              </span>
            </Link>

            {/* Logout */}
            <motion.button
              onClick={handleLogout}
              style={{
                background: 'rgba(239, 68, 68, 0.06)',
                border: 'none',
                color: 'var(--color-error)',
                cursor: 'pointer',
                display: 'flex',
                alignItems: 'center',
                padding: '0.5rem',
                borderRadius: 'var(--radius-sm)',
                transition: 'all 0.2s',
              }}
            >
              <LogOut size={17} />
            </motion.button>
          </>
        ) : (
          <Link to="/login">
            <motion.div
              style={{
                background: 'var(--gradient-primary)',
                color: 'white',
                padding: '0.55rem 1.2rem',
                borderRadius: 'var(--radius-full)',
                display: 'flex',
                alignItems: 'center',
                gap: '0.45rem',
                textDecoration: 'none',
                fontSize: '0.88rem',
                fontWeight: '700',
                boxShadow: '0 4px 14px rgba(15, 118, 110, 0.25)',
                transition: 'all 0.2s',
              }}
            >
              <Sparkles size={16} />
              <span>تسجيل الدخول</span>
            </motion.div>
          </Link>
        )}
      </div>
    </motion.header>
  );
};

export default Header;
