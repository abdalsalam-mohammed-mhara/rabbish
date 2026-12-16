import React from 'react';
import { NavLink, useNavigate } from 'react-router-dom';
import { Home, Search, ShoppingBag, Package, Wrench, ArrowLeft, LogOut, User, ShieldCheck } from 'lucide-react';
import { motion, AnimatePresence } from 'framer-motion';
import { useAuth } from '../../contexts/AuthContext';

const Sidebar = ({ isOpen, closeSidebar }) => {
  const { currentUser, isAuthenticated, logout } = useAuth();
  const navigate = useNavigate();

  const handleLogout = () => {
    logout();
    closeSidebar();
    navigate('/login');
  };

  const navItems = [
    { icon: <Home size={20} />, label: 'الرئيسية', path: '/' },
    { icon: <Search size={20} />, label: 'بحث متقدم', path: '/#search' },
    { icon: <ShoppingBag size={20} />, label: 'المتاجر', path: '/#stores' },
    { icon: <Package size={20} />, label: 'طلباتي', path: '/my-orders' },
  ];

  const sidebarVariants = {
    open: { x: 0, opacity: 1 },
    closed: { x: '100%', opacity: 0 }
  };

  const itemVariants = {
    open: (i) => ({
      opacity: 1,
      x: 0,
      transition: { delay: 0.08 + i * 0.04, type: 'spring', stiffness: 220 }
    }),
    closed: { opacity: 0, x: 30 }
  };

  const [isMobile, setIsMobile] = React.useState(window.innerWidth <= 1024);

  React.useEffect(() => {
    const handleResize = () => setIsMobile(window.innerWidth <= 1024);
    window.addEventListener('resize', handleResize);
    return () => window.removeEventListener('resize', handleResize);
  }, []);

  return (
    <>
      {/* Click outside Overlay - Closes smoothly */}
      <AnimatePresence>
        {isMobile && isOpen && (
          <motion.div
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            transition={{ duration: 0.2 }}
            onClick={closeSidebar}
            style={{
              position: 'fixed',
              inset: 0,
              backgroundColor: 'rgba(11, 17, 32, 0.65)',
              backdropFilter: 'blur(8px)',
              WebkitBackdropFilter: 'blur(8px)',
              zIndex: 95,
            }}
          />
        )}
      </AnimatePresence>

      {/* Sidebar */}
      <motion.aside
        initial="closed"
        animate={isOpen ? 'open' : 'closed'}
        variants={sidebarVariants}
        transition={{ type: 'spring', stiffness: 260, damping: 28 }}
        style={{
          position: 'fixed',
          top: '0',
          right: '0',
          bottom: '0',
          width: '280px',
          zIndex: 100,
          display: 'flex',
          flexDirection: 'column',
          padding: '0',
          overflowY: 'auto',
          overflowX: 'hidden',
          background: 'rgba(15, 24, 32, 0.98)',
          borderLeft: '1px solid rgba(226, 239, 244, 0.12)',
          boxShadow: '-8px 0 32px rgba(0, 0, 0, 0.36)',
        }}
      >
        {/* Gradient Accent Line */}
        <div style={{
          height: '4px',
          background: 'var(--gradient-primary)',
          flexShrink: 0,
        }} />

        {/* Brand */}
        <div style={{
          padding: '1.75rem 1.5rem 1.25rem',
          textAlign: 'center',
          borderBottom: '1px solid var(--color-border)',
        }}>
          <motion.div
            initial={{ scale: 0.8 }}
            animate={{ scale: 1 }}
            transition={{ type: 'spring', stiffness: 200, delay: 0.15 }}
            style={{
              width: '54px',
              height: '54px',
              borderRadius: '16px',
              background: 'var(--gradient-primary)',
              display: 'flex',
              alignItems: 'center',
              justifyContent: 'center',
              margin: '0 auto 0.75rem',
              boxShadow: '0 8px 24px rgba(15, 118, 110, 0.25)',
            }}
          >
            <Wrench size={26} color="white" />
          </motion.div>
          <h2 style={{
            fontSize: '1.5rem',
            margin: 0,
            fontWeight: '900',
            background: 'linear-gradient(135deg, #0f766e, #14b8a6)',
            WebkitBackgroundClip: 'text',
            WebkitTextFillColor: 'transparent',
            backgroundClip: 'text',
          }}>رابش</h2>
          <p style={{
            fontSize: '0.82rem',
            color: 'var(--color-text-secondary)',
            fontWeight: '600',
            margin: '0.25rem 0 0',
          }}>سوق قطع غيار السيارات في ليبيا</p>
        </div>

        {/* Navigation */}
        <nav style={{
          display: 'flex',
          flexDirection: 'column',
          gap: '0.35rem',
          flex: 1,
          padding: '1rem 0.75rem',
        }}>
          {navItems.map((item, index) => (
            <motion.div
              key={index}
              custom={index}
              variants={itemVariants}
              initial="closed"
              animate="open"
            >
              <NavLink
                to={item.path}
                onClick={closeSidebar}
                style={({ isActive }) => ({
                  display: 'flex',
                  alignItems: 'center',
                  gap: '0.85rem',
                  padding: '0.85rem 1rem',
                  borderRadius: 'var(--radius-md)',
                  color: isActive ? 'var(--color-primary)' : 'var(--color-text-secondary)',
                  backgroundColor: isActive ? 'rgba(15, 118, 110, 0.08)' : 'transparent',
                  transition: 'all 0.2s cubic-bezier(0.4, 0, 0.2, 1)',
                  textDecoration: 'none',
                  fontWeight: isActive ? '800' : '600',
                  fontSize: '0.95rem',
                  position: 'relative',
                  overflow: 'hidden',
                  borderRight: isActive ? '3px solid var(--color-primary)' : '3px solid transparent',
                })}
              >
                <span style={{ display: 'flex', alignItems: 'center' }}>{item.icon}</span>
                <span>{item.label}</span>
              </NavLink>
            </motion.div>
          ))}
        </nav>

        {/* User Card & Logout (If Authenticated) OR CTA (If Guest) */}
        {isAuthenticated && currentUser ? (
          <div style={{
            margin: '0 0.75rem 0.75rem',
            padding: '1rem',
            background: 'rgba(57, 201, 184, 0.08)',
            border: '1px solid rgba(57, 201, 184, 0.2)',
            borderRadius: '16px',
          }}>
            <div style={{ display: 'flex', alignItems: 'center', gap: '0.65rem', marginBottom: '0.85rem' }}>
              <div style={{
                width: '38px',
                height: '38px',
                borderRadius: '12px',
                background: 'var(--gradient-primary)',
                color: 'white',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                fontWeight: '800',
                fontSize: '0.95rem'
              }}>
                {currentUser.name ? currentUser.name.charAt(0).toUpperCase() : <User size={18} />}
              </div>
              <div style={{ minWidth: 0, flex: 1 }}>
                <span style={{ display: 'block', fontWeight: '800', fontSize: '0.9rem', color: 'var(--color-text)', overflow: 'hidden', textOverflow: 'ellipsis', whiteSpace: 'nowrap' }}>
                  {currentUser.name}
                </span>
                <span style={{ fontSize: '0.75rem', color: 'var(--color-primary)', fontWeight: '700' }}>
                  {currentUser.role === 'admin' ? 'الإدارة العامة' : currentUser.role === 'store_manager' ? 'مدير متجر' : currentUser.role === 'driver' ? 'مندوب توصيل' : 'حساب مشتري'}
                </span>
              </div>
            </div>

            <button
              type="button"
              onClick={handleLogout}
              style={{
                width: '100%',
                display: 'flex',
                alignItems: 'center',
                justifyContent: 'center',
                gap: '0.45rem',
                padding: '0.65rem',
                borderRadius: '10px',
                background: 'rgba(239, 68, 68, 0.1)',
                border: '1px solid rgba(239, 68, 68, 0.25)',
                color: '#ef4444',
                fontFamily: 'inherit',
                fontSize: '0.88rem',
                fontWeight: '700',
                cursor: 'pointer',
                transition: 'all 0.2s ease',
              }}
            >
              <LogOut size={16} />
              <span>تسجيل الخروج</span>
            </button>
          </div>
        ) : (
          /* Guest CTA Card */
          <div style={{
            margin: '0 0.75rem 0.75rem',
            padding: '1.25rem',
            background: 'linear-gradient(135deg, #0f766e 0%, #14b8a6 100%)',
            borderRadius: 'var(--radius-lg)',
            textAlign: 'center',
            position: 'relative',
            overflow: 'hidden',
          }}>
            <h4 style={{
              marginBottom: '0.4rem',
              fontSize: '1rem',
              color: 'white',
              fontWeight: '800',
            }}>هل أنت تاجر أو مندوب؟</h4>
            <p style={{
              fontSize: '0.8rem',
              marginBottom: '0.85rem',
              color: 'rgba(255,255,255,0.9)',
              lineHeight: 1.5,
            }}>سجل طلب انضمامك الآن وابدأ معنا</p>
            <NavLink
              to="/login"
              onClick={closeSidebar}
              style={{
                display: 'inline-flex',
                alignItems: 'center',
                gap: '0.4rem',
                width: '100%',
                justifyContent: 'center',
                padding: '0.65rem 1rem',
                background: 'rgba(255,255,255,0.2)',
                backdropFilter: 'blur(10px)',
                border: '1px solid rgba(255,255,255,0.3)',
                borderRadius: 'var(--radius-md)',
                color: 'white',
                fontWeight: '700',
                fontSize: '0.88rem',
                textDecoration: 'none',
              }}
            >
              تسجيل حساب جديد
              <ArrowLeft size={16} />
            </NavLink>
          </div>
        )}
      </motion.aside>
    </>
  );
};

export default Sidebar;
