import React, { useState } from 'react';
import { Plus, Edit2, Trash2, Layers, Search, Tag, X, Sparkles, FolderTree } from 'lucide-react';
import { useStore } from '../../contexts/StoreContext';
import '../../styles/StoreManagement.css';
import '../../styles/CategoryManagement.css';

const CategoryManagement = () => {
  const { categories, products, refreshData } = useStore();
  const [searchTerm, setSearchTerm] = useState('');
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [editingCat, setEditingCat] = useState(null);
  
  const [formData, setFormData] = useState({
    name: '',
    description: '',
    icon: '⚙️',
    color: '#0f766e'
  });

  const saveCategories = (updatedCategories) => {
    localStorage.setItem('rabsh_categories', JSON.stringify(updatedCategories));
    refreshData();
  };

  const openModal = (category = null) => {
    if (category) {
      setEditingCat(category);
      setFormData({ 
        name: category.name || '', 
        description: category.description || '',
        icon: category.icon || '⚙️',
        color: category.color || '#0f766e'
      });
    } else {
      setEditingCat(null);
      setFormData({ name: '', description: '', icon: '⚙️', color: '#0f766e' });
    }
    setIsModalOpen(true);
  };

  const closeModal = () => {
    setIsModalOpen(false);
    setEditingCat(null);
  };

  const handleSubmit = (e) => {
    e.preventDefault();
    if (editingCat) {
      saveCategories(categories.map(c => 
        c.id === editingCat.id ? { ...c, ...formData } : c
      ));
    } else {
      const newCategory = {
        id: `c${Date.now()}`,
        ...formData
      };
      saveCategories([...categories, newCategory]);
    }
    closeModal();
  };

  const deleteCategory = (id) => {
    if (window.confirm('هل أنت متأكد من حذف هذا القسم؟')) {
      saveCategories(categories.filter(c => c.id !== id));
    }
  };

  const filteredCategories = categories.filter(c => 
    (c.name || '').toLowerCase().includes(searchTerm.toLowerCase()) ||
    (c.description || '').toLowerCase().includes(searchTerm.toLowerCase())
  );

  return (
    <div className="admin-categories static-admin-view">
      <div className="glass-card">
        <div className="section-header" style={{ flexWrap: 'wrap', gap: '1rem' }}>
          <div>
            <h2 style={{ display: 'flex', alignItems: 'center', gap: '0.6rem' }}>
              <FolderTree className="text-primary" size={26} />
              تصنيفات وأقسام قطع الغيار
            </h2>
            <p style={{ color: 'var(--color-text-secondary)', margin: '0.25rem 0 0', fontSize: '0.92rem' }}>
              تنظيم وتصنيف القطع (محركات، هياكل، إطارات، فلاتر، كهرباء...)
            </p>
          </div>
          <div style={{ display: 'flex', alignItems: 'center', gap: '0.75rem' }}>
            <span className="badge" style={{ padding: '0.45rem 0.9rem', borderRadius: '9999px', fontWeight: '800' }}>
              {categories.length} قسم معتمد
            </span>
            <button 
              className="btn btn-primary" 
              onClick={() => openModal()}
              style={{ display: 'inline-flex', alignItems: 'center', gap: '0.45rem' }}
            >
              <Plus size={18} />
              إضافة قسم جديد
            </button>
          </div>
        </div>

        {/* Search Bar */}
        <div style={{ margin: '1.25rem 0', position: 'relative', maxWidth: '360px' }}>
          <Search size={18} style={{ position: 'absolute', right: '1rem', top: '50%', transform: 'translateY(-50%)', color: '#64748b' }} />
          <input
            type="text"
            className="form-control"
            placeholder="بحث في أسماء وتفاصيل الأقسام..."
            value={searchTerm}
            onChange={(e) => setSearchTerm(e.target.value)}
            style={{ paddingRight: '2.75rem' }}
          />
        </div>

        <div className="table-responsive">
          <table className="admin-table static-table">
            <thead>
              <tr>
                <th>القسم والرمز</th>
                <th>عدد القطع التابعة</th>
                <th>الوصف</th>
                <th style={{ textAlign: 'center' }}>الإجراءات</th>
              </tr>
            </thead>
            <tbody>
              {filteredCategories.map((cat) => {
                const productCount = (products || []).filter(p => p.categoryId === cat.id).length;
                return (
                  <tr key={cat.id} className="static-row">
                    <td>
                      <div style={{ display: 'flex', alignItems: 'center', gap: '0.85rem' }}>
                        <div style={{
                          width: '42px',
                          height: '42px',
                          borderRadius: '12px',
                          background: cat.color ? `${cat.color}15` : 'rgba(15, 118, 110, 0.1)',
                          border: `1.5px solid ${cat.color ? `${cat.color}35` : 'rgba(15, 118, 110, 0.2)'}`,
                          display: 'flex',
                          alignItems: 'center',
                          justifyContent: 'center',
                          fontSize: '1.3rem',
                          flexShrink: 0
                        }}>
                          {cat.icon || '⚙️'}
                        </div>
                        <div>
                          <strong style={{ color: 'var(--color-text)', fontSize: '1rem', display: 'block' }}>{cat.name}</strong>
                          <span style={{ fontSize: '0.8rem', color: 'var(--color-text-secondary)', fontWeight: '500' }}>ID: {cat.id}</span>
                        </div>
                      </div>
                    </td>
                    <td>
                      <span style={{
                        display: 'inline-flex',
                        alignItems: 'center',
                        gap: '0.35rem',
                        padding: '0.25rem 0.65rem',
                        borderRadius: '8px',
                        background: 'rgba(15, 118, 110, 0.06)',
                        color: 'var(--color-primary)',
                        fontWeight: '800',
                        fontSize: '0.88rem'
                      }}>
                        <Tag size={13} />
                        {productCount} قطع
                      </span>
                    </td>
                    <td style={{ color: 'var(--color-text-secondary)', fontSize: '0.92rem', maxWidth: '320px', fontWeight: '500' }}>
                      {cat.description || 'لا يوجد وصف مدخل لهذا القسم'}
                    </td>
                    <td>
                      <div className="action-buttons static-actions" style={{ justifyContent: 'center' }}>
                        <button 
                          className="btn-icon static-btn" 
                          onClick={() => openModal(cat)}
                          title="تعديل القسم"
                          style={{
                            background: 'rgba(15, 118, 110, 0.08)',
                            color: 'var(--color-primary)',
                            border: '1px solid var(--color-border)',
                            width: '36px',
                            height: '36px',
                            borderRadius: '10px'
                          }}
                        >
                          <Edit2 size={17} />
                        </button>
                        <button 
                          className="btn-icon text-danger static-btn" 
                          onClick={() => deleteCategory(cat.id)}
                          title="حذف القسم"
                          style={{
                            background: 'rgba(239, 68, 68, 0.08)',
                            color: '#ef4444',
                            border: '1px solid rgba(239, 68, 68, 0.2)',
                            width: '36px',
                            height: '36px',
                            borderRadius: '10px'
                          }}
                        >
                          <Trash2 size={17} />
                        </button>
                      </div>
                    </td>
                  </tr>
                );
              })}

              {filteredCategories.length === 0 && (
                <tr>
                  <td colSpan="4" className="text-center" style={{ padding: '3rem 1rem' }}>
                    <div style={{ display: 'flex', flexDirection: 'column', alignItems: 'center', gap: '0.75rem' }}>
                      <Layers size={36} color="var(--color-text-muted)" style={{ opacity: 0.5 }} />
                      <p style={{ color: 'var(--color-text-secondary)', margin: 0 }}>لا توجد أقسام مطابقة لبحثك</p>
                    </div>
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
      </div>

      {/* Add / Edit Category Modal */}
      {isModalOpen && (
        <div 
          className="modal-overlay"
          onClick={closeModal}
        >
          <div 
            className="glass-card modal-content"
            onClick={(e) => e.stopPropagation()}
            style={{ maxWidth: '460px' }}
          >
            <div style={{ display: 'flex', alignItems: 'center', justifyContent: 'space-between', marginBottom: '1.25rem' }}>
              <h3 style={{ margin: 0, display: 'flex', alignItems: 'center', gap: '0.5rem' }}>
                <FolderTree size={22} color="var(--color-primary)" />
                {editingCat ? 'تعديل بيانات القسم' : 'إضافة تصنيف جديد'}
              </h3>
              <button 
                onClick={closeModal}
                style={{ background: 'transparent', border: 'none', cursor: 'pointer', color: 'var(--color-text-secondary)' }}
              >
                <X size={20} />
              </button>
            </div>
            
            <form onSubmit={handleSubmit} style={{ display: 'flex', flexDirection: 'column', gap: '1rem' }}>
              <div style={{ display: 'grid', gridTemplateColumns: '80px 1fr', gap: '0.75rem' }}>
                <div className="form-group" style={{ margin: 0 }}>
                  <label>الرمز / Emoji</label>
                  <input 
                    type="text" 
                    className="form-control"
                    value={formData.icon}
                    onChange={e => setFormData({...formData, icon: e.target.value})}
                    style={{ textAlign: 'center', fontSize: '1.2rem' }}
                    maxLength={2}
                    required
                  />
                </div>
                <div className="form-group" style={{ margin: 0 }}>
                  <label>اسم القسم</label>
                  <input 
                    type="text" 
                    className="form-control"
                    placeholder="مثال: محركات، بودي، كهرباء..."
                    value={formData.name}
                    onChange={e => setFormData({...formData, name: e.target.value})}
                    required
                  />
                </div>
              </div>
              
              <div className="form-group" style={{ margin: 0 }}>
                <label>وصف توضيحي للقسم</label>
                <textarea 
                  className="form-control"
                  placeholder="اذكر نوع القطع التي تندرج تحت هذا التصنيف..."
                  value={formData.description}
                  onChange={e => setFormData({...formData, description: e.target.value})}
                  rows="3"
                />
              </div>
              
              <div className="modal-actions" style={{ marginTop: '0.5rem', display: 'flex', gap: '0.75rem' }}>
                <button 
                  type="submit" 
                  className="btn btn-primary"
                  style={{ display: 'inline-flex', alignItems: 'center', gap: '0.4rem' }}
                >
                  <Sparkles size={16} />
                  {editingCat ? 'حفظ التعديلات' : 'إنشاء القسم'}
                </button>
                <button type="button" className="btn btn-secondary" onClick={closeModal}>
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

export default CategoryManagement;
