import React, { useState } from 'react';
import { 
  Building2, Plus, Search, Shield, ShieldOff, Clock, Trash2, 
  MapPin, Phone, User, CheckCircle2, AlertTriangle, Calendar, Sparkles, X, Edit2
} from 'lucide-react';
import { useStore } from '../../contexts/StoreContext';
import { useAuth } from '../../contexts/AuthContext';
import '../../styles/StoreManagement.css';

const StoreManagement = () => {
  const { stores, updateStore, deleteStore, addStore } = useStore();
  const { createTeamAccount } = useAuth();
  const [searchTerm, setSearchTerm] = useState('');
  const [statusFilter, setStatusFilter] = useState('all');
  const [selectedStore, setSelectedStore] = useState(null);
  const [isSubModalOpen, setIsSubModalOpen] = useState(false);
  const [isAddModalOpen, setIsAddModalOpen] = useState(false);
  const [isEditModalOpen, setIsEditModalOpen] = useState(false);
  const [duration, setDuration] = useState('1'); // months
  
  // Add store form state
  const [newStore, setNewStore] = useState({ name: '', ownerName: '', email: '', password: '', phone: '', city: '', address: '' });
  
  // Edit store form state
  const [editStoreData, setEditStoreData] = useState({ id: '', name: '', ownerName: '', phone: '', city: '', address: '', isActive: true });
  
  const [formMessage, setFormMessage] = useState('');

  const toggleStatus = (store) => {
    updateStore(store.id, { 
      isActive: !store.isActive 
    });
  };

  const openSubscriptionModal = (store) => {
    setSelectedStore(store);
    setIsSubModalOpen(true);
  };

  const openEditModal = (store) => {
    setEditStoreData({
      id: store.id,
      name: store.name || '',
      ownerName: store.ownerName || '',
      phone: store.phone || '',
      city: store.city || '',
      address: store.address || '',
      isActive: store.isActive !== false
    });
    setIsEditModalOpen(true);
  };

  const handleSaveEditStore = (e) => {
    e.preventDefault();
    if (!editStoreData.id) return;
    
    updateStore(editStoreData.id, {
      name: editStoreData.name,
      ownerName: editStoreData.ownerName,
      phone: editStoreData.phone,
      city: editStoreData.city,
      address: editStoreData.address,
      isActive: editStoreData.isActive
    });

    setFormMessage(`تم تعديل بيانات متجر "${editStoreData.name}" بنجاح.`);
    setIsEditModalOpen(false);
    setTimeout(() => setFormMessage(''), 4000);
  };

  const handleUpdateSubscription = (e) => {
    e.preventDefault();
    if (selectedStore) {
      const endDate = new Date();
      endDate.setMonth(endDate.getMonth() + parseInt(duration));
      
      updateStore(selectedStore.id, {
        subscriptionEnd: endDate.toISOString()
      });
      setIsSubModalOpen(false);
      setSelectedStore(null);
      setFormMessage(`تم تجديد اشتراك متجر "${selectedStore.name}" بنجاح.`);
      setTimeout(() => setFormMessage(''), 4000);
    }
  };

  const handleAddStore = (event) => {
    event.preventDefault();
    const id = `s${Date.now()}`;
    const subscriptionEnd = new Date();
    subscriptionEnd.setMonth(subscriptionEnd.getMonth() + Number(duration));
    const accountResult = createTeamAccount({
      name: newStore.ownerName,
      email: newStore.email,
      password: newStore.password,
      role: 'store_manager',
      storeId: id,
      permissions: ['products', 'orders', 'settings', 'team']
    });
    if (!accountResult.success) {
      setFormMessage(accountResult.message);
      return;
    }
    addStore({
      ...newStore,
      id,
      ownerId: accountResult.user.id,
      status: 'approved',
      isActive: true,
      rating: 5.0,
      createdAt: new Date().toISOString(),
      subscriptionEnd: subscriptionEnd.toISOString()
    });
    setNewStore({ name: '', ownerName: '', email: '', password: '', phone: '', city: '', address: '' });
    setFormMessage('تم إنشاء المتجر وحساب المدير بنجاح.');
    setIsAddModalOpen(false);
    setTimeout(() => setFormMessage(''), 4000);
  };

  const filteredStores = stores.filter(store => {
    const matchesSearch = (store.name || '').toLowerCase().includes(searchTerm.toLowerCase()) ||
      (store.ownerName || '').toLowerCase().includes(searchTerm.toLowerCase()) ||
      (store.city || '').toLowerCase().includes(searchTerm.toLowerCase());
    const matchesStatus = statusFilter === 'all' || 
      (statusFilter === 'active' && store.isActive) || 
      (statusFilter === 'inactive' && !store.isActive);
    return matchesSearch && matchesStatus;
  });

  const activeCount = stores.filter(s => s.isActive).length;
  const inactiveCount = stores.filter(s => !s.isActive).length;

  return (
    <div className="admin-stores static-admin-view">
      {/* Top Stat Overview */}
      <div style={{
        display: 'grid',
        gridTemplateColumns: 'repeat(auto-fit, minmax(200px, 1fr))',
        gap: '1rem',
        marginBottom: '1.5rem'
      }}>
        <div className="glass-card" style={{ padding: '1.25rem', display: 'flex', alignItems: 'center', gap: '1rem' }}>
          <div style={{ width: '48px', height: '48px', borderRadius: '14px', background: 'var(--gradient-primary)', display: 'flex', alignItems: 'center', justifyContent: 'center', color: 'white' }}>
            <Building2 size={24} />
          </div>
          <div>
            <h4 style={{ margin: 0, fontSize: '1.6rem', fontWeight: '900' }}>{stores.length}</h4>
            <p style={{ margin: 0, color: 'var(--color-text-secondary)', fontSize: '0.88rem', fontWeight: '600' }}>إجمالي المتاجر</p>
          </div>
        </div>

        <div className="glass-card" style={{ padding: '1.25rem', display: 'flex', alignItems: 'center', gap: '1rem' }}>
          <div style={{ width: '48px', height: '48px', borderRadius: '14px', background: 'rgba(16, 185, 129, 0.15)', display: 'flex', alignItems: 'center', justifyContent: 'center', color: '#10b981' }}>
            <CheckCircle2 size={24} />
          </div>
          <div>
            <h4 style={{ margin: 0, fontSize: '1.6rem', fontWeight: '900', color: '#10b981' }}>{activeCount}</h4>
            <p style={{ margin: 0, color: 'var(--color-text-secondary)', fontSize: '0.88rem', fontWeight: '600' }}>متاجر نشطة</p>
          </div>
        </div>

        <div className="glass-card" style={{ padding: '1.25rem', display: 'flex', alignItems: 'center', gap: '1rem' }}>
          <div style={{ width: '48px', height: '48px', borderRadius: '14px', background: 'rgba(239, 68, 68, 0.15)', display: 'flex', alignItems: 'center', justifyContent: 'center', color: '#ef4444' }}>
            <ShieldOff size={24} />
          </div>
          <div>
            <h4 style={{ margin: 0, fontSize: '1.6rem', fontWeight: '900', color: '#ef4444' }}>{inactiveCount}</h4>
            <p style={{ margin: 0, color: 'var(--color-text-secondary)', fontSize: '0.88rem', fontWeight: '600' }}>متاجر موقوفة</p>
          </div>
        </div>
      </div>

      <div className="glass-card">
        <div className="section-header" style={{ flexWrap: 'wrap', gap: '1rem' }}>
          <div>
            <h2 style={{ display: 'flex', alignItems: 'center', gap: '0.6rem' }}>
              <Building2 className="text-primary" size={26} />
              إدارة متاجر السكراب
            </h2>
            <p style={{ color: 'var(--color-text-secondary)', margin: '0.25rem 0 0', fontSize: '0.92rem' }}>
              تعديل بيانات، تفعيل، إيقاف، وتجديد اشتراكات المتاجر المسجلة في ليبيا
            </p>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem', flexWrap: 'wrap' }}>
            <button 
              className="btn btn-primary" 
              onClick={() => { setFormMessage(''); setIsAddModalOpen(true); }}
              style={{ display: 'inline-flex', alignItems: 'center', gap: '0.5rem' }}
            >
              <Plus size={18} />
              إضافة متجر جديد
            </button>
          </div>
        </div>

        {formMessage && (
          <div 
            style={{
              padding: '0.85rem 1.15rem',
              borderRadius: '12px',
              background: 'rgba(16, 185, 129, 0.1)',
              border: '1px solid rgba(16, 185, 129, 0.25)',
              color: '#059669',
              fontWeight: '700',
              fontSize: '0.92rem',
              marginBottom: '1rem'
            }}
          >
            {formMessage}
          </div>
        )}

        {/* Filters & Search */}
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '1rem', flexWrap: 'wrap', margin: '1.25rem 0' }}>
          <div style={{ position: 'relative', width: 'min(100%, 340px)' }}>
            <Search size={18} style={{ position: 'absolute', right: '1rem', top: '50%', transform: 'translateY(-50%)', color: '#64748b' }} />
            <input
              type="text"
              className="form-control"
              placeholder="ابحث بالاسم، المالك، المدينة..."
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              style={{ paddingRight: '2.75rem' }}
            />
          </div>

          <div style={{ display: 'flex', gap: '0.5rem' }}>
            <button
              onClick={() => setStatusFilter('all')}
              style={{
                padding: '0.5rem 1rem',
                borderRadius: '10px',
                border: '1px solid var(--color-border)',
                background: statusFilter === 'all' ? 'var(--color-primary)' : 'transparent',
                color: statusFilter === 'all' ? 'white' : 'var(--color-text)',
                cursor: 'pointer',
                fontWeight: '700',
                fontSize: '0.85rem'
              }}
            >
              الكل ({stores.length})
            </button>
            <button
              onClick={() => setStatusFilter('active')}
              style={{
                padding: '0.5rem 1rem',
                borderRadius: '10px',
                border: '1px solid var(--color-border)',
                background: statusFilter === 'active' ? '#10b981' : 'transparent',
                color: statusFilter === 'active' ? 'white' : 'var(--color-text)',
                cursor: 'pointer',
                fontWeight: '700',
                fontSize: '0.85rem'
              }}
            >
              النشطة ({activeCount})
            </button>
            <button
              onClick={() => setStatusFilter('inactive')}
              style={{
                padding: '0.5rem 1rem',
                borderRadius: '10px',
                border: '1px solid var(--color-border)',
                background: statusFilter === 'inactive' ? '#ef4444' : 'transparent',
                color: statusFilter === 'inactive' ? 'white' : 'var(--color-text)',
                cursor: 'pointer',
                fontWeight: '700',
                fontSize: '0.85rem'
              }}
            >
              الموقوفة ({inactiveCount})
            </button>
          </div>
        </div>

        {/* Stable Non-Hover Table */}
        <div className="table-responsive">
          <table className="admin-table static-table">
            <thead>
              <tr>
                <th>المتجر</th>
                <th>المالك</th>
                <th>المدينة</th>
                <th>تاريخ التسجيل</th>
                <th>نهاية الاشتراك</th>
                <th>الحالة</th>
                <th style={{ textAlign: 'center' }}>الإجراءات</th>
              </tr>
            </thead>
            <tbody>
              {filteredStores.map((store) => (
                <tr key={store.id} className="static-row">
                  <td>
                    <div className="store-info-cell" style={{ display: 'flex', alignItems: 'center', gap: '0.85rem' }}>
                      <div style={{
                        width: '44px',
                        height: '44px',
                        borderRadius: '12px',
                        overflow: 'hidden',
                        background: 'linear-gradient(135deg, rgba(15,118,110,0.1), rgba(20,184,166,0.1))',
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        border: '1px solid rgba(15, 118, 110, 0.15)',
                        flexShrink: 0
                      }}>
                        {store.coverImage || store.logo ? (
                          <img src={store.coverImage || store.logo} alt={store.name} style={{ width: '100%', height: '100%', objectFit: 'cover' }} />
                        ) : (
                          <Building2 size={22} color="var(--color-primary)" />
                        )}
                      </div>
                      <div>
                        <strong style={{ display: 'block', color: 'var(--color-text)', fontSize: '0.98rem' }}>{store.name}</strong>
                        <span style={{ fontSize: '0.82rem', color: 'var(--color-text-secondary)', fontWeight: '500' }}>{store.phone || 'بدون هاتف'}</span>
                      </div>
                    </div>
                  </td>
                  <td>
                    <span style={{ fontWeight: '700' }}>{store.ownerName || 'غير محدد'}</span>
                  </td>
                  <td>
                    <span style={{
                      display: 'inline-flex',
                      alignItems: 'center',
                      gap: '0.35rem',
                      padding: '0.2rem 0.6rem',
                      background: 'rgba(15, 118, 110, 0.06)',
                      borderRadius: '8px',
                      fontSize: '0.85rem',
                      color: 'var(--color-primary)',
                      fontWeight: '700'
                    }}>
                      <MapPin size={13} />
                      {store.city || 'ليبيا'}
                    </span>
                  </td>
                  <td style={{ color: 'var(--color-text-secondary)', fontSize: '0.88rem', fontWeight: '500' }}>
                    {new Date(store.createdAt || Date.now()).toLocaleDateString('ar-LY')}
                  </td>
                  <td>
                    <span style={{
                      display: 'inline-flex',
                      alignItems: 'center',
                      gap: '0.35rem',
                      fontSize: '0.88rem',
                      color: store.subscriptionEnd ? 'var(--color-text)' : 'var(--color-text-muted)',
                      fontWeight: '600'
                    }}>
                      <Calendar size={13} color="var(--color-text-muted)" />
                      {store.subscriptionEnd 
                        ? new Date(store.subscriptionEnd).toLocaleDateString('ar-LY') 
                        : 'غير محدد'}
                    </span>
                  </td>
                  <td>
                    <span 
                      style={{
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.35rem',
                        padding: '0.25rem 0.75rem',
                        borderRadius: '9999px',
                        fontSize: '0.82rem',
                        fontWeight: '800',
                        background: store.isActive ? 'rgba(16, 185, 129, 0.12)' : 'rgba(239, 68, 68, 0.12)',
                        color: store.isActive ? '#059669' : '#dc2626',
                        border: store.isActive ? '1px solid rgba(16, 185, 129, 0.25)' : '1px solid rgba(239, 68, 68, 0.25)'
                      }}
                    >
                      <span style={{ width: '7px', height: '7px', borderRadius: '50%', background: store.isActive ? '#10b981' : '#ef4444' }} />
                      {store.isActive ? 'نشط' : 'موقوف'}
                    </span>
                  </td>
                  <td>
                    <div className="action-buttons static-actions" style={{ justifyContent: 'center' }}>
                      {/* EDIT STORE BUTTON */}
                      <button 
                        className="btn-icon static-btn" 
                        style={{
                          background: 'rgba(59, 130, 246, 0.1)',
                          color: '#2563eb',
                          border: '1px solid rgba(59, 130, 246, 0.25)',
                          width: '36px',
                          height: '36px',
                          borderRadius: '10px'
                        }}
                        title="تعديل بيانات المتجر"
                        onClick={() => openEditModal(store)}
                      >
                        <Edit2 size={17} />
                      </button>

                      {/* Toggle status */}
                      <button 
                        className="btn-icon static-btn" 
                        style={{
                          background: store.isActive ? 'rgba(239, 68, 68, 0.1)' : 'rgba(16, 185, 129, 0.1)',
                          color: store.isActive ? '#ef4444' : '#10b981',
                          border: '1px solid var(--color-border)',
                          width: '36px',
                          height: '36px',
                          borderRadius: '10px'
                        }}
                        title={store.isActive ? 'إيقاف المتجر مؤقتاً' : 'تفعيل المتجر'}
                        onClick={() => toggleStatus(store)}
                      >
                        {store.isActive ? <ShieldOff size={18} /> : <Shield size={18} />}
                      </button>

                      {/* Renew sub */}
                      <button 
                        className="btn-icon static-btn" 
                        style={{
                          background: 'rgba(245, 158, 11, 0.1)',
                          color: '#f59e0b',
                          border: '1px solid rgba(245, 158, 11, 0.25)',
                          width: '36px',
                          height: '36px',
                          borderRadius: '10px'
                        }}
                        title="تجديد الاشتراك"
                        onClick={() => openSubscriptionModal(store)}
                      >
                        <Clock size={18} />
                      </button>

                      {/* Delete */}
                      <button 
                        className="btn-icon text-danger static-btn" 
                        style={{
                          background: 'rgba(239, 68, 68, 0.08)',
                          color: '#ef4444',
                          border: '1px solid rgba(239, 68, 68, 0.2)',
                          width: '36px',
                          height: '36px',
                          borderRadius: '10px'
                        }}
                        title="حذف المتجر"
                        onClick={() => {
                          if (window.confirm('هل أنت متأكد من حذف هذا المتجر نهائياً؟')) {
                            deleteStore(store.id);
                          }
                        }}
                      >
                        <Trash2 size={18} />
                      </button>
                    </div>
                  </td>
                </tr>
              ))}

              {filteredStores.length === 0 && (
                <tr>
                  <td colSpan="7" className="text-center" style={{ padding: '3rem 1rem' }}>
                    <p style={{ color: 'var(--color-text-secondary)', margin: 0 }}>لا توجد متاجر مطابقة لبحثك</p>
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* ═══ EDIT STORE MODAL ═══ */}
      {isEditModalOpen && (
        <div 
          className="modal-overlay" 
          onClick={() => setIsEditModalOpen(false)}
        >
          <div 
            className="glass-card modal-content" 
            onClick={(e) => e.stopPropagation()}
            style={{ maxWidth: '520px' }}
          >
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '1.25rem' }}>
              <h3 style={{ margin: 0, display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                <Edit2 size={22} color="var(--color-primary)" />
                تعديل بيانات المتجر
              </h3>
              <button 
                onClick={() => setIsEditModalOpen(false)}
                style={{ background: 'transparent', border: 'none', cursor: 'pointer', color: 'var(--color-text-secondary)' }}
              >
                <X size={20} />
              </button>
            </div>

            <form onSubmit={handleSaveEditStore} style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
              <div className="form-group" style={{ margin: 0 }}>
                <label>اسم المتجر</label>
                <input 
                  className="form-control" 
                  value={editStoreData.name} 
                  onChange={e => setEditStoreData({ ...editStoreData, name: e.target.value })} 
                  required 
                />
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.85rem' }}>
                <div className="form-group" style={{ margin: 0 }}>
                  <label>اسم المالك / المدير</label>
                  <input 
                    className="form-control" 
                    value={editStoreData.ownerName} 
                    onChange={e => setEditStoreData({ ...editStoreData, ownerName: e.target.value })} 
                    required 
                  />
                </div>
                <div className="form-group" style={{ margin: 0 }}>
                  <label>رقم هاتف التواصل</label>
                  <input 
                    type="tel" 
                    className="form-control" 
                    dir="ltr" 
                    value={editStoreData.phone} 
                    onChange={e => setEditStoreData({ ...editStoreData, phone: e.target.value })} 
                    required 
                  />
                </div>
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.85rem' }}>
                <div className="form-group" style={{ margin: 0 }}>
                  <label>المدينة</label>
                  <input 
                    className="form-control" 
                    value={editStoreData.city} 
                    onChange={e => setEditStoreData({ ...editStoreData, city: e.target.value })} 
                    required 
                  />
                </div>
                <div className="form-group" style={{ margin: 0 }}>
                  <label>العنوان بالتفصيل</label>
                  <input 
                    className="form-control" 
                    value={editStoreData.address} 
                    onChange={e => setEditStoreData({ ...editStoreData, address: e.target.value })} 
                    required 
                  />
                </div>
              </div>

              <div className="form-group" style={{ margin: 0 }}>
                <label>حالة المتجر</label>
                <select 
                  className="form-control"
                  value={editStoreData.isActive ? 'active' : 'inactive'}
                  onChange={e => setEditStoreData({ ...editStoreData, isActive: e.target.value === 'active' })}
                >
                  <option value="active">نشط ومتاح للعملاء</option>
                  <option value="inactive">موقوف مؤقتاً</option>
                </select>
              </div>

              <div className="modal-actions" style={{ marginTop: '0.75rem', display: 'flex', gap: '0.75rem' }}>
                <button className="btn btn-primary" type="submit" style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem' }}>
                  <CheckCircle2 size={17} />
                  حفظ التعديلات
                </button>
                <button className="btn btn-secondary" type="button" onClick={() => setIsEditModalOpen(false)}>
                  إلغاء
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* ═══ ADD STORE MODAL ═══ */}
      {isAddModalOpen && (
        <div 
          className="modal-overlay" 
          onClick={() => setIsAddModalOpen(false)}
        >
          <div 
            className="glass-card modal-content" 
            onClick={(e) => e.stopPropagation()}
            style={{ maxWidth: '540px' }}
          >
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '1.25rem' }}>
              <h3 style={{ margin: 0, display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                <Building2 size={22} color="var(--color-primary)" />
                إضافة متجر ومدير جديد
              </h3>
              <button 
                onClick={() => setIsAddModalOpen(false)}
                style={{ background: 'transparent', border: 'none', cursor: 'pointer', color: 'var(--color-text-secondary)' }}
              >
                <X size={20} />
              </button>
            </div>

            <form onSubmit={handleAddStore} style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.85rem' }}>
                <div className="form-group" style={{ margin: 0 }}>
                  <label>اسم المتجر</label>
                  <input className="form-control" placeholder="مثال: رابش المطار" value={newStore.name} onChange={e => setNewStore({ ...newStore, name: e.target.value })} required />
                </div>
                <div className="form-group" style={{ margin: 0 }}>
                  <label>اسم المدير / المالك</label>
                  <input className="form-control" placeholder="اسم صاحب المتجر" value={newStore.ownerName} onChange={e => setNewStore({ ...newStore, ownerName: e.target.value })} required />
                </div>
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.85rem' }}>
                <div className="form-group" style={{ margin: 0 }}>
                  <label>بريد المدير (لتسجيل الدخول)</label>
                  <input type="email" className="form-control" placeholder="store@rabsh.com" dir="ltr" value={newStore.email} onChange={e => setNewStore({ ...newStore, email: e.target.value })} required />
                </div>
                <div className="form-group" style={{ margin: 0 }}>
                  <label>كلمة مرور مؤقتة</label>
                  <input type="password" minLength="6" className="form-control" placeholder="6 أحرف على الأقل" value={newStore.password} onChange={e => setNewStore({ ...newStore, password: e.target.value })} required />
                </div>
              </div>

              <div style={{ display: 'grid', gridTemplateColumns: '1fr 1fr', gap: '0.85rem' }}>
                <div className="form-group" style={{ margin: 0 }}>
                  <label>رقم هاتف المتجر</label>
                  <input type="tel" className="form-control" placeholder="09XXXXXXXX" dir="ltr" value={newStore.phone} onChange={e => setNewStore({ ...newStore, phone: e.target.value })} required />
                </div>
                <div className="form-group" style={{ margin: 0 }}>
                  <label>المدينة</label>
                  <input className="form-control" placeholder="طرابلس، بنغازي..." value={newStore.city} onChange={e => setNewStore({ ...newStore, city: e.target.value })} required />
                </div>
              </div>

              <div className="form-group" style={{ margin: 0 }}>
                <label>العنوان بالتفصيل</label>
                <input className="form-control" placeholder="الشارع أو المنطقة أو نقطة دالة" value={newStore.address} onChange={e => setNewStore({ ...newStore, address: e.target.value })} required />
              </div>

              <div className="form-group" style={{ margin: 0 }}>
                <label>مدة الاشتراك المبدئية</label>
                <select className="form-control" value={duration} onChange={e => setDuration(e.target.value)}>
                  <option value="1">شهر واحد تجريبي</option>
                  <option value="3">3 أشهر</option>
                  <option value="6">6 أشهر</option>
                  <option value="12">سنة كاملة (موصى به)</option>
                </select>
              </div>

              <div className="modal-actions" style={{ marginTop: '0.75rem', display: 'flex', gap: '0.75rem' }}>
                <button className="btn btn-primary" type="submit" style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem' }}>
                  <Sparkles size={16} />
                  إنشاء المتجر والحساب
                </button>
                <button className="btn btn-secondary" type="button" onClick={() => setIsAddModalOpen(false)}>
                  إلغاء
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* ═══ SUBSCRIPTION MODAL ═══ */}
      {isSubModalOpen && (
        <div 
          className="modal-overlay"
          onClick={() => setIsSubModalOpen(false)}
        >
          <div 
            className="glass-card modal-content"
            onClick={(e) => e.stopPropagation()}
            style={{ maxWidth: '440px' }}
          >
            <div style={{ display: 'flex', alignItems: 'center', gap: '0.6rem', marginBottom: '1rem' }}>
              <Clock size={24} color="#f59e0b" />
              <h3 style={{ margin: 0 }}>تجديد اشتراك المتجر</h3>
            </div>
            <p style={{ color: 'var(--color-text-secondary)', margin: '0 0 1.25rem' }}>
              تجديد باقة اشتراك متجر: <strong style={{ color: 'var(--color-text)' }}>{selectedStore?.name}</strong>
            </p>
            
            <form onSubmit={handleUpdateSubscription}>
              <div className="form-group">
                <label>فترة التجديد الإضافية</label>
                <select 
                  value={duration}
                  onChange={(e) => setDuration(e.target.value)}
                  className="form-control"
                >
                  <option value="1">شهر واحد</option>
                  <option value="3">3 أشهر</option>
                  <option value="6">6 أشهر</option>
                  <option value="12">سنة كاملة</option>
                </select>
              </div>
              
              <div className="modal-actions" style={{ marginTop: '1.25rem', display: 'flex', gap: '0.75rem' }}>
                <button type="submit" className="btn btn-primary">
                  تأكيد التجديد
                </button>
                <button type="button" className="btn btn-secondary" onClick={() => setIsSubModalOpen(false)}>
                  إلغاء
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
};

export default StoreManagement;
