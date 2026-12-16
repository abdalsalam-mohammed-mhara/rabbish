import React, { useState } from 'react';
import { motion, AnimatePresence } from 'framer-motion';
import { 
  CheckCircle2, XCircle, FileText, Search, Clock, MapPin, 
  Phone, Building2, AlertCircle, UserCheck, Truck, ShoppingBag, Shield
} from 'lucide-react';
import { useStore } from '../../contexts/StoreContext';
import { useAuth } from '../../contexts/AuthContext';
import '../../styles/StoreManagement.css';

const AccountApproval = () => {
  const { stores, updateStore } = useStore();
  const { accountRequests, approveAccountRequest, rejectAccountRequest } = useAuth();
  const [searchTerm, setSearchTerm] = useState('');
  const [roleFilter, setRoleFilter] = useState('all');
  const [selectedItem, setSelectedItem] = useState(null);
  const [message, setMessage] = useState('');

  // Combine pending requests: from accountRequests and any pending stores
  const pendingRequests = (accountRequests || []).filter(r => r.status === 'pending');
  const pendingStores = (stores || []).filter(s => s.status === 'pending');

  // Unified list of pending approvals
  const allPending = [
    ...pendingRequests.map(r => ({
      id: r.id,
      type: 'account',
      requestCode: r.requestCode || 'REQ-0000',
      name: r.name,
      ownerName: r.name,
      email: r.email,
      phone: r.phone,
      city: r.city || 'طرابلس',
      role: r.role,
      storeName: r.storeName,
      vehicleType: r.vehicleType,
      createdAt: r.createdAt
    })),
    // Also include pending stores that don't match existing request
    ...pendingStores
      .filter(s => !pendingRequests.some(r => r.email === s.email))
      .map(s => ({
        id: s.id,
        type: 'store',
        requestCode: `STR-${s.id}`,
        name: s.name,
        ownerName: s.ownerName || s.name,
        email: s.email || 'store@rabsh.ly',
        phone: s.phone,
        city: s.city || 'طرابلس',
        role: 'store_manager',
        storeName: s.name,
        createdAt: s.createdAt
      }))
  ];

  const filteredItems = allPending.filter(item => {
    const matchesSearch = 
      (item.name || '').toLowerCase().includes(searchTerm.toLowerCase()) ||
      (item.requestCode || '').toLowerCase().includes(searchTerm.toLowerCase()) ||
      (item.city || '').toLowerCase().includes(searchTerm.toLowerCase()) ||
      (item.phone || '').includes(searchTerm);
    const matchesRole = roleFilter === 'all' || item.role === roleFilter;
    return matchesSearch && matchesRole;
  });

  const handleApprove = (item) => {
    if (window.confirm(`هل أنت متأكد من الموافقة على طلب (${item.name}) بكود ${item.requestCode}؟`)) {
      if (item.type === 'account') {
        const res = approveAccountRequest(item.id);
        if (res.success) {
          setMessage(`تمت الموافقة بنجاح على طلب ${item.name} (${item.requestCode}) وتم تفعيل حسابه.`);
        }
      } else {
        updateStore(item.id, { status: 'approved', isActive: true });
        setMessage(`تمت الموافقة على متجر ${item.name} وتفعيله.`);
      }
      setTimeout(() => setMessage(''), 4000);
    }
  };

  const handleReject = (item) => {
    if (window.confirm(`هل أنت متأكد من رفض طلب (${item.name})؟`)) {
      if (item.type === 'account') {
        rejectAccountRequest(item.id, 'رفض من قبل الإدارة العامة');
        setMessage(`تم رفض طلب ${item.name}.`);
      } else {
        updateStore(item.id, { status: 'rejected', isActive: false });
        setMessage(`تم رفض متجر ${item.name}.`);
      }
      setTimeout(() => setMessage(''), 4000);
    }
  };

  const getRoleLabel = (role) => {
    if (role === 'store_manager') return { label: 'مدير متجر', bg: 'rgba(249, 115, 22, 0.12)', color: '#f97316', icon: Building2 };
    if (role === 'driver') return { label: 'مندوب توصيل', bg: 'rgba(16, 185, 129, 0.12)', color: '#10b981', icon: Truck };
    return { label: 'مشتري / عميل', bg: 'rgba(59, 130, 246, 0.12)', color: '#3b82f6', icon: ShoppingBag };
  };

  return (
    <div className="admin-stores static-admin-view">
      <div className="glass-card">
        <div className="section-header" style={{ flexWrap: 'wrap', gap: '1rem' }}>
          <div>
            <h2 style={{ display: 'flex', alignItems: 'center', gap: '0.6rem' }}>
              <UserCheck className="text-primary" size={26} />
              طلبات تسجيل الحسابات والمتاجر
            </h2>
            <p style={{ color: 'var(--color-text-secondary)', margin: '0.25rem 0 0', fontSize: '0.92rem' }}>
              مراجعة واعتماد طلبات مدراء المتاجر، مندوبي التوصيل، والعملاء
            </p>
          </div>
          <span 
            className="badge" 
            style={{ 
              background: 'rgba(245, 158, 11, 0.15)', 
              color: '#d97706',
              border: '1px solid rgba(245, 158, 11, 0.3)',
              padding: '0.55rem 1.15rem',
              borderRadius: '9999px',
              fontSize: '0.92rem',
              fontWeight: '800',
              display: 'inline-flex',
              alignItems: 'center',
              gap: '0.45rem'
            }}
          >
            <Clock size={16} />
            {allPending.length} طلبات معلقة
          </span>
        </div>

        {message && (
          <div style={{
            padding: '0.85rem 1.15rem',
            borderRadius: '12px',
            background: 'rgba(16, 185, 129, 0.1)',
            border: '1px solid rgba(16, 185, 129, 0.25)',
            color: '#059669',
            fontWeight: '700',
            fontSize: '0.92rem',
            marginBottom: '1rem'
          }}>
            {message}
          </div>
        )}

        {/* Search & Filters */}
        <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', gap: '1rem', flexWrap: 'wrap', margin: '1.25rem 0' }}>
          <div style={{ position: 'relative', width: 'min(100%, 360px)' }}>
            <Search size={18} style={{ position: 'absolute', right: '1rem', top: '50%', transform: 'translateY(-50%)', color: '#64748b' }} />
            <input
              type="text"
              className="form-control"
              placeholder="ابحث بالاسم، كود الطلب، المدينة..."
              value={searchTerm}
              onChange={(e) => setSearchTerm(e.target.value)}
              style={{ paddingRight: '2.75rem' }}
            />
          </div>

          <div style={{ display: 'flex', gap: '0.5rem', flexWrap: 'wrap' }}>
            <button
              onClick={() => setRoleFilter('all')}
              style={{
                padding: '0.5rem 0.9rem',
                borderRadius: '10px',
                border: '1px solid var(--color-border)',
                background: roleFilter === 'all' ? 'var(--color-primary)' : 'transparent',
                color: roleFilter === 'all' ? 'white' : 'var(--color-text)',
                cursor: 'pointer',
                fontWeight: '700',
                fontSize: '0.85rem'
              }}
            >
              الكل ({allPending.length})
            </button>
            <button
              onClick={() => setRoleFilter('store_manager')}
              style={{
                padding: '0.5rem 0.9rem',
                borderRadius: '10px',
                border: '1px solid var(--color-border)',
                background: roleFilter === 'store_manager' ? '#f97316' : 'transparent',
                color: roleFilter === 'store_manager' ? 'white' : 'var(--color-text)',
                cursor: 'pointer',
                fontWeight: '700',
                fontSize: '0.85rem'
              }}
            >
              متاجر ({allPending.filter(i => i.role === 'store_manager').length})
            </button>
            <button
              onClick={() => setRoleFilter('driver')}
              style={{
                padding: '0.5rem 0.9rem',
                borderRadius: '10px',
                border: '1px solid var(--color-border)',
                background: roleFilter === 'driver' ? '#10b981' : 'transparent',
                color: roleFilter === 'driver' ? 'white' : 'var(--color-text)',
                cursor: 'pointer',
                fontWeight: '700',
                fontSize: '0.85rem'
              }}
            >
              مندوبين ({allPending.filter(i => i.role === 'driver').length})
            </button>
            <button
              onClick={() => setRoleFilter('customer')}
              style={{
                padding: '0.5rem 0.9rem',
                borderRadius: '10px',
                border: '1px solid var(--color-border)',
                background: roleFilter === 'customer' ? 'var(--color-primary)' : 'transparent',
                color: roleFilter === 'customer' ? 'white' : 'var(--color-text)',
                cursor: 'pointer',
                fontWeight: '700',
                fontSize: '0.85rem'
              }}
            >
              مشترين ({allPending.filter(i => i.role === 'customer').length})
            </button>
          </div>
        </div>

        {/* Stable Non-Hover Table */}
        <div className="table-responsive">
          <table className="admin-table static-table">
            <thead>
              <tr>
                <th>كود الطلب</th>
                <th>مقدم الطلب</th>
                <th>نوع الحساب</th>
                <th>رقم الهاتف</th>
                <th>المدينة</th>
                <th>تاريخ الطلب</th>
                <th style={{ textAlign: 'center' }}>القرار</th>
              </tr>
            </thead>
            <tbody>
              {filteredItems.map((item) => {
                const roleInfo = getRoleLabel(item.role);
                const RoleIcon = roleInfo.icon;
                return (
                  <tr key={item.id} className="static-row">
                    <td>
                      <span style={{
                        display: 'inline-block',
                        padding: '0.3rem 0.65rem',
                        borderRadius: '8px',
                        background: 'rgba(15, 118, 110, 0.08)',
                        color: 'var(--color-primary)',
                        fontWeight: '800',
                        fontSize: '0.9rem',
                        letterSpacing: '1px'
                      }}>
                        {item.requestCode}
                      </span>
                    </td>
                    <td>
                      <div>
                        <strong style={{ display: 'block', color: 'var(--color-text)', fontSize: '0.96rem' }}>{item.name}</strong>
                        {item.storeName && (
                          <span style={{ fontSize: '0.8rem', color: '#f97316', fontWeight: '600' }}>
                            {item.storeName}
                          </span>
                        )}
                      </div>
                    </td>
                    <td>
                      <span style={{
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.35rem',
                        padding: '0.25rem 0.7rem',
                        borderRadius: '8px',
                        background: roleInfo.bg,
                        color: roleInfo.color,
                        fontWeight: '700',
                        fontSize: '0.82rem'
                      }}>
                        <RoleIcon size={14} />
                        {roleInfo.label}
                      </span>
                    </td>
                    <td>
                      <div style={{ display: 'inline-flex', alignItems: 'center', gap: '0.35rem', direction: 'ltr', color: 'var(--color-text)', fontWeight: '600', fontSize: '0.88rem' }}>
                        <Phone size={14} color="var(--color-primary)" />
                        {item.phone || 'غير مسجل'}
                      </div>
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
                        {item.city}
                      </span>
                    </td>
                    <td style={{ color: 'var(--color-text-secondary)', fontSize: '0.88rem', fontWeight: '500' }}>
                      {new Date(item.createdAt || Date.now()).toLocaleDateString('ar-LY')}
                    </td>
                    <td>
                      <div className="action-buttons static-actions" style={{ justifyContent: 'center' }}>
                        <button 
                          className="btn-icon text-success static-btn" 
                          style={{
                            background: 'rgba(16, 185, 129, 0.12)',
                            color: '#10b981',
                            border: '1px solid rgba(16, 185, 129, 0.25)',
                            width: '36px',
                            height: '36px',
                            borderRadius: '10px'
                          }}
                          title="موافقة وتفعيل الحساب"
                          onClick={() => handleApprove(item)}
                        >
                          <CheckCircle2 size={18} />
                        </button>
                        <button 
                          className="btn-icon text-danger static-btn" 
                          style={{
                            background: 'rgba(239, 68, 68, 0.12)',
                            color: '#ef4444',
                            border: '1px solid rgba(239, 68, 68, 0.25)',
                            width: '36px',
                            height: '36px',
                            borderRadius: '10px'
                          }}
                          title="رفض الطلب"
                          onClick={() => handleReject(item)}
                        >
                          <XCircle size={18} />
                        </button>
                        <button 
                          className="btn-icon text-warning static-btn" 
                          style={{
                            background: 'rgba(245, 158, 11, 0.12)',
                            color: '#f59e0b',
                            border: '1px solid rgba(245, 158, 11, 0.25)',
                            width: '36px',
                            height: '36px',
                            borderRadius: '10px'
                          }}
                          title="عرض التفاصيل"
                          onClick={() => setSelectedItem(item)}
                        >
                          <FileText size={18} />
                        </button>
                      </div>
                    </td>
                  </tr>
                );
              })}
              
              {filteredItems.length === 0 && (
                <tr>
                  <td colSpan="7" className="text-center" style={{ padding: '4rem 1rem' }}>
                    <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: '0.85rem' }}>
                      <div style={{
                        width: '72px',
                        height: '72px',
                        borderRadius: '50%',
                        background: 'rgba(16, 185, 129, 0.08)',
                        display: 'flex',
                        alignItems: 'center',
                        justifyContent: 'center',
                        color: '#10b981'
                      }}>
                        <CheckCircle2 size={36} />
                      </div>
                      <h4 style={{ margin: 0, fontSize: '1.2rem', color: 'var(--color-text)' }}>لا توجد طلبات معلقة حالياً</h4>
                      <p style={{ margin: 0, color: 'var(--color-text-secondary)', fontSize: '0.9rem' }}>
                        تمت معالجة وتدقيق جميع طلبات الحسابات والمتاجر بنجاح.
                      </p>
                    </div>
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Details Modal */}
      <AnimatePresence>
        {selectedItem && (
          <div 
            className="modal-overlay"
            onClick={() => setSelectedItem(null)}
          >
            <div 
              className="glass-card modal-content"
              onClick={(e) => e.stopPropagation()}
              style={{ maxWidth: '480px' }}
            >
              <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem', marginBottom: '1.25rem' }}>
                <FileText size={24} color="var(--color-primary)" />
                <h3 style={{ margin: 0 }}>تفاصيل طلب الحساب</h3>
              </div>

              <div style={{ display: 'flex', flexDirection: 'column', gap: '0.85rem' }}>
                <div style={{ display: 'flex', justifyContent: 'space-between', padding: '0.65rem 0', borderBottom: '1px solid var(--color-border)' }}>
                  <span style={{ color: 'var(--color-text-secondary)' }}>كود الطلب:</span>
                  <strong style={{ color: 'var(--color-primary)', letterSpacing: '1px' }}>{selectedItem.requestCode}</strong>
                </div>
                <div style={{ display: 'flex', justifyContent: 'space-between', padding: '0.65rem 0', borderBottom: '1px solid var(--color-border)' }}>
                  <span style={{ color: 'var(--color-text-secondary)' }}>اسم مقدم الطلب:</span>
                  <strong>{selectedItem.name}</strong>
                </div>
                <div style={{ display: 'flex', justifyContent: 'space-between', padding: '0.65rem 0', borderBottom: '1px solid var(--color-border)' }}>
                  <span style={{ color: 'var(--color-text-secondary)' }}>نوع الحساب المطلوب:</span>
                  <strong>{getRoleLabel(selectedItem.role).label}</strong>
                </div>
                {selectedItem.storeName && (
                  <div style={{ display: 'flex', justifyContent: 'space-between', padding: '0.65rem 0', borderBottom: '1px solid var(--color-border)' }}>
                    <span style={{ color: 'var(--color-text-secondary)' }}>اسم المتجر:</span>
                    <strong>{selectedItem.storeName}</strong>
                  </div>
                )}
                {selectedItem.vehicleType && (
                  <div style={{ display: 'flex', justifyContent: 'space-between', padding: '0.65rem 0', borderBottom: '1px solid var(--color-border)' }}>
                    <span style={{ color: 'var(--color-text-secondary)' }}>نوع المركبة:</span>
                    <strong>{selectedItem.vehicleType}</strong>
                  </div>
                )}
                <div style={{ display: 'flex', justifyContent: 'space-between', padding: '0.65rem 0', borderBottom: '1px solid var(--color-border)' }}>
                  <span style={{ color: 'var(--color-text-secondary)' }}>البريد الإلكتروني:</span>
                  <span dir="ltr">{selectedItem.email}</span>
                </div>
                <div style={{ display: 'flex', justifyContent: 'space-between', padding: '0.65rem 0', borderBottom: '1px solid var(--color-border)' }}>
                  <span style={{ color: 'var(--color-text-secondary)' }}>رقم الهاتف:</span>
                  <strong dir="ltr">{selectedItem.phone || 'غير مسجل'}</strong>
                </div>
                <div style={{ display: 'flex', justifyContent: 'space-between', padding: '0.65rem 0', borderBottom: '1px solid var(--color-border)' }}>
                  <span style={{ color: 'var(--color-text-secondary)' }}>المدينة:</span>
                  <strong>{selectedItem.city}</strong>
                </div>
              </div>

              <div className="modal-actions" style={{ marginTop: '1.5rem', display: 'flex', gap: '0.75rem', justifyContent: 'flex-start' }}>
                <button 
                  className="btn btn-primary"
                  onClick={() => { handleApprove(selectedItem); setSelectedItem(null); }}
                  style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem' }}
                >
                  <CheckCircle2 size={16} />
                  موافقة واعتماد الحساب
                </button>
                <button 
                  className="btn btn-secondary"
                  onClick={() => setSelectedItem(null)}
                >
                  إغلاق
                </button>
              </div>
            </div>
          </div>
        )}
      </AnimatePresence>
    </div>
  );
};

export default AccountApproval;
