import React, { useEffect, useState } from 'react';
import { Outlet, NavLink, useNavigate, useLocation } from 'react-router-dom';
import { 
  LayoutDashboard, 
  Package, 
  ShoppingCart, 
  Settings, 
  Menu, 
  X, 
  Store, 
  UsersRound, 
  Sparkles,
  ShieldCheck,
  LogOut
} from 'lucide-react';
import { motion, AnimatePresence } from 'framer-motion';
import { useAuth } from '../contexts/AuthContext';
import './StoreLayout.css';

const StoreLayout = () => {
  const { currentUser, logout } = useAuth();
  const [isMobile, setIsMobile] = useState(() => window.innerWidth <= 1024);
  const [isSidebarOpen, setIsSidebarOpen] = useState(() => window.innerWidth > 1024);
  const location = useLocation();
  const navigate = useNavigate();

  useEffect(() => {
    const handleResize = () => {
      const mobile = window.innerWidth <= 1024;
      setIsMobile(mobile);
      setIsSidebarOpen(!mobile);
    };
    window.addEventListener('resize', handleResize);
    return () => window.removeEventListener('resize', handleResize);
  }, []);

  const handleLogout = () => {
    logout();
    navigate('/login');
  };

  const toggleSidebar = () => {
    setIsSidebarOpen(prev => !prev);
  };

  const closeSidebar = () => {
    if (isMobile) setIsSidebarOpen(false);
  };

  const basePath = currentUser?.role === 'seller' ? '/seller' : '/store-admin';
  const permissions = currentUser?.permissions || ['products', 'orders'];
  
  const navItems = [
    { 
      path: basePath, 
      label: 'لوحة القيادة', 
      icon: <LayoutDashboard size={20} />, 
      exact: true 
    },
    ...(permissions.includes('products') ? [
      { path: `${basePath}/products`, label: 'المنتجات والمخزون', icon: <Package size={20} /> }
    ] : []),
    ...(permissions.includes('orders') ? [
      { path: `${basePath}/orders`, label: 'إدارة الطلبات', icon: <ShoppingCart size={20} /> }
    ] : []),
    ...(currentUser?.role === 'store_manager' ? [
      { path: '/store-admin/team', label: 'الفروع والفريق', icon: <UsersRound size={20} /> },
      { path: '/store-admin/settings', label: 'إعدادات المتجر', icon: <Settings size={20} /> }
    ] : []),
  ];

  return (
    <div className={`store-layout-container ${isSidebarOpen ? 'sidebar-open' : 'sidebar-closed'}`} dir="rtl">
      {/* Sidebar Accent Glow */}
      <div className="store-bg-glow" />

      {/* Main Sidebar */}
      <aside className={`store-sidebar ${isSidebarOpen ? 'open' : ''}`}>
        <div className="store-sidebar-inner">
          {/* Accent Line */}
          <div className="store-sidebar-accent-line" />

          {/* Brand Header */}
          <div className="store-brand">
            <div className="store-brand-icon-wrapper">
              <Store size={26} className="store-brand-icon" />
              <span className="store-brand-pulse" />
            </div>
            <div className="store-brand-text">
              <h2>رابش للمتاجر</h2>
              <span className="store-brand-badge">
                <Sparkles size={12} />
                {currentUser?.role === 'seller' ? 'بوابة البائع' : 'إدارة المتجر'}
              </span>
            </div>
          </div>

          {/* User Info Capsule */}
          {currentUser && (
            <div className="store-user-capsule">
              <div className="store-user-avatar">
                {currentUser.name ? currentUser.name.charAt(0).toUpperCase() : <ShieldCheck size={18} />}
              </div>
              <div className="store-user-meta">
                <span className="store-user-name">{currentUser.name || 'مدير الحساب'}</span>
                <span className="store-user-role">
                  <span className="status-indicator-dot" />
                  {currentUser.role === 'seller' ? 'بائع معتمد' : 'مدير المتجر'}
                </span>
              </div>
            </div>
          )}

          {/* Navigation Links */}
          <nav className="store-nav">
            <span className="store-nav-heading">القائمة الرئيسية</span>
            {navItems.map((item) => {
              const isActive = item.exact 
                ? location.pathname === item.path 
                : location.pathname.startsWith(item.path);

              return (
                <NavLink
                  key={item.path}
                  to={item.path}
                  end={item.exact}
                  className={({ isActive: active }) => `store-nav-link ${active ? 'active' : ''}`}
                  onClick={closeSidebar}
                >
                  <span className="store-nav-icon">{item.icon}</span>
                  <span className="store-nav-label">{item.label}</span>
                  {isActive && (
                    <div className="store-nav-indicator" />
                  )}
                </NavLink>
              );
            })}
          </nav>

          {/* Sidebar Footer: Working Logout button ONLY (Back to Platform Removed) */}
          <div className="store-sidebar-footer">
            <button
              type="button"
              className="store-logout-btn"
              onClick={handleLogout}
            >
              <LogOut size={19} className="logout-icon" />
              <span>تسجيل الخروج</span>
            </button>
          </div>
        </div>
      </aside>

      {/* Main Content Area */}
      <div className="store-main-wrapper">
        {/* Fixed / Sticky Top Navbar */}
        <header className="dashboard-sticky-navbar store-top-bar">
          <div className="top-bar-right">
            <button
              type="button"
              className="top-bar-menu-btn"
              onClick={toggleSidebar}
              aria-label="القائمة الجانبية"
              title="القائمة الجانبية"
              aria-expanded={isSidebarOpen}
            >
              {isSidebarOpen ? <X size={24} /> : <Menu size={24} />}
            </button>
            <div className="top-bar-brand-meta">
              <span className="top-bar-title">
                {currentUser?.role === 'seller' ? 'بوابة البائع والمبيعات' : 'إدارة المتجر والمخزون'}
              </span>
              <span className="top-bar-sub">منصة رابش</span>
            </div>
          </div>

          <div className="top-bar-left">
            <div className="top-bar-user-chip">
              <div className="user-chip-avatar">
                {currentUser?.name ? currentUser.name.charAt(0).toUpperCase() : 'S'}
              </div>
              <span className="user-chip-name">{currentUser?.name || 'مدير المتجر'}</span>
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

        <main className="store-main-content">
          <div className="store-content-wrapper">
            <Outlet />
          </div>
        </main>
      </div>

      {/* Mobile Backdrop Overlay - Click outside to close smoothly */}
      <AnimatePresence>
        {isMobile && isSidebarOpen && (
          <motion.div 
            className="store-overlay"
            initial={{ opacity: 0 }}
            animate={{ opacity: 1 }}
            exit={{ opacity: 0 }}
            transition={{ duration: 0.2 }}
            onClick={closeSidebar}
          />
        )}
      </AnimatePresence>
    </div>
  );
};

export default StoreLayout;
