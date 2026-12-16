import React, { useState } from 'react';
import {
  Building2,
  UserPlus,
  UsersRound,
  MapPin,
  Phone,
  ShieldCheck,
  Trash2,
  Mail,
  Lock,
  User,
  KeyRound,
  CheckCircle2,
  AlertCircle,
  Truck,
  Store,
  ChevronDown,
  Layers,
  X
} from 'lucide-react';
import { motion, AnimatePresence } from 'framer-motion';
import { useAuth } from '../../contexts/AuthContext';
import { useStore } from '../../contexts/StoreContext';
import './TeamManagement.css';

const permissionOptions = [
  { id: 'products', label: 'المنتجات والمخزون', desc: 'إضافة وتعديل وحذف أصناف قطع الغيار' },
  { id: 'orders', label: 'الطلبات والتسعير', desc: 'استعراض طلبات الزبائن وإرسال عروض الأسعار' },
  { id: 'settings', label: 'إعدادات المتجر', desc: 'تعديل الشعار ومعلومات التواصل والموقع' }
];

const TeamManagement = () => {
  const { currentUser, createTeamAccount } = useAuth();
  const { stores, addStore, updateStore } = useStore();

  const storeId = currentUser?.storeId || 's1';
  const store = stores.find(item => item.id === storeId);
  const branches = stores.filter(item => item.parentStoreId === storeId);

  const [team, setTeam] = useState(() =>
    JSON.parse(localStorage.getItem('rabsh_users') || '[]').filter(
      user => user.storeId === storeId && user.id !== currentUser?.id
    )
  );

  const [account, setAccount] = useState({
    name: '',
    email: '',
    password: '',
    role: 'seller',
    permissions: ['products', 'orders']
  });

  const [branch, setBranch] = useState({ name: '', city: '', address: '', phone: '' });
  const [message, setMessage] = useState('');
  const [isError, setIsError] = useState(false);
  const [activeTab, setActiveTab] = useState('team'); // 'team' | 'branches'

  const togglePermission = (permission) => {
    setAccount(current => ({
      ...current,
      permissions: current.permissions.includes(permission)
        ? current.permissions.filter(item => item !== permission)
        : [...current.permissions, permission]
    }));
  };

  const submitAccount = (event) => {
    event.preventDefault();
    const result = createTeamAccount({ ...account, storeId, status: 'active' });
    if (!result.success) {
      setMessage(result.message);
      setIsError(true);
      return;
    }
    setTeam(current => [...current, result.user]);
    setAccount({ name: '', email: '', password: '', role: 'seller', permissions: ['products', 'orders'] });
    setIsError(false);
    setMessage('تم إنشاء حساب الموظف بنجاح! يمكنه الآن تسجيل الدخول مباشرة.');
  };

  const submitBranch = (event) => {
    event.preventDefault();
    const newStore = addStore({
      ...branch,
      ownerId: store?.ownerId || currentUser.id,
      ownerName: store?.ownerName || currentUser.name,
      description: store?.description || '',
      rating: 0,
      isActive: true,
      status: 'approved',
      parentStoreId: storeId,
      createdAt: new Date().toISOString(),
      subscriptionEnd: store?.subscriptionEnd || null
    });
    setBranch({ name: '', city: '', address: '', phone: '' });
    setIsError(false);
    setMessage(`تم إضافة الفرع الجديد "${newStore.name}" بنجاح.`);
  };

  const removeBranch = (branchId) => {
    if (window.confirm('هل تريد بالتأكيد إيقاف هذا الفرع؟')) {
      updateStore(branchId, { isActive: false, status: 'closed' });
      setMessage('تم إيقاف عمل الفرع المحدد.');
    }
  };

  return (
    <div className="team-mgmt-root">
      {/* Header Banner */}
      <div className="team-mgmt-header glass-panel">
        <div className="team-header-info">
          <div className="team-tag-badge">
            <ShieldCheck size={15} />
            <span>الهيكل التنظيمي</span>
          </div>
          <h1>إدارة فريق العمل والفروع</h1>
          <p>
            أضف موظفيك وحدد صلاحيات وصول كل حساب، وقم بإنشاء الفروع والمستودعات الإضافية لمتجرك.
          </p>
        </div>

        <div className="team-quick-stats">
          <div className="stat-pill">
            <UsersRound size={18} />
            <span>{team.length} حسابات موظفين</span>
          </div>
          <div className="stat-pill secondary">
            <Building2 size={18} />
            <span>{branches.length} فروع تابعة</span>
          </div>
        </div>
      </div>

      {/* Alert Notification */}
      <AnimatePresence>
        {message && (
          <motion.div
            initial={{ opacity: 0, y: -10 }}
            animate={{ opacity: 1, y: 0 }}
            exit={{ opacity: 0, y: -10 }}
            className={`team-alert-toast ${isError ? 'error' : 'success'}`}
          >
            {isError ? <AlertCircle size={20} /> : <CheckCircle2 size={20} />}
            <span>{message}</span>
            <button className="close-alert-btn" onClick={() => setMessage('')}>
              <X size={16} />
            </button>
          </motion.div>
        )}
      </AnimatePresence>

      {/* Tabs Switcher */}
      <div className="team-tabs-bar glass-panel">
        <button
          className={`team-nav-tab ${activeTab === 'team' ? 'active' : ''}`}
          onClick={() => setActiveTab('team')}
        >
          <UsersRound size={18} />
          <span>حسابات فريق المتجر ({team.length})</span>
        </button>
        <button
          className={`team-nav-tab ${activeTab === 'branches' ? 'active' : ''}`}
          onClick={() => setActiveTab('branches')}
        >
          <Building2 size={18} />
          <span>فروع ومواقع المتجر ({branches.length})</span>
        </button>
      </div>

      {/* TAB 1: TEAM MEMBERS */}
      {activeTab === 'team' && (
        <div className="team-tab-content">
          {/* Create Member Form Card */}
          <div className="create-member-card glass-panel">
            <div className="card-section-title">
              <div className="icon-badge primary">
                <UserPlus size={20} />
              </div>
              <div>
                <h3>إضافة عضو جديد للفريق</h3>
                <p>أنشئ حساباً لموظف مع تحديد الدور والصلاحيات المسموح بها في لوحة التحكم</p>
              </div>
            </div>

            <form onSubmit={submitAccount} className="team-modern-form">
              <div className="form-inputs-grid">
                <div className="form-group">
                  <label className="form-label">
                    <User size={15} />
                    اسم الموظف *
                  </label>
                  <input
                    type="text"
                    className="form-control"
                    placeholder="مثال: أحمد عبد الله"
                    value={account.name}
                    onChange={event => setAccount({ ...account, name: event.target.value })}
                    required
                  />
                </div>

                <div className="form-group">
                  <label className="form-label">
                    <Mail size={15} />
                    البريد الإلكتروني للدخول *
                  </label>
                  <input
                    type="email"
                    className="form-control"
                    placeholder="name@store.ly"
                    value={account.email}
                    onChange={event => setAccount({ ...account, email: event.target.value })}
                    required
                  />
                </div>

                <div className="form-group">
                  <label className="form-label">
                    <Lock size={15} />
                    كلمة المرور المؤقتة *
                  </label>
                  <input
                    type="password"
                    minLength="6"
                    className="form-control"
                    placeholder="لا تقل عن 6 أحرف"
                    value={account.password}
                    onChange={event => setAccount({ ...account, password: event.target.value })}
                    required
                  />
                </div>

                <div className="form-group">
                  <label className="form-label">
                    <KeyRound size={15} />
                    الدور الوظيفي *
                  </label>
                  <select
                    className="form-control"
                    value={account.role}
                    onChange={event => setAccount({ ...account, role: event.target.value })}
                  >
                    <option value="seller">بائع / مسؤول متجر</option>
                    <option value="driver">مندوب توصيل</option>
                  </select>
                </div>
              </div>

              {account.role === 'seller' && (
                <div className="permissions-selection-box">
                  <span className="permissions-title">
                    <Layers size={16} />
                    صلاحيات الوصول للوحة التحكم:
                  </span>
                  <div className="permissions-pills-row">
                    {permissionOptions.map(permission => {
                      const isChecked = account.permissions.includes(permission.id);
                      return (
                        <div
                          key={permission.id}
                          className={`perm-pill-card ${isChecked ? 'active' : ''}`}
                          onClick={() => togglePermission(permission.id)}
                        >
                          <div className="perm-checkbox-circle">
                            {isChecked && <CheckCircle2 size={16} />}
                          </div>
                          <div className="perm-text-group">
                            <strong>{permission.label}</strong>
                            <small>{permission.desc}</small>
                          </div>
                        </div>
                      );
                    })}
                  </div>
                </div>
              )}

              <div className="form-submit-row">
                <button type="submit" className="btn btn-primary add-member-btn">
                  <UserPlus size={18} />
                  <span>إنشاء حساب الموظف</span>
                </button>
              </div>
            </form>
          </div>

          {/* Members List Cards */}
          <div className="team-members-section">
            <h3 className="section-title">أعضاء الفريق الحاليين</h3>

            {team.length === 0 ? (
              <div className="glass-panel empty-team-state">
                <UsersRound size={48} className="empty-icon-muted" />
                <h4>لا توجد حسابات موظفين بعد</h4>
                <p>استخدم النموذج أعلاه لإنشاء حسابات للبائعين ومندوبي التوصيل في متجرك.</p>
              </div>
            ) : (
              <div className="team-cards-grid">
                {team.map(member => {
                  const isDriver = member.role === 'driver';
                  const initials = member.name
                    ? member.name.split(' ').map(n => n[0]).slice(0, 2).join('')
                    : 'U';

                  return (
                    <motion.div
                      key={member.id}
                      whileHover={{ y: -3 }}
                      className="member-card glass-panel"
                    >
                      <div className="member-card-header">
                        <div className="member-avatar">
                          {initials}
                        </div>
                        <div className="member-meta">
                          <h4 className="member-name">{member.name}</h4>
                          <span className="member-email">{member.email}</span>
                        </div>
                        <span className={`member-role-badge ${isDriver ? 'driver' : 'seller'}`}>
                          {isDriver ? <Truck size={13} /> : <Store size={13} />}
                          {isDriver ? 'مندوب توصيل' : member.role === 'store_manager' ? 'مدير متجر' : 'بائع'}
                        </span>
                      </div>

                      <div className="member-card-body">
                        <span className="permissions-summary-label">الصلاحيات الممنوحة:</span>
                        <div className="member-perms-list">
                          {isDriver ? (
                            <span className="perm-chip">إدارة ومتابعة التوصيل</span>
                          ) : (member.permissions || []).length > 0 ? (
                            member.permissions.map(p => {
                              const opt = permissionOptions.find(o => o.id === p);
                              return (
                                <span key={p} className="perm-chip">
                                  {opt ? opt.label : p}
                                </span>
                              );
                            })
                          ) : (
                            <span className="no-perms-chip">بدون صلاحيات وصول</span>
                          )}
                        </div>
                      </div>

                      <div className="member-card-footer">
                        <span className="member-status-active">
                          <span className="status-dot online" />
                          حساب نشط
                        </span>
                      </div>
                    </motion.div>
                  );
                })}
              </div>
            )}
          </div>
        </div>
      )}

      {/* TAB 2: BRANCHES */}
      {activeTab === 'branches' && (
        <div className="branches-tab-content">
          {/* Add Branch Form Card */}
          <div className="create-branch-card glass-panel">
            <div className="card-section-title">
              <div className="icon-badge amber">
                <Building2 size={20} />
              </div>
              <div>
                <h3>إضافة فرع أو مستودع جديد</h3>
                <p>سجل الفروع الإضافية لتسهيل وصول الزبائن واستلام الطلبات</p>
              </div>
            </div>

            <form onSubmit={submitBranch} className="team-modern-form">
              <div className="form-inputs-grid">
                <div className="form-group">
                  <label className="form-label">
                    <Building2 size={15} />
                    اسم الفرع *
                  </label>
                  <input
                    type="text"
                    className="form-control"
                    placeholder="مثال: فرع جنزور، مستودع بنغازي..."
                    value={branch.name}
                    onChange={event => setBranch({ ...branch, name: event.target.value })}
                    required
                  />
                </div>

                <div className="form-group">
                  <label className="form-label">
                    <MapPin size={15} />
                    المدينة *
                  </label>
                  <input
                    type="text"
                    className="form-control"
                    placeholder="مثال: طرابلس، بنغازي..."
                    value={branch.city}
                    onChange={event => setBranch({ ...branch, city: event.target.value })}
                    required
                  />
                </div>

                <div className="form-group">
                  <label className="form-label">
                    <MapPin size={15} />
                    العنوان بالتفصيل *
                  </label>
                  <input
                    type="text"
                    className="form-control"
                    placeholder="الشارع، نقطة دالة، المنطقة..."
                    value={branch.address}
                    onChange={event => setBranch({ ...branch, address: event.target.value })}
                    required
                  />
                </div>

                <div className="form-group">
                  <label className="form-label">
                    <Phone size={15} />
                    رقم هاتف الفرع *
                  </label>
                  <input
                    type="tel"
                    className="form-control"
                    placeholder="0910000000"
                    value={branch.phone}
                    onChange={event => setBranch({ ...branch, phone: event.target.value })}
                    required
                  />
                </div>
              </div>

              <div className="form-submit-row">
                <button type="submit" className="btn btn-primary add-branch-btn">
                  <Building2 size={18} />
                  <span>تسجيل الفرع الجديد</span>
                </button>
              </div>
            </form>
          </div>

          {/* Branches List */}
          <div className="branches-list-section">
            <h3 className="section-title">فروع المتجر المسجلة</h3>

            {branches.length === 0 ? (
              <div className="glass-panel empty-team-state">
                <Building2 size={48} className="empty-icon-muted" />
                <h4>لم تقم بإضافة أي فروع تابعة</h4>
                <p>يمكنك توسيع نطاق متجرك بإضافة فروع متعددة ونقاط بيع تابعة.</p>
              </div>
            ) : (
              <div className="branches-cards-grid">
                {branches.map(item => (
                  <motion.div
                    key={item.id}
                    whileHover={{ y: -3 }}
                    className="branch-card glass-panel"
                  >
                    <div className="branch-card-header">
                      <div className="branch-icon-box">
                        <MapPin size={22} />
                      </div>
                      <div className="branch-header-texts">
                        <h4 className="branch-name">{item.name}</h4>
                        <span className={`branch-status-tag ${item.isActive ? 'active' : 'closed'}`}>
                          {item.isActive ? 'فرع نشط' : 'فرع موقوف'}
                        </span>
                      </div>
                      {item.isActive && (
                        <button
                          className="delete-branch-btn"
                          title="إيقاف عمل هذا الفرع"
                          type="button"
                          onClick={() => removeBranch(item.id)}
                        >
                          <Trash2 size={17} />
                        </button>
                      )}
                    </div>

                    <div className="branch-card-body">
                      <div className="branch-info-row">
                        <MapPin size={15} className="row-icon" />
                        <span>{item.city}، {item.address}</span>
                      </div>
                      <div className="branch-info-row">
                        <Phone size={15} className="row-icon" />
                        <span>{item.phone || 'لا يوجد هاتف مسجل'}</span>
                      </div>
                    </div>
                  </motion.div>
                ))}
              </div>
            )}
          </div>
        </div>
      )}
    </div>
  );
};

export default TeamManagement;
