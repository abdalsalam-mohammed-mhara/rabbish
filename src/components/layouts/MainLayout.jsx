import React, { useState, useEffect } from 'react';
import { Outlet, useLocation, Link } from 'react-router-dom';
import { motion, AnimatePresence } from 'framer-motion';
import { 
  Store, 
  Search, 
  Package, 
  MapPin, 
  Phone, 
  Mail, 
  Clock, 
  ShieldCheck, 
  Truck, 
  ArrowLeft,
  ChevronLeft,
  ExternalLink,
  Heart
} from 'lucide-react';
import Header from '../common/Header';
import Sidebar from '../common/Sidebar';
import './MainLayout.css';

const MainLayout = () => {
  const [isMobile, setIsMobile] = useState(() => window.innerWidth <= 1024);
  const [isSidebarOpen, setIsSidebarOpen] = useState(() => window.innerWidth > 1024);
  const location = useLocation();

  useEffect(() => {
    const handleResize = () => {
      setIsMobile(window.innerWidth <= 1024);
      if (window.innerWidth > 1024) {
        setIsSidebarOpen(true); // Always open on desktop
      } else {
        setIsSidebarOpen(false); // Default closed on mobile
      }
    };

    window.addEventListener('resize', handleResize);
    return () => window.removeEventListener('resize', handleResize);
  }, []);

  const toggleSidebar = () => {
    setIsSidebarOpen(!isSidebarOpen);
  };

  const closeSidebar = () => {
    if (isMobile) {
      setIsSidebarOpen(false);
    }
  };

  return (
    <div className="main-layout-root">
      <Sidebar isOpen={isSidebarOpen} closeSidebar={closeSidebar} />
      
      <div 
        className="main-layout-content-wrapper"
        style={{ 
          marginRight: (!isMobile && isSidebarOpen) ? '280px' : '0'
        }}
      >
        <Header toggleSidebar={toggleSidebar} />
        
        {/* Main Content Area with Page Transitions */}
        <main className="main-page-container">
          <AnimatePresence mode="wait">
            <motion.div
              key={location.pathname}
              initial={{ opacity: 0, y: 15 }}
              animate={{ opacity: 1, y: 0 }}
              exit={{ opacity: 0, y: -10 }}
              transition={{ duration: 0.28, ease: 'easeOut' }}
              style={{ width: '100%' }}
            >
              <Outlet />
            </motion.div>
          </AnimatePresence>
        </main>
        
        {/* ═══ Premium Redesigned Multi-Column Footer ═══ */}
        <footer className="main-footer">
          {/* Glowing Top Gradient Line */}
          <div className="footer-accent-stripe" />

          <div className="footer-inner-content">
            <div className="footer-top-grid">
              
              {/* Col 1: Brand & About */}
              <div className="footer-brand-col">
                <div className="footer-brand-header">
                  <div className="footer-logo-pill">ر</div>
                  <div>
                    <h3 className="footer-brand-title">رابش</h3>
                    <p className="footer-brand-tagline">منصة قطع غيار السيارات والتشليح الأولى في ليبيا</p>
                  </div>
                </div>

                <p className="footer-brand-desc">
                  نربط أصحاب المركبات بأفضل وأكبر شبكة من محلات الرابش والسكراب المعتمدة في كافة المدن الليبية، لنضمن لك القطعة الأصلية المطابقة وبأفضل سعر دون عناء البحث.
                </p>

                {/* Social media icons */}
                <div className="footer-social-links">
                  <a href="#facebook" aria-label="Facebook" className="social-icon-btn">
                    <svg width="18" height="18" fill="currentColor" viewBox="0 0 24 24">
                      <path d="M24 12.073c0-6.627-5.373-12-12-12s-12 5.373-12 12c0 5.99 4.388 10.954 10.125 11.854v-8.385H7.078v-3.47h3.047V9.43c0-3.007 1.792-4.669 4.533-4.669 1.312 0 2.686.235 2.686.235v2.953H15.83c-1.491 0-1.956.925-1.956 1.874v2.25h3.328l-.532 3.47h-2.796v8.385C19.612 23.027 24 18.062 24 12.073z"/>
                    </svg>
                  </a>
                  <a href="#instagram" aria-label="Instagram" className="social-icon-btn">
                    <svg width="18" height="18" fill="currentColor" viewBox="0 0 24 24">
                      <path d="M12 2.163c3.204 0 3.584.012 4.85.07 3.252.148 4.771 1.691 4.919 4.919.058 1.265.069 1.645.069 4.849 0 3.205-.012 3.584-.069 4.849-.149 3.225-1.664 4.771-4.919 4.919-1.266.058-1.644.07-4.85.07-3.204 0-3.584-.012-4.849-.07-3.26-.149-4.771-1.699-4.919-4.92-.058-1.265-.07-1.644-.07-4.849 0-3.204.013-3.583.07-4.849.149-3.227 1.664-4.771 4.919-4.919 1.266-.057 1.645-.069 4.849-.069zm0-2.163c-3.259 0-3.667.014-4.947.072-4.358.2-6.78 2.618-6.98 6.98-.059 1.281-.073 1.689-.073 4.948 0 3.259.014 3.668.072 4.948.2 4.358 2.618 6.78 6.98 6.98 1.281.058 1.689.072 4.948.072 3.259 0 3.668-.014 4.948-.072 4.354-.2 6.782-2.618 6.979-6.98.059-1.28.073-1.689.073-4.948 0-3.259-.014-3.667-.072-4.947-.196-4.354-2.617-6.78-6.979-6.98-1.281-.059-1.69-.073-4.949-.073zm0 5.838c-3.403 0-6.162 2.759-6.162 6.162s2.759 6.163 6.162 6.163 6.162-2.759 6.162-6.163c0-3.403-2.759-6.162-6.162-6.162zm0 10.162c-2.209 0-4-1.79-4-4 0-2.209 1.791-4 4-4s4 1.791 4 4c0 2.21-1.791 4-4 4zm6.406-11.845c-.796 0-1.441.645-1.441 1.44s.645 1.44 1.441 1.44c.795 0 1.439-.645 1.439-1.44s-.644-1.44-1.439-1.44z"/>
                    </svg>
                  </a>
                  <a href="#whatsapp" aria-label="WhatsApp" className="social-icon-btn">
                    <svg width="18" height="18" fill="currentColor" viewBox="0 0 24 24">
                      <path d="M.057 24l1.687-6.163c-1.041-1.804-1.588-3.849-1.587-5.946.003-6.556 5.338-11.891 11.893-11.891 3.181.001 6.167 1.24 8.413 3.488 2.245 2.248 3.481 5.236 3.48 8.414-.003 6.557-5.338 11.892-11.893 11.892-1.99-.001-3.951-.5-5.688-1.448l-6.305 1.654zm6.597-3.807c1.676.995 3.276 1.591 5.392 1.592 5.448 0 9.886-4.434 9.889-9.885.002-5.462-4.415-9.89-9.881-9.892-5.452 0-9.887 4.434-9.889 9.884-.001 2.225.651 3.891 1.746 5.634l-.999 3.648 3.742-.981z"/>
                    </svg>
                  </a>
                </div>
              </div>

              {/* Col 2: Quick Links */}
              <div>
                <h4 className="footer-col-title">روابط سريعة</h4>
                <ul className="footer-links-list">
                  <li>
                    <Link to="/">
                      <ChevronLeft size={14} />
                      <span>الصفحة الرئيسية</span>
                    </Link>
                  </li>
                  <li>
                    <Link to="/#search">
                      <ChevronLeft size={14} />
                      <span>البحث المتقدم</span>
                    </Link>
                  </li>
                  <li>
                    <Link to="/#stores">
                      <ChevronLeft size={14} />
                      <span>محلات الرابش المعتمدة</span>
                    </Link>
                  </li>
                  <li>
                    <Link to="/my-orders">
                      <ChevronLeft size={14} />
                      <span>تتبع طلباتي ومشترياتي</span>
                    </Link>
                  </li>
                  <li>
                    <Link to="/login">
                      <ChevronLeft size={14} />
                      <span>تسجيل الدخول للزبائن</span>
                    </Link>
                  </li>
                </ul>
              </div>

              {/* Col 3: Business & Portals */}
              <div>
                <h4 className="footer-col-title">بوابات الشركاء</h4>
                <ul className="footer-links-list">
                  <li>
                    <Link to="/register">
                      <ChevronLeft size={14} />
                      <span>سجّل محلك في رابش</span>
                    </Link>
                  </li>
                  <li>
                    <Link to="/store-admin">
                      <ChevronLeft size={14} />
                      <span>لوحة تحكم أصحاب المتاجر</span>
                    </Link>
                  </li>
                  <li>
                    <Link to="/delivery">
                      <ChevronLeft size={14} />
                      <span>بوابة مندوبي التوصيل</span>
                    </Link>
                  </li>
                  <li>
                    <Link to="/seller">
                      <ChevronLeft size={14} />
                      <span>إدارة العروض والأسعار</span>
                    </Link>
                  </li>
                  <li>
                    <Link to="/admin">
                      <ChevronLeft size={14} />
                      <span>لوحة الإدارة المركزية</span>
                    </Link>
                  </li>
                </ul>
              </div>

              {/* Col 4: Contact & Coverage */}
              <div>
                <h4 className="footer-col-title">التواصل والخدمة</h4>
                <div className="footer-contact-items">
                  <div className="contact-item-row">
                    <div className="contact-item-icon">
                      <MapPin size={16} />
                    </div>
                    <div className="contact-item-text">
                      <strong>نطاق التغطية</strong>
                      <span>طرابلس، بنغازي، مصراتة، الزاوية، وكافة المدن الليبية</span>
                    </div>
                  </div>

                  <div className="contact-item-row">
                    <div className="contact-item-icon">
                      <Clock size={16} />
                    </div>
                    <div className="contact-item-text">
                      <strong>الدعم الفني</strong>
                      <span>متواجدون على مدار الساعة 24/7 لمساعدتك</span>
                    </div>
                  </div>

                  <div className="contact-item-row">
                    <div className="contact-item-icon">
                      <ShieldCheck size={16} />
                    </div>
                    <div className="contact-item-text">
                      <strong>أمان المعاملات</strong>
                      <span>معاينة القطعة قبل الدفع النقدي للمندوب</span>
                    </div>
                  </div>
                </div>
              </div>

            </div>

            {/* Bottom Bar */}
            <div className="footer-bottom-bar">
              <p>
                جميع الحقوق محفوظة &copy; {new Date().getFullYear()} رابش (Rabsh) — المنصة المتكاملة لقطع غيار السيارات
              </p>

              <div className="footer-bottom-links">
                <Link to="/#privacy">سياسة الخصوصية</Link>
                <Link to="/#terms">شروط الاستخدام</Link>
                <Link to="/#guarantee">ضمان المطابقة</Link>
              </div>

              <div className="made-in-libya-badge">
                <span>صنع بكل فخر في ليبيا</span>
                <span>🇱🇾</span>
              </div>
            </div>
          </div>
        </footer>
      </div>
    </div>
  );
};

export default MainLayout;
