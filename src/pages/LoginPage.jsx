import React, { useState } from 'react';
import { useNavigate, Link } from 'react-router-dom';
import { motion, AnimatePresence } from 'framer-motion';
import {
  LogIn,
  UserPlus,
  Mail,
  Lock,
  User,
  Phone,
  Store,
  Eye,
  EyeOff,
  Wrench,
  Sparkles,
  Shield,
  ShoppingBag,
  Tag,
  Truck,
  ArrowRight,
  ArrowLeft,
  AlertCircle,
  CheckCircle2,
  ChevronDown,
  Search,
  Copy,
  Check,
  Clock,
  XCircle,
  MapPin,
  Car
} from 'lucide-react';
import { useAuth } from '../contexts/AuthContext';
import './LoginPage.css';

const LoginPage = () => {
  const [activeTab, setActiveTab] = useState('login'); // 'login' | 'register' | 'track'
  const [showPassword, setShowPassword] = useState(false);
  const [copiedCode, setCopiedCode] = useState(false);
  const [copiedPass, setCopiedPass] = useState(false);

  // Form states
  const [formData, setFormData] = useState({
    email: '',
    password: '',
    name: '',
    phone: '',
    role: 'customer', // 'customer' | 'store_manager' | 'driver'
    city: 'طرابلس',
    storeName: '',
    address: '',
    vehicleType: 'سيارة نقل خفيفة'
  });

  // Tracking tab states
  const [trackQuery, setTrackQuery] = useState('');
  const [trackPassword, setTrackPassword] = useState('');
  const [trackResult, setTrackResult] = useState(null);
  const [trackLoading, setTrackLoading] = useState(false);

  // Success / credentials modal state
  const [createdRequest, setCreatedRequest] = useState(null);

  const [error, setError] = useState('');
  const [success, setSuccess] = useState('');
  const [activeQuickUser, setActiveQuickUser] = useState(null);

  const { login, submitAccountRequest, trackAccountRequest } = useAuth();
  const navigate = useNavigate();

  const handleChange = (e) => {
    setFormData({ ...formData, [e.target.name]: e.target.value });
    setError('');
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    setError('');
    setSuccess('');

    if (activeTab === 'login') {
      const result = login(formData.email, formData.password);
      if (result.success) {
        const users = JSON.parse(localStorage.getItem('rabsh_users') || '[]');
        const user = users.find((u) => u.email.toLowerCase() === formData.email.trim().toLowerCase());
        if (user?.role === 'admin') navigate('/admin');
        else if (user?.role === 'store_manager') navigate('/store-admin');
        else if (user?.role === 'seller') navigate('/seller');
        else if (user?.role === 'driver') navigate('/delivery');
        else navigate('/');
      } else {
        if (result.isPendingRequest || result.isRejectedRequest) {
          const tracked = trackAccountRequest(result.requestCode, formData.password);
          if (tracked.success) {
            setTrackQuery(result.requestCode);
            setTrackPassword(formData.password);
            setTrackResult(tracked.request);
            setActiveTab('track');
            setError('');
          } else {
            setError(result.message);
          }
        } else {
          setError(result.message);
        }
      }
    } else if (activeTab === 'register') {
      if (!formData.name || !formData.email || !formData.password || !formData.phone) {
        setError('يرجى ملء جميع الحقول الأساسية المطلوبة.');
        return;
      }

      if (formData.role === 'store_manager' && !formData.storeName) {
        setError('يرجى إدخال اسم المتجر.');
        return;
      }

      const result = submitAccountRequest(formData);
      if (result.success) {
        setCreatedRequest(result.request);
        setSuccess('تم إرسال طلب تسجيل حسابك بنجاح! احتفظ بكود الطلب وكلمة المرور لمتابعة حالة اعتماد حسابك.');
      } else {
        setError(result.message);
      }
    }
  };

  const handleTrack = (e) => {
    e.preventDefault();
    setError('');
    setTrackResult(null);

    if (!trackQuery || !trackPassword) {
      setError('يرجى إدخال كود الطلب (أو البريد) وكلمة المرور.');
      return;
    }

    setTrackLoading(true);
    const res = trackAccountRequest(trackQuery, trackPassword);
    setTrackLoading(false);

    if (res.success) {
      setTrackResult(res.request);
    } else {
      setError(res.message);
    }
  };

  const copyToClipboard = (text, type) => {
    navigator.clipboard.writeText(text);
    if (type === 'code') {
      setCopiedCode(true);
      setTimeout(() => setCopiedCode(false), 2000);
    } else {
      setCopiedPass(true);
      setTimeout(() => setCopiedPass(false), 2000);
    }
  };

  const quickLogin = (email) => {
    setActiveQuickUser(email);
    setActiveTab('login');
    setFormData({
      ...formData,
      email,
      password: email === 'admin@rabsh.com' ? 'admin123' : '123456'
    });
    setError('');
    setSuccess('');
    setCreatedRequest(null);
  };

  const quickUsers = [
    {
      email: 'admin@rabsh.com',
      label: 'سوبر أدمن',
      badge: 'إدارة النظام',
      icon: Shield,
      accent: '#0f766e'
    },
    {
      email: 'khalid@rabsh.com',
      label: 'مدير متجر',
      badge: 'لوحة التاجر',
      icon: Store,
      accent: '#f97316'
    },
    {
      email: 'ahmed@rabsh.com',
      label: 'مشتري',
      badge: 'طلب وقطع',
      icon: ShoppingBag,
      accent: '#3b82f6'
    },
    {
      email: 'ali@rabsh.com',
      label: 'مندوب',
      badge: 'توصيل طلبات',
      icon: Truck,
      accent: '#10b981'
    }
  ];

  const formVariants = {
    hidden: { opacity: 0 },
    visible: {
      opacity: 1,
      transition: { staggerChildren: 0.05, delayChildren: 0.04 }
    }
  };

  const itemVariants = {
    hidden: { opacity: 0, y: 12 },
    visible: {
      opacity: 1,
      y: 0,
      transition: { type: 'spring', stiffness: 350, damping: 25 }
    }
  };

  const getRoleBadge = (role) => {
    if (role === 'store_manager') return { label: 'مدير متجر', color: '#f97316' };
    if (role === 'driver') return { label: 'مندوب توصيل', color: '#10b981' };
    return { label: 'مشتري / عميل', color: '#3b82f6' };
  };

  return (
    <div className="login-page" dir="rtl">
      {/* Background Animated Gradient & Floating Ambient Lights */}
      <div className="login-bg-effects" aria-hidden="true">
        <div className="login-grid-pattern"></div>
        <div className="ambient-glow glow-1"></div>
        <div className="ambient-glow glow-2"></div>
        <div className="ambient-glow glow-3"></div>
        <div className="ambient-glow glow-4"></div>
      </div>

      <motion.div
        className="login-container"
        initial={{ opacity: 0, y: 25, scale: 0.98 }}
        animate={{ opacity: 1, y: 0, scale: 1 }}
        transition={{ duration: 0.5, ease: [0.16, 1, 0.3, 1] }}
        style={{ maxWidth: '560px' }}
      >
        {/* Brand Header */}
        <div className="login-brand">
          <motion.div
            className="brand-logo-wrapper"
            initial={{ scale: 0, rotate: -20 }}
            animate={{ scale: 1, rotate: 0 }}
            transition={{ type: 'spring', stiffness: 220, damping: 18, delay: 0.1 }}
          >
            <div className="logo-badge">
              <Wrench className="logo-badge-icon" size={26} />
              <div className="logo-badge-ring"></div>
            </div>
            <div className="brand-titles">
              <h1 className="brand-name">رابش</h1>
              <span className="brand-tag">RABSH AUTO</span>
            </div>
          </motion.div>

          <p className="brand-subtitle">
            المنصة الذكية المتكاملة لقطع غيار السيارات ومستلزماتها في ليبيا
          </p>
        </div>

        {/* Segmented 3-Tab Switcher */}
        <div className="login-tabs-container">
          <div className="login-tabs" style={{ display: 'grid', gridTemplateColumns: 'repeat(3, 1fr)' }}>
            <button
              type="button"
              className={`tab-btn ${activeTab === 'login' ? 'active' : ''}`}
              onClick={() => {
                setActiveTab('login');
                setError('');
                setSuccess('');
                setCreatedRequest(null);
              }}
            >
              <LogIn size={17} className="tab-icon" />
              <span>تسجيل الدخول</span>
              {activeTab === 'login' && (
                <motion.div
                  className="tab-indicator"
                  layoutId="activeTabIndicator"
                  transition={{ type: 'spring', stiffness: 450, damping: 32 }}
                />
              )}
            </button>

            <button
              type="button"
              className={`tab-btn ${activeTab === 'register' ? 'active' : ''}`}
              onClick={() => {
                setActiveTab('register');
                setError('');
                setSuccess('');
                setCreatedRequest(null);
              }}
            >
              <UserPlus size={17} className="tab-icon" />
              <span>طلب حساب</span>
              {activeTab === 'register' && (
                <motion.div
                  className="tab-indicator"
                  layoutId="activeTabIndicator"
                  transition={{ type: 'spring', stiffness: 450, damping: 32 }}
                />
              )}
            </button>

            <button
              type="button"
              className={`tab-btn ${activeTab === 'track' ? 'active' : ''}`}
              onClick={() => {
                setActiveTab('track');
                setError('');
                setSuccess('');
                setCreatedRequest(null);
              }}
            >
              <Search size={17} className="tab-icon" />
              <span>تتبع الطلب</span>
              {activeTab === 'track' && (
                <motion.div
                  className="tab-indicator"
                  layoutId="activeTabIndicator"
                  transition={{ type: 'spring', stiffness: 450, damping: 32 }}
                />
              )}
            </button>
          </div>
        </div>

        {/* Alerts with AnimatePresence */}
        <AnimatePresence mode="wait">
          {error && (
            <motion.div
              key="alert-error"
              className="alert alert-error"
              initial={{ opacity: 0, y: -10, scale: 0.96 }}
              animate={{ opacity: 1, y: 0, scale: 1 }}
              exit={{ opacity: 0, y: -8, scale: 0.96 }}
              transition={{ duration: 0.25 }}
            >
              <AlertCircle size={18} className="alert-icon" />
              <span>{error}</span>
            </motion.div>
          )}

          {success && (
            <motion.div
              key="alert-success"
              className="alert alert-success"
              initial={{ opacity: 0, y: -10, scale: 0.96 }}
              animate={{ opacity: 1, y: 0, scale: 1 }}
              exit={{ opacity: 0, y: -8, scale: 0.96 }}
              transition={{ duration: 0.25 }}
            >
              <CheckCircle2 size={18} className="alert-icon" />
              <span>{success}</span>
            </motion.div>
          )}
        </AnimatePresence>

        {/* ═══ TAB 1: LOGIN ═══ */}
        {activeTab === 'login' && (
          <motion.form
            onSubmit={handleSubmit}
            className="login-form"
            variants={formVariants}
            initial="hidden"
            animate="visible"
            key="login-mode"
          >
            {/* Email */}
            <motion.div className="form-group" variants={itemVariants}>
              <label className="form-label" htmlFor="input-email">
                <Mail size={16} className="label-icon text-primary" />
                <span>البريد الإلكتروني</span>
              </label>
              <div className="input-wrapper">
                <input
                  id="input-email"
                  type="email"
                  name="email"
                  value={formData.email}
                  onChange={handleChange}
                  className="form-control ltr-input"
                  placeholder="example@rabsh.com"
                  dir="ltr"
                  required
                />
                <span className="input-adornment right-icon">
                  <Mail size={18} />
                </span>
              </div>
            </motion.div>

            {/* Password */}
            <motion.div className="form-group" variants={itemVariants}>
              <label className="form-label" htmlFor="input-password">
                <Lock size={16} className="label-icon text-primary" />
                <span>كلمة المرور</span>
              </label>
              <div className="input-wrapper">
                <input
                  id="input-password"
                  type={showPassword ? 'text' : 'password'}
                  name="password"
                  value={formData.password}
                  onChange={handleChange}
                  className="form-control has-left-action"
                  placeholder="••••••••"
                  required
                />
                <span className="input-adornment right-icon">
                  <Lock size={18} />
                </span>
                <button
                  type="button"
                  className="password-toggle"
                  onClick={() => setShowPassword(!showPassword)}
                  title={showPassword ? 'إخفاء كلمة المرور' : 'إظهار كلمة المرور'}
                >
                  {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                </button>
              </div>
            </motion.div>

            {/* Submit Button */}
            <motion.div variants={itemVariants} className="submit-wrapper">
              <motion.button
                type="submit"
                className="btn btn-primary login-btn"
                whileHover={{ scale: 1.015 }}
                whileTap={{ scale: 0.985 }}
              >
                <LogIn size={19} className="btn-icon" />
                <span>تسجيل الدخول للمنصة</span>
                <ArrowLeft size={17} className="btn-arrow" />
              </motion.button>
            </motion.div>
          </motion.form>
        )}

        {/* ═══ TAB 2: REGISTER (NEW ACCOUNT REQUEST) ═══ */}
        {activeTab === 'register' && (
          <>
            {createdRequest ? (
              /* Success / Credentials View */
              <motion.div
                initial={{ opacity: 0, scale: 0.95 }}
                animate={{ opacity: 1, scale: 1 }}
                style={{
                  background: 'rgba(16, 185, 129, 0.06)',
                  border: '2px solid rgba(16, 185, 129, 0.3)',
                  borderRadius: '16px',
                  padding: '1.75rem',
                  textAlign: 'center',
                  marginBottom: '1.5rem'
                }}
              >
                <div style={{
                  width: '64px',
                  height: '64px',
                  borderRadius: '50%',
                  background: 'rgba(16, 185, 129, 0.15)',
                  color: '#10b981',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'center',
                  margin: '0 auto 1rem'
                }}>
                  <CheckCircle2 size={36} />
                </div>

                <h3 style={{ margin: '0 0 0.5rem', color: '#8de8b9', fontSize: '1.3rem' }}>
                  تم إرسال طلبك بنجاح!
                </h3>
                <p style={{ color: 'var(--color-text-secondary)', fontSize: '0.9rem', marginBottom: '1.5rem', lineHeight: 1.6 }}>
                  طلب حسابك قيد المراجعة والاعتماد من قبل السوبر أدمن. يرجى الاحتفاظ بالبيانات التالية لتتبع حالة طلبك في أي وقت:
                </p>

                {/* Tracking Code Box */}
                <div style={{
                  background: 'var(--color-bg-pure)',
                  border: '1.5px dashed #10b981',
                  borderRadius: '12px',
                  padding: '1rem',
                  marginBottom: '1rem',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between'
                }}>
                  <div>
                    <span style={{ display: 'block', fontSize: '0.8rem', color: 'var(--color-text-muted)', textAlign: 'right' }}>
                      كود تتبع الطلب
                    </span>
                    <strong style={{ fontSize: '1.35rem', letterSpacing: '2px', color: 'var(--color-primary)' }}>
                      {createdRequest.requestCode}
                    </strong>
                  </div>
                  <button
                    type="button"
                    onClick={() => copyToClipboard(createdRequest.requestCode, 'code')}
                    style={{
                      background: 'rgba(15, 118, 110, 0.08)',
                      border: '1px solid rgba(15, 118, 110, 0.2)',
                      padding: '0.5rem 0.85rem',
                      borderRadius: '8px',
                      cursor: 'pointer',
                      display: 'flex',
                      alignItems: 'center',
                      gap: '0.35rem',
                      color: 'var(--color-primary)',
                      fontWeight: '700',
                      fontSize: '0.85rem'
                    }}
                  >
                    {copiedCode ? <Check size={16} /> : <Copy size={16} />}
                    <span>{copiedCode ? 'تم النسخ' : 'نسخ الكود'}</span>
                  </button>
                </div>

                {/* Password Box */}
                <div style={{
                  background: 'var(--color-bg-pure)',
                  border: '1.5px dashed #94a3b8',
                  borderRadius: '12px',
                  padding: '1rem',
                  marginBottom: '1.5rem',
                  display: 'flex',
                  alignItems: 'center',
                  justifyContent: 'space-between'
                }}>
                  <div>
                    <span style={{ display: 'block', fontSize: '0.8rem', color: 'var(--color-text-muted)', textAlign: 'right' }}>
                      كلمة المرور المسجلة
                    </span>
                    <strong style={{ fontSize: '1.1rem', color: 'var(--color-text)' }}>
                      {createdRequest.password}
                    </strong>
                  </div>
                  <button
                    type="button"
                    onClick={() => copyToClipboard(createdRequest.password, 'pass')}
                    style={{
                      background: 'rgba(100, 116, 139, 0.08)',
                      border: '1px solid rgba(100, 116, 139, 0.2)',
                      padding: '0.5rem 0.85rem',
                      borderRadius: '8px',
                      cursor: 'pointer',
                      display: 'flex',
                      alignItems: 'center',
                      gap: '0.35rem',
                      color: '#475569',
                      fontWeight: '700',
                      fontSize: '0.85rem'
                    }}
                  >
                    {copiedPass ? <Check size={16} /> : <Copy size={16} />}
                    <span>{copiedPass ? 'تم النسخ' : 'نسخ'}</span>
                  </button>
                </div>

                <div style={{ display: 'flex', gap: '0.75rem' }}>
                  <button
                    type="button"
                    className="btn btn-primary"
                    style={{ flex: 1, justifyContent: 'center' }}
                    onClick={() => {
                      setTrackQuery(createdRequest.requestCode);
                      setTrackPassword(createdRequest.password);
                      const tracked = trackAccountRequest(createdRequest.requestCode, createdRequest.password);
                      if (tracked.success) setTrackResult(tracked.request);
                      setActiveTab('track');
                      setCreatedRequest(null);
                    }}
                  >
                    <Search size={17} />
                    <span>متابعة حالة الطلب الآن</span>
                  </button>
                </div>
              </motion.div>
            ) : (
              /* Registration Form */
              <motion.form
                onSubmit={handleSubmit}
                className="login-form"
                variants={formVariants}
                initial="hidden"
                animate="visible"
                key="register-mode"
              >
                {/* Account Type Selection (Strictly: Customer, Store Manager, Driver. NO ADMIN!) */}
                <motion.div className="form-group" variants={itemVariants}>
                  <label className="form-label">
                    <Store size={16} className="label-icon text-primary" />
                    <span>حدد نوع الحساب المطلوب</span>
                  </label>
                  <div style={{
                    display: 'grid',
                    gridTemplateColumns: 'repeat(3, 1fr)',
                    gap: '0.6rem',
                    marginBottom: '0.5rem'
                  }}>
                    <button
                      type="button"
                      onClick={() => setFormData({ ...formData, role: 'customer' })}
                      style={{
                        padding: '0.75rem 0.5rem',
                        borderRadius: '12px',
                        border: `2px solid ${formData.role === 'customer' ? 'var(--color-primary)' : 'var(--color-border-strong)'}`,
                        background: formData.role === 'customer' ? 'rgba(57, 201, 184, 0.12)' : 'var(--color-surface-elevated)',
                        color: formData.role === 'customer' ? 'var(--color-primary)' : 'var(--color-text)',
                        cursor: 'pointer',
                        display: 'flex',
                        flexDirection: 'column',
                        alignItems: 'center',
                        gap: '0.35rem',
                        fontWeight: '700',
                        fontSize: '0.85rem'
                      }}
                    >
                      <ShoppingBag size={20} />
                      <span>مشتري</span>
                    </button>

                    <button
                      type="button"
                      onClick={() => setFormData({ ...formData, role: 'store_manager' })}
                      style={{
                        padding: '0.75rem 0.5rem',
                        borderRadius: '12px',
                        border: `2px solid ${formData.role === 'store_manager' ? '#f1a64a' : 'var(--color-border-strong)'}`,
                        background: formData.role === 'store_manager' ? 'rgba(241, 166, 74, 0.12)' : 'var(--color-surface-elevated)',
                        color: formData.role === 'store_manager' ? '#ffc274' : 'var(--color-text)',
                        cursor: 'pointer',
                        display: 'flex',
                        flexDirection: 'column',
                        alignItems: 'center',
                        gap: '0.35rem',
                        fontWeight: '700',
                        fontSize: '0.85rem'
                      }}
                    >
                      <Store size={20} />
                      <span>مدير متجر</span>
                    </button>

                    <button
                      type="button"
                      onClick={() => setFormData({ ...formData, role: 'driver' })}
                      style={{
                        padding: '0.75rem 0.5rem',
                        borderRadius: '12px',
                        border: `2px solid ${formData.role === 'driver' ? '#10b981' : 'var(--color-border-strong)'}`,
                        background: formData.role === 'driver' ? 'rgba(16, 185, 129, 0.14)' : 'var(--color-surface-elevated)',
                        color: formData.role === 'driver' ? '#6ee7b7' : 'var(--color-text)',
                        cursor: 'pointer',
                        display: 'flex',
                        flexDirection: 'column',
                        alignItems: 'center',
                        gap: '0.35rem',
                        fontWeight: '700',
                        fontSize: '0.85rem'
                      }}
                    >
                      <Truck size={20} />
                      <span>مندوب توصيل</span>
                    </button>
                  </div>
                </motion.div>

                {/* Full Name */}
                <motion.div className="form-group" variants={itemVariants}>
                  <label className="form-label" htmlFor="register-name">
                    <User size={16} className="label-icon text-primary" />
                    <span>الاسم الكامل</span>
                  </label>
                  <div className="input-wrapper">
                    <input
                      id="register-name"
                      type="text"
                      name="name"
                      value={formData.name}
                      onChange={handleChange}
                      className="form-control"
                      placeholder="الاسم الثلاثي"
                      required
                    />
                    <span className="input-adornment right-icon">
                      <User size={18} />
                    </span>
                  </div>
                </motion.div>

                {/* If Store Manager: Store Name */}
                {formData.role === 'store_manager' && (
                  <motion.div className="form-group" variants={itemVariants}>
                    <label className="form-label">
                      <Store size={16} className="label-icon text-primary" />
                      <span>اسم المحل / المتجر</span>
                    </label>
                    <div className="input-wrapper">
                      <input
                        type="text"
                        name="storeName"
                        value={formData.storeName}
                        onChange={handleChange}
                        className="form-control"
                        placeholder="مثال: رابش الأندلس لقطع تويوتا"
                        required
                      />
                      <span className="input-adornment right-icon">
                        <Store size={18} />
                      </span>
                    </div>
                  </motion.div>
                )}

                {/* City & Phone in Grid */}
                <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.75rem' }}>
                  <motion.div className="form-group" variants={itemVariants}>
                    <label className="form-label" htmlFor="register-phone">
                      <Phone size={16} className="label-icon text-primary" />
                      <span>رقم الهاتف</span>
                    </label>
                    <div className="input-wrapper">
                      <input
                        id="register-phone"
                        type="tel"
                        name="phone"
                        value={formData.phone}
                        onChange={handleChange}
                        className="form-control ltr-input"
                        placeholder="09XXXXXXXX"
                        dir="ltr"
                        required
                      />
                    </div>
                  </motion.div>

                  <motion.div className="form-group" variants={itemVariants}>
                    <label className="form-label">
                      <MapPin size={16} className="label-icon text-primary" />
                      <span>المدينة</span>
                    </label>
                    <div className="input-wrapper">
                      <input
                        type="text"
                        name="city"
                        value={formData.city}
                        onChange={handleChange}
                        className="form-control"
                        placeholder="طرابلس، بنغازي..."
                        required
                      />
                    </div>
                  </motion.div>
                </div>

                {/* If Driver: Vehicle Type */}
                {formData.role === 'driver' && (
                  <motion.div className="form-group" variants={itemVariants}>
                    <label className="form-label">
                      <Car size={16} className="label-icon text-primary" />
                      <span>نوع وسيلة التوصيل / المركبة</span>
                    </label>
                    <div className="input-wrapper">
                      <input
                        type="text"
                        name="vehicleType"
                        value={formData.vehicleType}
                        onChange={handleChange}
                        className="form-control"
                        placeholder="مثال: هايلوكس، هونداي، دراجة..."
                      />
                    </div>
                  </motion.div>
                )}

                {/* Email */}
                <motion.div className="form-group" variants={itemVariants}>
                  <label className="form-label" htmlFor="register-email">
                    <Mail size={16} className="label-icon text-primary" />
                    <span>البريد الإلكتروني (لتسجيل الدخول لاحقاً)</span>
                  </label>
                  <div className="input-wrapper">
                    <input
                      id="register-email"
                      type="email"
                      name="email"
                      value={formData.email}
                      onChange={handleChange}
                      className="form-control ltr-input"
                      placeholder="name@rabsh.com"
                      dir="ltr"
                      required
                    />
                    <span className="input-adornment right-icon">
                      <Mail size={18} />
                    </span>
                  </div>
                </motion.div>

                {/* Password */}
                <motion.div className="form-group" variants={itemVariants}>
                  <label className="form-label" htmlFor="register-password">
                    <Lock size={16} className="label-icon text-primary" />
                    <span>كلمة المرور</span>
                  </label>
                  <div className="input-wrapper">
                    <input
                      id="register-password"
                      type={showPassword ? 'text' : 'password'}
                      name="password"
                      value={formData.password}
                      onChange={handleChange}
                      className="form-control has-left-action"
                      placeholder="••••••••"
                      required
                    />
                    <span className="input-adornment right-icon">
                      <Lock size={18} />
                    </span>
                    <button
                      type="button"
                      className="password-toggle"
                      onClick={() => setShowPassword(!showPassword)}
                    >
                      {showPassword ? <EyeOff size={18} /> : <Eye size={18} />}
                    </button>
                  </div>
                </motion.div>

                {/* Submit Application Button */}
                <motion.div variants={itemVariants} className="submit-wrapper">
                  <motion.button
                    type="submit"
                    className="btn btn-primary login-btn"
                    whileHover={{ scale: 1.015 }}
                    whileTap={{ scale: 0.985 }}
                  >
                    <UserPlus size={19} className="btn-icon" />
                    <span>إرسال طلب التسجيل والحصول على الكود</span>
                    <ArrowLeft size={17} className="btn-arrow" />
                  </motion.button>
                </motion.div>
              </motion.form>
            )}
          </>
        )}

        {/* ═══ TAB 3: TRACK REQUEST ═══ */}
        {activeTab === 'track' && (
          <motion.div
            variants={formVariants}
            initial="hidden"
            animate="visible"
            key="track-mode"
          >
            <p style={{ color: 'var(--color-text-secondary)', fontSize: '0.9rem', marginBottom: '1.25rem', lineHeight: 1.6 }}>
              أدخل كود الطلب (أو البريد الإلكتروني) وكلمة المرور للتحقق من حالة موافقة السوبر أدمن على حسابك:
            </p>

            <form onSubmit={handleTrack}>
              <div className="form-group">
                <label className="form-label">
                  <Search size={16} className="label-icon text-primary" />
                  <span>كود الطلب (أو البريد الإلكتروني)</span>
                </label>
                <div className="input-wrapper">
                  <input
                    type="text"
                    value={trackQuery}
                    onChange={(e) => setTrackQuery(e.target.value)}
                    className="form-control"
                    placeholder="مثال: REQ-4521 أو البريد"
                    required
                  />
                  <span className="input-adornment right-icon">
                    <Search size={18} />
                  </span>
                </div>
              </div>

              <div className="form-group">
                <label className="form-label">
                  <Lock size={16} className="label-icon text-primary" />
                  <span>كلمة المرور</span>
                </label>
                <div className="input-wrapper">
                  <input
                    type="password"
                    value={trackPassword}
                    onChange={(e) => setTrackPassword(e.target.value)}
                    className="form-control"
                    placeholder="كلمة المرور المسجلة"
                    required
                  />
                  <span className="input-adornment right-icon">
                    <Lock size={18} />
                  </span>
                </div>
              </div>

              <motion.button
                type="submit"
                className="btn btn-primary login-btn"
                whileHover={{ scale: 1.015 }}
                whileTap={{ scale: 0.985 }}
                disabled={trackLoading}
                style={{ width: '100%', marginTop: '0.5rem' }}
              >
                <Search size={18} />
                <span>{trackLoading ? 'جاري الفحص...' : 'فحص حالة الطلب'}</span>
              </motion.button>
            </form>

            {/* Tracking Result Card */}
            {trackResult && (
              <motion.div
                initial={{ opacity: 0, y: 15 }}
                animate={{ opacity: 1, y: 0 }}
                style={{
                  marginTop: '1.5rem',
                  padding: '1.25rem',
                  borderRadius: '16px',
                  background: 'var(--color-surface-elevated)',
                  border: '1.5px solid var(--color-border)',
                  boxShadow: '0 4px 16px rgba(0,0,0,0.06)'
                }}
              >
                <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '1rem', borderBottom: '1px solid var(--color-border)', paddingBottom: '0.75rem' }}>
                  <div>
                    <span style={{ fontSize: '0.8rem', color: 'var(--color-text-muted)' }}>كود الطلب</span>
                    <h4 style={{ margin: 0, fontSize: '1.2rem', color: 'var(--color-primary)' }}>{trackResult.requestCode}</h4>
                  </div>
                  <div>
                    {trackResult.status === 'pending' && (
                      <span style={{
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.4rem',
                        padding: '0.35rem 0.85rem',
                        borderRadius: '9999px',
                        background: 'rgba(245, 158, 11, 0.12)',
                        color: '#d97706',
                        border: '1px solid rgba(245, 158, 11, 0.25)',
                        fontWeight: '700',
                        fontSize: '0.85rem'
                      }}>
                        <Clock size={15} />
                        قيد المراجعة
                      </span>
                    )}

                    {trackResult.status === 'approved' && (
                      <span style={{
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.4rem',
                        padding: '0.35rem 0.85rem',
                        borderRadius: '9999px',
                        background: 'rgba(16, 185, 129, 0.12)',
                        color: '#059669',
                        border: '1px solid rgba(16, 185, 129, 0.25)',
                        fontWeight: '700',
                        fontSize: '0.85rem'
                      }}>
                        <CheckCircle2 size={15} />
                        تمت الموافقة بنجاح
                      </span>
                    )}

                    {trackResult.status === 'rejected' && (
                      <span style={{
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.4rem',
                        padding: '0.35rem 0.85rem',
                        borderRadius: '9999px',
                        background: 'rgba(239, 68, 68, 0.12)',
                        color: '#dc2626',
                        border: '1px solid rgba(239, 68, 68, 0.25)',
                        fontWeight: '700',
                        fontSize: '0.85rem'
                      }}>
                        <XCircle size={15} />
                        تم رفض الطلب
                      </span>
                    )}
                  </div>
                </div>

                <div style={{ display: 'flex', flexDirection: 'column', gap: '0.5rem', fontSize: '0.9rem', marginBottom: '1.25rem' }}>
                  <div style={{ display: 'flex', justifyContent: 'space-between' }}>
                    <span style={{ color: 'var(--color-text-secondary)' }}>صاحب الطلب:</span>
                    <strong>{trackResult.name}</strong>
                  </div>
                  <div style={{ display: 'flex', justifyContent: 'space-between' }}>
                    <span style={{ color: 'var(--color-text-secondary)' }}>نوع الحساب:</span>
                    <strong style={{ color: getRoleBadge(trackResult.role).color }}>
                      {getRoleBadge(trackResult.role).label}
                    </strong>
                  </div>
                  {trackResult.storeName && (
                    <div style={{ display: 'flex', justifyContent: 'space-between' }}>
                      <span style={{ color: 'var(--color-text-secondary)' }}>اسم المتجر:</span>
                      <strong>{trackResult.storeName}</strong>
                    </div>
                  )}
                  <div style={{ display: 'flex', justifyContent: 'space-between' }}>
                    <span style={{ color: 'var(--color-text-secondary)' }}>تاريخ التقديم:</span>
                    <span>{new Date(trackResult.createdAt).toLocaleDateString('ar-LY')}</span>
                  </div>
                </div>

                {trackResult.status === 'pending' && (
                  <p style={{ margin: 0, padding: '0.75rem', background: 'rgba(245, 158, 11, 0.08)', borderRadius: '10px', fontSize: '0.85rem', color: '#92400e', lineHeight: 1.5 }}>
                    ⏳ طلبك قيد المراجعة والتدقيق من قبل السوبر أدمن، وسيتم تفعيل حسابك فور استيفاء الشروط.
                  </p>
                )}

                {trackResult.status === 'rejected' && (
                  <p style={{ margin: 0, padding: '0.75rem', background: 'rgba(239, 68, 68, 0.08)', borderRadius: '10px', fontSize: '0.9rem', color: '#991b1b', lineHeight: 1.6 }}>
                    تم رفض طلب الحساب.{trackResult.rejectReason ? ` السبب: ${trackResult.rejectReason}` : ' راجع إدارة رابش لمعرفة التفاصيل.'}
                  </p>
                )}

                {trackResult.status === 'approved' && (
                  <button
                    type="button"
                    className="btn btn-primary"
                    style={{ width: '100%', justifyContent: 'center' }}
                    onClick={() => {
                      setFormData({ ...formData, email: trackResult.email, password: trackResult.password });
                      setActiveTab('login');
                    }}
                  >
                    <LogIn size={17} />
                    <span>تسجيل الدخول إلى حسابك الآن</span>
                  </button>
                )}
              </motion.div>
            )}
          </motion.div>
        )}

        {/* Quick Demo Logins Section */}
        <div className="quick-login">
          <div className="quick-login-header">
            <Sparkles size={16} className="quick-header-icon" />
            <span className="quick-login-title">تجربة سريعة بأدوار النظام المختلفة:</span>
          </div>

          <div className="quick-login-buttons">
            {quickUsers.map((item) => {
              const IconComponent = item.icon;
              const isSelected = activeQuickUser === item.email;
              return (
                <motion.button
                  key={item.email}
                  type="button"
                  onClick={() => quickLogin(item.email)}
                  className={`quick-btn ${isSelected ? 'active-quick-btn' : ''}`}
                  whileHover={{ y: -2 }}
                  whileTap={{ scale: 0.96 }}
                  title={`${item.label} (${item.badge})`}
                >
                  <span className="quick-btn-icon-wrapper" style={{ color: item.accent }}>
                    <IconComponent size={14} />
                  </span>
                  <span className="quick-btn-label">{item.label}</span>
                  <span className="quick-btn-badge">{item.badge}</span>
                </motion.button>
              );
            })}
          </div>
        </div>

        {/* Footer */}
        <div className="login-footer">
          <Link to="/" className="back-home-link">
            <ArrowRight size={17} className="back-icon" />
            <span>العودة إلى الصفحة الرئيسية</span>
          </Link>
          <div className="security-notice">
            <span>🔒 منصة رابش الليبية - نظام معتمد ومحمي</span>
          </div>
        </div>
      </motion.div>
    </div>
  );
};

export default LoginPage;
