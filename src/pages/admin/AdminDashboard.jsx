import React, { useEffect, useState } from 'react';
import { motion } from 'framer-motion';
import { 
  Store, 
  Users, 
  ShoppingBag, 
  DollarSign, 
  TrendingUp, 
  ArrowUpRight,
  Clock, 
  CheckCircle2, 
  ShieldCheck, 
  Sparkles,
  Layers,
  ArrowRight
} from 'lucide-react';
import { Link } from 'react-router-dom';
import { useStore } from '../../contexts/StoreContext';
import '../../styles/AdminDashboard.css';

// Animated Counter component
const AnimatedNumber = ({ value }) => {
  // Extract number and suffix if any (e.g., "154,000 د.ل" or "1,250")
  const numericStr = String(value).replace(/[^0-9]/g, '');
  const targetNum = parseInt(numericStr, 10) || 0;
  const suffix = String(value).replace(/[0-9,]/g, '').trim();

  const [displayNum, setDisplayNum] = useState(0);

  useEffect(() => {
    let start = 0;
    const duration = 1200; // ms
    const stepTime = 25;
    const steps = duration / stepTime;
    const increment = targetNum / steps;

    const timer = setInterval(() => {
      start += increment;
      if (start >= targetNum) {
        setDisplayNum(targetNum);
        clearInterval(timer);
      } else {
        setDisplayNum(Math.floor(start));
      }
    }, stepTime);

    return () => clearInterval(timer);
  }, [targetNum]);

  return (
    <span>
      {displayNum.toLocaleString('ar-LY')}
      {suffix ? ` ${suffix}` : ''}
    </span>
  );
};

const StatCard = ({ title, value, icon: Icon, delay, gradient, trend, trendValue, subtitle }) => (
  <motion.div 
    className="admin-stat-card"
    initial={{ y: 25, opacity: 0 }}
    animate={{ y: 0, opacity: 1 }}
    transition={{ duration: 0.45, delay, ease: 'easeOut' }}
    whileHover={{ y: -4, transition: { duration: 0.2 } }}
  >
    <div className="stat-card-glow" style={{ background: gradient }} />
    <div className="stat-card-inner">
      <div className="stat-card-header">
        <div className="stat-icon-wrapper" style={{ background: gradient }}>
          <Icon size={24} className="stat-icon-svg" />
        </div>
        {trend && (
          <div className="stat-trend-badge positive">
            <TrendingUp size={14} />
            <span>{trendValue}</span>
          </div>
        )}
      </div>

      <div className="stat-info">
        <span className="stat-title">{title}</span>
        <h3 className="stat-number">
          <AnimatedNumber value={value} />
        </h3>
        {subtitle && <span className="stat-subtitle">{subtitle}</span>}
      </div>
    </div>
  </motion.div>
);

const AdminDashboard = () => {
  const { stores } = useStore();

  const stats = [
    { 
      title: 'إجمالي المتاجر', 
      value: stores.length.toString(), 
      icon: Store, 
      delay: 0.1,
      gradient: 'linear-gradient(135deg, #0f766e 0%, #14b8a6 100%)',
      trend: true,
      trendValue: '+14% هذا الشهر',
      subtitle: 'متاجر نشطة ومعتمدة'
    },
    { 
      title: 'العملاء المسجلين', 
      value: '1,250', 
      icon: Users, 
      delay: 0.2,
      gradient: 'linear-gradient(135deg, #3b82f6 0%, #60a5fa 100%)',
      trend: true,
      trendValue: '+22.4%',
      subtitle: 'مستخدم متفاعل بالمنصة'
    },
    { 
      title: 'الطلبات المكتملة', 
      value: '8,432', 
      icon: ShoppingBag, 
      delay: 0.3,
      gradient: 'linear-gradient(135deg, #8b5cf6 0%, #a78bfa 100%)',
      trend: true,
      trendValue: '+8.7%',
      subtitle: 'تم شحنها واستلامها'
    },
    { 
      title: 'إجمالي التداولات', 
      value: '154,000 د.ل', 
      icon: DollarSign, 
      delay: 0.4,
      gradient: 'linear-gradient(135deg, #ea580c 0%, #f97316 100%)',
      trend: true,
      trendValue: '+31.2%',
      subtitle: 'إجمالي حجم المبيعات'
    },
  ];

  const recentActivities = [
    {
      id: 1,
      title: 'تم تسجيل متجر جديد "قطع غيار طرابلس"',
      time: 'قبل 5 دقائق',
      icon: Store,
      badge: 'متجر جديد',
      badgeColor: '#14b8a6',
      desc: 'بانتظار مراجعة وتدقيق المستندات الرسمية للبدء في البيع'
    },
    {
      id: 2,
      title: 'عملية شراء مكتملة بقيمة 450 د.ل',
      time: 'قبل 15 دقيقة',
      icon: ShoppingBag,
      badge: 'طلب ناجح',
      badgeColor: '#10b981',
      desc: 'تمت العملية لصالح متجر "التميز لقطع السيارات - فرع بنغازي"'
    },
    {
      id: 3,
      title: 'تمت الموافقة على طلب انضمام "الشركة الليبية"',
      time: 'قبل 1 ساعة',
      icon: CheckCircle2,
      badge: 'اعتماد رسمي',
      badgeColor: '#3b82f6',
      desc: 'أصبح المتجر الآن مرئياً لجميع الزبائن على المنصة'
    },
    {
      id: 4,
      title: 'تحديث صلاحيات التاجر في متجر "المحترف"',
      time: 'قبل 3 ساعات',
      icon: ShieldCheck,
      badge: 'أمان الحساب',
      badgeColor: '#8b5cf6',
      desc: 'تمت إضافة صلاحية إدارة الفروع وفريق المبيعات بنجاح'
    }
  ];

  return (
    <div className="admin-dashboard-container">
      {/* Header Banner */}
      <motion.header 
        className="admin-dashboard-header"
        initial={{ y: -20, opacity: 0 }}
        animate={{ y: 0, opacity: 1 }}
        transition={{ duration: 0.4 }}
      >
        <div className="header-text">
          <div className="header-badge">
            <Sparkles size={14} />
            <span>نظام الإدارة المركزي</span>
          </div>
          <h2 className="header-title">نظرة عامة على المنصة</h2>
          <p className="header-subtitle">مرحباً بك في لوحة تحكم منصة رابش • ملخص حي للعمليات والمؤشرات</p>
        </div>

        <div className="header-actions">
          <div className="system-health-pill">
            <span className="health-dot" />
            <span className="health-text">الخوادم تعمل بكفاءة عالية</span>
          </div>
          <Link to="/admin/stores" className="header-cta-btn">
            <span>إدارة المتاجر</span>
            <ArrowUpRight size={18} />
          </Link>
        </div>
      </motion.header>

      {/* Primary Statistics Grid */}
      <section className="admin-stats-section">
        <div className="admin-stats-grid">
          {stats.map((stat, index) => (
            <StatCard key={index} {...stat} />
          ))}
        </div>
      </section>

      {/* Main Content Layout */}
      <div className="admin-dashboard-layout">
        {/* Recent Activity Timeline */}
        <motion.div 
          className="admin-activity-panel"
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.45, duration: 0.4 }}
        >
          <div className="panel-header">
            <div className="panel-title-group">
              <div className="panel-icon-capsule">
                <Clock size={20} />
              </div>
              <div>
                <h3 className="panel-title">أحدث النشاطات الحية</h3>
                <span className="panel-subtitle">متابعة فورية لجميع العمليات على النظام</span>
              </div>
            </div>
            <span className="panel-counter-badge">{recentActivities.length} نشاطات</span>
          </div>

          <div className="timeline-container">
            <div className="timeline-line" />
            {recentActivities.map((activity, idx) => {
              const ActivityIcon = activity.icon;
              return (
                <motion.div 
                  key={activity.id}
                  className="timeline-item"
                  initial={{ opacity: 0, x: -15 }}
                  animate={{ opacity: 1, x: 0 }}
                  transition={{ delay: 0.5 + idx * 0.1 }}
                >
                  <div className="timeline-node" style={{ borderColor: activity.badgeColor }}>
                    <ActivityIcon size={16} style={{ color: activity.badgeColor }} />
                  </div>

                  <div className="timeline-card">
                    <div className="timeline-card-header">
                      <span 
                        className="activity-badge" 
                        style={{ 
                          background: `${activity.badgeColor}18`, 
                          color: activity.badgeColor,
                          borderColor: `${activity.badgeColor}35`
                        }}
                      >
                        {activity.badge}
                      </span>
                      <span className="activity-time-stamp">
                        <Clock size={12} />
                        {activity.time}
                      </span>
                    </div>
                    <h4 className="activity-title">{activity.title}</h4>
                    <p className="activity-desc">{activity.desc}</p>
                  </div>
                </motion.div>
              );
            })}
          </div>
        </motion.div>

        {/* Quick Links and System Widget */}
        <motion.div 
          className="admin-quick-summary-panel"
          initial={{ opacity: 0, y: 20 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.55, duration: 0.4 }}
        >
          <div className="panel-header">
            <div className="panel-title-group">
              <div className="panel-icon-capsule purple">
                <Layers size={20} />
              </div>
              <div>
                <h3 className="panel-title">إجراءات سريعة</h3>
                <span className="panel-subtitle">الوصول المباشر لإدارة النظام</span>
              </div>
            </div>
          </div>

          <div className="quick-actions-list">
            <Link to="/admin/stores" className="quick-action-card">
              <div className="quick-action-icon teal">
                <Store size={20} />
              </div>
              <div className="quick-action-text">
                <h4>المتاجر والاشتراكات</h4>
                <p>متابعة الاشتراكات وتفعيل الحسابات</p>
              </div>
              <ArrowRight size={18} className="quick-action-arrow" />
            </Link>

            <Link to="/admin/approvals" className="quick-action-card">
              <div className="quick-action-icon orange">
                <ShieldCheck size={20} />
              </div>
              <div className="quick-action-text">
                <h4>طلبات الانضمام</h4>
                <p>مراجعة طلبات التجار ومزودي الخدمة</p>
              </div>
              <ArrowRight size={18} className="quick-action-arrow" />
            </Link>

            <Link to="/admin/categories" className="quick-action-card">
              <div className="quick-action-icon blue">
                <Layers size={20} />
              </div>
              <div className="quick-action-text">
                <h4>الأقسام والتصنيفات</h4>
                <p>تنظيم شجرة قطع الغيار والخدمات</p>
              </div>
              <ArrowRight size={18} className="quick-action-arrow" />
            </Link>
          </div>
        </motion.div>
      </div>
    </div>
  );
};

export default AdminDashboard;
