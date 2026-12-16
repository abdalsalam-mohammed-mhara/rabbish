import React, { useEffect, useState } from 'react';
import { Outlet, NavLink, useNavigate, useLocation } from 'react-router-dom';
import { 
  LayoutDashboard, 
  Store, 
  Grid, 
  CheckSquare, 
  LogOut, 
  ShieldAlert, 
  Menu,
  X,
  Sparkles
} from 'lucide-react';
import { motion, AnimatePresence } from 'framer-motion';
import { useAuth } from '../contexts/AuthContext';
import '../styles/AdminLayout.css';

const AdminLayout = () => {
  const { currentUser, logout } = useAuth();
  const [isMobile, setIsMobile] = useState(() => window.innerWidth <= 1024);
  const [isMobileMenuOpen, setIsMobileMenuOpen] = useState(() => window.innerWidth > 1024);
  const location = useLocation();
  const navigate = useNavigate();

  useEffect(() => {
    const handleResize = () => {
      const mobile = window.innerWidth <= 1024;
      setIsMobile(mobile);
      setIsMobileMenuOpen(!mobile);
    };
    window.addEventListener('resize', handleResize);
    return () => window.removeEventListener('resize', handleResize);
  }, []);

  const handleLogout = () => {
    logout();
    navigate('/login');
  };

  const toggleMobileMenu = () => {
    setIsMobileMenuOpen(prev => !prev);
  };

  const closeMobileMenu = () => {
    if (isMobile) setIsMobileMenuOpen(false);
  };

  const navLinks = [
    {
      to: '/admin',
      label: 'لوحة التحكم',
      icon: <LayoutDashboard size={20} />,
      end: true
    },
    {
      to: '/admin/stores',
      label: 'إدارة المتاجر',
      icon: <Store size={20} />,
      end: false
    },
    {
      to: '/admin/categories',
      label: 'الأقسام الرئيسية',
      icon: <Grid size={20} />,
      end: false
    },
    {
      to: '/admin/approvals',
      label: 'طلبات الانضمام',
      icon: <CheckSquare size={20} />,
      end: false
    }
  ];

  return (
    <div className={`admin-layout ${isMobileMenuOpen ? 'sidebar-open' : 'sidebar-closed'}`} dir="rtl">
      {/* Ambient background blur elements */}
      <div className="admin-ambient-glow" />

      {/* Main Sidebar */}
      <aside 
        className={`admin-sidebar ${isMobileMenuOpen ? 'open' : ''}`}
      >
        <div className="admin-sidebar-accent" />

        {/* Brand Section */}
        <div className="admin-brand-section">
          <div className="admin-logo-wrapper">
            <div className="admin-logo-icon">
              <ShieldAlert size={28} className="shield-icon" />
              <div className="logo-spark" />
            </div>
            <div className="admin-logo-text">
              <h1 className="admin-brand-title">رابش</h1>
              <span className="admin-badge-role">
                <Sparkles size={12} />
                الإدارة العامة
              </span>
            </div>
          </div>
        </div>

        {/* Current Admin User Status Card */}
        <div className="admin-user-card">
          <div className="admin-avatar">
            {currentUser?.name ? currentUser.name.charAt(0).toUpperCase() : 'A'}
          </div>
          <div className="admin-user-details">
            <span className="admin-name">{currentUser?.name || 'مدير النظام'}</span>
            <span className="admin-email">{currentUser?.email || 'admin@rabsh.ly'}</span>
          </div>
          <span className="admin-status-dot" title="متصل الآن" />
        </div>

        {/* Nav Links */}
        <nav className="admin-nav">
          <span className="admin-nav-section-label">إدارة النظام</span>
          {navLinks.map((item) => {
            const isActive = item.end 
              ? location.pathname === item.to 
              : location.pathname.startsWith(item.to);

            return (
              <NavLink 
                key={item.to}
                to={item.to} 
                end={item.end} 
                className={({ isActive: active }) => `admin-nav-item ${active ? 'active' : ''}`}
                onClick={closeMobileMenu}
              >
                <span className="nav-icon-box">{item.icon}</span>
                <span className="nav-title">{item.label}</span>
                {isActive && (
                  <div className="admin-active-glow-bar" />
                )}
              </NavLink>
            );
          })}
        </nav>

        {/* Sidebar Footer: Logout ONLY (Back to Platform Removed as requested) */}
        <div className="admin-sidebar-footer">
          <button 
            type="button"
            className="admin-logout-btn" 
            onClick={handleLogout}
          >
            <LogOut size={19} className="logout-icon" />
            <span>تسجيل الخروج</span>
          </button>
        </div>
      </aside>

      {/* Main Content Area */}
      <div className="admin-main-wrapper">
        {/* Fixed / Sticky Top Navbar */}
        <header className="dashboard-sticky-navbar admin-top-bar">
          <div className="top-bar-right">
            <button
              type="button"
              className="top-bar-menu-btn"
              onClick={toggleMobileMenu}
              aria-label="القائمة الجانبية"
              title="القائمة الجانبية"
              aria-expanded={isMobileMenuOpen}
            >
              {isMobileMenuOpen ? <X size={24} /> : <Menu size={24} />}
            </button>
            <div className="top-bar-brand-meta">
              <span className="top-bar-title">لوحة الإدارة العليا</span>
              <span className="top-bar-sub">منصة رابش</span>
            </div>
          </div>

          <div className="top-bar-left">
            <div className="top-bar-user-chip">
              <div className="user-chip-avatar">
                {currentUser?.name ? currentUser.name.charAt(0).toUpperCase() : 'A'}
              </div>
              <span className="user-chip-name">{currentUser?.name || 'مدير النظام'}</span>
            </div>

            <button
              type="button"
              onClick={handleLogout}
              className="top-bar-logout-btn"
              title="تسجيل الخروج"
            >
              <LogOut size={18} />
              <span className="logout-text">خروج</span>
            </button>
          </div>
        </header>

        <main className="admin-content">
          <div className="admin-content-inner">
            <Outlet />
          </div>
        </main>
      </div>

      {/* Mobile Backdrop Overlay - Click outside to close smoothly */}
      <AnimatePresence>
        {isMobile && isMobileMenuOpen && (
          <motion.div
            className="admin-mobile-overlay"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            transition={{ duration: 0.2 }}
            onClick={closeMobileMenu}
          />
        )}
      </AnimatePresence>
    </div>
  );
};

export default AdminLayout;
