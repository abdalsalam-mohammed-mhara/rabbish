import React, { useEffect, useState } from 'react';
import { Outlet, NavLink, useNavigate, useLocation } from 'react-router-dom';
import { 
  Truck, 
  Package, 
  CheckCircle2, 
  LayoutDashboard, 
  Menu, 
  X, 
  Navigation,
  Compass,
  LogOut
} from 'lucide-react';
import { motion, AnimatePresence } from 'framer-motion';
import { useAuth } from '../contexts/AuthContext';
import './DeliveryLayout.css';

const DeliveryLayout = () => {
  const { currentUser, logout } = useAuth();
  const [isMobile, setIsMobile] = useState(() => window.innerWidth <= 1024);
  const [sidebarOpen, setSidebarOpen] = useState(() => window.innerWidth > 1024);
  const location = useLocation();
  const navigate = useNavigate();

  useEffect(() => {
    const handleResize = () => {
      const mobile = window.innerWidth <= 1024;
      setIsMobile(mobile);
      setSidebarOpen(!mobile);
    };
    window.addEventListener('resize', handleResize);
    return () => window.removeEventListener('resize', handleResize);
  }, []);

  const handleLogout = () => {
    logout();
    navigate('/login');
  };

  const toggleSidebar = () => {
    setSidebarOpen(prev => !prev);
  };

  const closeSidebar = () => {
    if (isMobile) setSidebarOpen(false);
  };

  const navItems = [
    { 
      path: '/delivery', 
      label: 'لوحة القيادة', 
      icon: <LayoutDashboard size={20} />, 
      exact: true 
    },
    { 
      path: '/delivery/available', 
      label: 'الطلبات المتاحة', 
      icon: <Package size={20} /> 
    },
    { 
      path: '/delivery/active', 
      label: 'شحنات قيد التوصيل', 
      icon: <Truck size={20} /> 
    },
    { 
      path: '/delivery/completed', 
      label: 'التوصيلات المكتملة', 
      icon: <CheckCircle2 size={20} /> 
    },
  ];

  return (
    <div className={`delivery-layout ${sidebarOpen ? 'sidebar-open' : 'sidebar-closed'}`} dir="rtl">
      {/* Decorative ambient glowing sphere */}
      <div className="delivery-bg-glow" />

      {/* Main Delivery Sidebar */}
      <aside className={`delivery-sidebar ${sidebarOpen ? 'open' : ''}`}>
        <div className="delivery-sidebar-inner">
          {/* Orange gradient accent line */}
          <div className="delivery-accent-line" />

          {/* Brand header */}
          <div className="delivery-brand">
            <div className="delivery-brand-icon-wrapper">
              <Truck size={26} className="delivery-truck-icon" />
              <div className="delivery-brand-pulse" />
            </div>
            <div className="delivery-brand-meta">
              <h2>رابش للتوصيل</h2>
              <span className="delivery-brand-badge">
                <Navigation size={12} />
                كابتن التوصيل
              </span>
            </div>
          </div>

          {/* Driver Status Pill */}
          <div className="delivery-driver-capsule">
            <div className="driver-avatar">
              <Compass size={18} />
            </div>
            <div className="driver-details">
              <span className="driver-name">{currentUser?.name || 'كابتن رابش'}</span>
              <span className="driver-status">
                <span className="driver-status-pulse" />
                نشط • جاهز للاستلام
              </span>
            </div>
          </div>

          {/* Navigation Links */}
          <nav className="delivery-nav">
            <span className="delivery-nav-header">قائمة المهام والتوصيل</span>
            {navItems.map((item) => {
              const isActive = item.exact 
                ? location.pathname === item.path 
                : location.pathname.startsWith(item.path);

              return (
                <NavLink
                  key={item.path}
                  to={item.path}
                  end={item.exact}
                  className={({ isActive: active }) => `delivery-nav-link ${active ? 'active' : ''}`}
                  onClick={closeSidebar}
                >
                  <span className="delivery-nav-icon">{item.icon}</span>
                  <span className="delivery-nav-label">{item.label}</span>
                  {isActive && (
                    <div className="delivery-active-indicator" />
                  )}
                </NavLink>
              );
            })}
          </nav>

          {/* Sidebar Footer: Working Logout button ONLY (Back to Platform Removed) */}
          <div className="delivery-sidebar-footer">
            <button
              type="button"
              className="delivery-logout-btn"
              onClick={handleLogout}
            >
              <LogOut size={19} className="logout-icon" />
              <span>تسجيل الخروج</span>
            </button>
          </div>
        </div>
      </aside>

      {/* Main Content Area */}
      <div className="delivery-main-wrapper">
        {/* Fixed / Sticky Top Navbar */}
        <header className="dashboard-sticky-navbar delivery-top-bar">
          <div className="top-bar-right">
            <button
              type="button"
              className="top-bar-menu-btn"
              onClick={toggleSidebar}
              aria-label="القائمة الجانبية"
              title="القائمة الجانبية"
              aria-expanded={sidebarOpen}
            >
              {sidebarOpen ? <X size={24} /> : <Menu size={24} />}
            </button>
            <div className="top-bar-brand-meta">
              <span className="top-bar-title">بوابة كابتن التوصيل</span>
              <span className="top-bar-sub">شحنات وطلبات قطع الغيار</span>
            </div>
          </div>

          <div className="top-bar-left">
            <div className="top-bar-user-chip">
              <div className="user-chip-avatar delivery-chip-avatar">
                {currentUser?.name ? currentUser.name.charAt(0).toUpperCase() : 'D'}
              </div>
              <span className="user-chip-name">{currentUser?.name || 'سائق رابش'}</span>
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

        <main className="delivery-content">
          <div className="delivery-content-inner">
            <Outlet />
          </div>
        </main>
      </div>

      {/* Mobile Backdrop Overlay - Click outside to close smoothly */}
      <AnimatePresence>
        {isMobile && sidebarOpen && (
          <motion.div
            className="delivery-overlay"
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

export default DeliveryLayout;
