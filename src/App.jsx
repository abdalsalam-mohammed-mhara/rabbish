import React from 'react';
import { BrowserRouter as Router, Routes, Route } from 'react-router-dom';
import { AuthProvider } from './contexts/AuthContext';
import { StoreProvider } from './contexts/StoreContext';
import { OrderProvider } from './contexts/OrderContext';
import { useAuth } from './contexts/AuthContext';

// Layouts
import MainLayout from './components/layouts/MainLayout';
import StoreLayout from './layouts/StoreLayout';
import AdminLayout from './layouts/AdminLayout';
import DeliveryLayout from './layouts/DeliveryLayout';

// User Pages
import HomePage from './pages/user/HomePage';
import StorePage from './pages/user/StorePage';
import MyOrders from './pages/user/MyOrders';
import LoginPage from './pages/LoginPage';

// Store Admin
import StoreDashboard from './pages/store/StoreDashboard';
import ProductManager from './components/store/ProductManager';
import OrderManager from './components/store/OrderManager';
import StoreSettings from './components/store/StoreSettings';
import TeamManagement from './components/store/TeamManagement';

// Super Admin
import AdminDashboard from './pages/admin/AdminDashboard';
import StoreManagement from './components/admin/StoreManagement';
import CategoryManagement from './components/admin/CategoryManagement';
import AccountApproval from './components/admin/AccountApproval';

// Delivery
import DeliveryDashboard from './pages/delivery/DeliveryDashboard';

// Seller
import SellerDashboard from './pages/seller/SellerDashboard';
import { motion } from 'framer-motion';
import { Home, ShieldAlert, Sparkles } from 'lucide-react';

const NotFoundPage = () => (
  <motion.div 
    initial={{ opacity: 0, scale: 0.95, y: 20 }}
    animate={{ opacity: 1, scale: 1, y: 0 }}
    transition={{ duration: 0.4 }}
    className="glass-card" 
    style={{ 
      textAlign: 'center', 
      margin: '3rem auto', 
      padding: '4rem 2rem',
      maxWidth: '560px',
      borderRadius: '24px',
      boxShadow: '0 20px 50px rgba(15, 118, 110, 0.08)'
    }}
  >
    <div style={{
      fontSize: '6rem',
      fontWeight: '900',
      lineHeight: 1,
      marginBottom: '1rem',
      background: 'linear-gradient(135deg, var(--color-primary), var(--color-secondary))',
      WebkitBackgroundClip: 'text',
      WebkitTextFillColor: 'transparent',
      letterSpacing: '-2px'
    }}>
      404
    </div>
    <h3 style={{ fontSize: '1.5rem', marginBottom: '0.5rem', fontWeight: '800' }}>الصفحة غير موجودة</h3>
    <p style={{ color: 'var(--color-text-secondary)', maxWidth: '400px', margin: '0 auto 1.5rem', lineHeight: 1.6 }}>
      عذراً، الصفحة التي تبحث عنها غير متوفرة أو ربما تم تغيير مسارها في المنصة.
    </p>
    <a 
      href="/" 
      className="btn btn-primary" 
      style={{ 
        display: 'inline-flex', 
        alignItems: 'center', 
        gap: '0.5rem',
        padding: '0.8rem 1.8rem',
        borderRadius: '9999px',
        boxShadow: '0 6px 20px rgba(15, 118, 110, 0.25)'
      }}
    >
      <Home size={18} />
      <span>العودة للصفحة الرئيسية</span>
    </a>
  </motion.div>
);

const StorePermission = ({ permission, children }) => {
  const { currentUser } = useAuth();
  const allowed = currentUser?.role === 'store_manager' || currentUser?.permissions?.includes(permission);
  return allowed ? children : (
    <motion.div 
      initial={{ opacity: 0, y: 20 }}
      animate={{ opacity: 1, y: 0 }}
      className="glass-card" 
      style={{ 
        textAlign: 'center', 
        padding: '4rem 2rem',
        margin: '2rem auto',
        maxWidth: '500px',
        borderRadius: '20px'
      }}
    >
      <div style={{
        width: '64px',
        height: '64px',
        borderRadius: '50%',
        background: 'rgba(239, 68, 68, 0.1)',
        display: 'flex',
        alignItems: 'center',
        justifyContent: 'center',
        color: '#ef4444',
        margin: '0 auto 1rem'
      }}>
        <ShieldAlert size={32} />
      </div>
      <h2 style={{ fontSize: '1.4rem', marginBottom: '0.5rem' }}>لا تملك صلاحية الوصول</h2>
      <p style={{ color: 'var(--color-text-secondary)', margin: 0, fontSize: '0.95rem' }}>
        هذا القسم مخصص لإدارة المتجر أو يتطلب إذناً محدداً لحسابك. اطلب من مدير المتجر تحديث صلاحياتك.
      </p>
    </motion.div>
  );
};

const App = () => {
  return (
    <AuthProvider>
      <StoreProvider>
        <OrderProvider>
          <Router>
            <Routes>
              {/* Public / User Routes */}
              <Route path="/" element={<MainLayout />}>
                <Route index element={<HomePage />} />
                <Route path="store/:id" element={<StorePage />} />
                <Route path="my-orders" element={<MyOrders />} />
                <Route path="*" element={<NotFoundPage />} />
              </Route>

              {/* Login */}
              <Route path="/login" element={<LoginPage />} />

              {/* Store Admin Routes */}
              <Route path="/store-admin" element={<StoreLayout />}>
                <Route index element={<StoreDashboard />} />
                <Route path="products" element={<StorePermission permission="products"><ProductManager /></StorePermission>} />
                <Route path="orders" element={<StorePermission permission="orders"><OrderManager /></StorePermission>} />
                <Route path="settings" element={<StoreSettings />} />
                <Route path="team" element={<TeamManagement />} />
              </Route>

              {/* Seller Routes (uses same StoreLayout) */}
              <Route path="/seller" element={<StoreLayout />}>
                <Route index element={<SellerDashboard />} />
                <Route path="products" element={<StorePermission permission="products"><ProductManager /></StorePermission>} />
                <Route path="orders" element={<StorePermission permission="orders"><OrderManager /></StorePermission>} />
              </Route>

              {/* Super Admin Routes */}
              <Route path="/admin" element={<AdminLayout />}>
                <Route index element={<AdminDashboard />} />
                <Route path="stores" element={<StoreManagement />} />
                <Route path="categories" element={<CategoryManagement />} />
                <Route path="approvals" element={<AccountApproval />} />
              </Route>

              {/* Delivery Driver Routes */}
              <Route path="/delivery" element={<DeliveryLayout />}>
                <Route index element={<DeliveryDashboard />} />
                <Route path="available" element={<DeliveryDashboard />} />
                <Route path="active" element={<DeliveryDashboard />} />
                <Route path="completed" element={<DeliveryDashboard />} />
              </Route>
            </Routes>
          </Router>
        </OrderProvider>
      </StoreProvider>
    </AuthProvider>
  );
};

export default App;
