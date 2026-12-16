import React, { useEffect, useState } from 'react';
import {
  Save,
  Store,
  Upload,
  ImagePlus,
  Phone,
  MapPin,
  Building,
  FileText,
  CheckCircle2,
  Sparkles,
  Camera,
  ShieldCheck,
  AlertCircle
} from 'lucide-react';
import { motion, AnimatePresence } from 'framer-motion';
import { useAuth } from '../../contexts/AuthContext';
import { useStore } from '../../contexts/StoreContext';
import { prepareLocalImage } from '../../utils/prepareLocalImage';
import './StoreSettings.css';

const emptyForm = {
  name: '',
  phone: '',
  description: '',
  city: '',
  address: '',
  logo: '',
  coverImage: ''
};

const StoreSettings = () => {
  const { currentUser } = useAuth();
  const { stores, updateStore } = useStore();
  const storeId = currentUser?.storeId || 's1';
  const store = stores.find(item => item.id === storeId);
  const [formData, setFormData] = useState(emptyForm);
  const [isSaved, setIsSaved] = useState(false);
  const [imageUploadMessage, setImageUploadMessage] = useState('');

  useEffect(() => {
    if (!store) return;
    setFormData({
      name: store.name || '',
      phone: store.phone || '',
      description: store.description || '',
      city: store.city || '',
      address: store.address || '',
      logo: store.logo || store.logoUrl || '',
      coverImage: store.coverImage || store.coverUrl || ''
    });
  }, [store]);

  const handleChange = (event) =>
    setFormData(current => ({ ...current, [event.target.name]: event.target.value }));

  const handleImageChange = async (event, field) => {
    const file = event.target.files?.[0];
    if (!file) return;
    setImageUploadMessage('جاري تجهيز الصورة...');
    try {
      const image = await prepareLocalImage(file);
      setFormData(current => ({ ...current, [field]: image }));
      setImageUploadMessage('تم تجهيز الصورة؛ احفظ الملف لتطبيق التغيير.');
    } catch (error) {
      setImageUploadMessage(error.message || 'تعذر رفع الصورة.');
    } finally {
      event.target.value = '';
    }
  };

  const handleSubmit = (event) => {
    event.preventDefault();
    updateStore(storeId, formData);
    setIsSaved(true);
    window.setTimeout(() => setIsSaved(false), 3000);
  };

  if (!store) {
    return (
      <div className="glass-card empty-store-view">
        <div className="empty-icon-box">
          <AlertCircle size={44} />
        </div>
        <h2>لا يوجد متجر مرتبط بهذا الحساب</h2>
        <p>يرجى ربط هذا الحساب بمتجر مسجل من لوحة الإدارة أولاً لتتمكن من تعديل الإعدادات.</p>
      </div>
    );
  }

  return (
    <div className="settings-page-wrapper">
      {/* Top Header */}
      <div className="settings-header-banner glass-panel">
        <div className="settings-title-group">
          <div className="settings-badge">
            <Store size={15} />
            <span>ملف المتجر الرقمي</span>
          </div>
          <h1>إعدادات وهوية المتجر</h1>
          <p>
            هذه البيانات تظهر مباشرة لعملاء المنصة في صفحة متجرك وبطاقات قطع الغيار المعروضة.
          </p>
        </div>

        <div className="store-status-pill">
          <ShieldCheck size={18} className="shield-icon" />
          <div>
            <strong>متجر نشط ومعتمد</strong>
            <small>كود المتجر: #{storeId}</small>
          </div>
        </div>
      </div>

      <form className="settings-form-layout" onSubmit={handleSubmit}>
        {/* SECTION 1: Visual Identity (Cover & Logo) */}
        <motion.div
          initial={{ opacity: 0, y: 15 }}
          animate={{ opacity: 1, y: 0 }}
          className="settings-section-card glass-panel"
        >
          <div className="section-card-top">
            <div className="section-icon-wrap">
              <Camera size={20} />
            </div>
            <div>
              <h3>الهوية البصرية للمتجر</h3>
              <p>شعار المتجر وصورة الغلاف التي تمثل علامتك التجارية أمام الزبائن</p>
            </div>
          </div>

          <div className="branding-preview-container">
            {/* Cover Banner Preview */}
            <div
              className="cover-image-preview"
              style={{
                backgroundImage: formData.coverImage ? `url(${formData.coverImage})` : 'none'
              }}
            >
              {!formData.coverImage && (
                <div className="cover-empty-prompt">
                  <ImagePlus size={32} />
                  <span>لم يتم تعيين صورة غلاف بعد</span>
                </div>
              )}

              {/* Logo Circle Overlay */}
              <div className="logo-preview-overlay">
                {formData.logo ? (
                  <img src={formData.logo} alt="شعار المتجر" className="logo-img" />
                ) : (
                  <div className="logo-placeholder">
                    <Store size={36} />
                  </div>
                )}
                <label className="logo-camera-badge" title="تغيير الشعار">
                  <Camera size={16} />
                  <input
                    type="file"
                    accept="image/*"
                    onChange={event => handleImageChange(event, 'logo')}
                  />
                </label>
              </div>
            </div>

            <div className="branding-actions-grid">
              <div className="branding-field-group">
                <label className="branding-btn-label">
                  <Upload size={16} />
                  <span>تغيير صورة الشعار</span>
                  <input
                    type="file"
                    accept="image/*"
                    onChange={event => handleImageChange(event, 'logo')}
                  />
                </label>
                <small>يفضل صورة مربعة 500×500 بكسل بخلفية واضحة</small>
              </div>

              <div className="branding-field-group">
                <label className="branding-btn-label cover-btn">
                  <ImagePlus size={16} />
                  <span>رفع صورة الغلاف</span>
                  <input
                    type="file"
                    accept="image/*"
                    onChange={event => handleImageChange(event, 'coverImage')}
                  />
                </label>
                <small>الأبعاد المقترحة: 1200×400 بكسل</small>
              </div>
            </div>

            {imageUploadMessage && <p className="image-upload-message" role="status">{imageUploadMessage}</p>}

            <div className="cover-url-input-wrap">
              <label className="form-label">أو يمكنك لصق رابط مباشر لصورة الغلاف (URL):</label>
              <input
                type="url"
                name="coverImage"
                className="form-control"
                placeholder="https://example.com/cover.jpg"
                value={formData.coverImage.startsWith('data:') ? '' : formData.coverImage}
                onChange={handleChange}
              />
            </div>
          </div>
        </motion.div>

        {/* SECTION 2: Basic Store Information */}
        <motion.div
          initial={{ opacity: 0, y: 15 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.1 }}
          className="settings-section-card glass-panel"
        >
          <div className="section-card-top">
            <div className="section-icon-wrap teal">
              <Store size={20} />
            </div>
            <div>
              <h3>المعلومات الأساسية ونشاط المتجر</h3>
              <p>اسم المتجر الرسمي ونبذة تعريفية تشرح مجالات اختصاصك وقطع الغيار</p>
            </div>
          </div>

          <div className="settings-fields-grid">
            <div className="form-group full-width">
              <label className="form-label">
                <Store size={15} />
                اسم المتجر التجاري *
              </label>
              <input
                type="text"
                name="name"
                className="form-control"
                placeholder="مثال: رابش طرابلس لقطع غيار كوري وياباني"
                value={formData.name}
                onChange={handleChange}
                required
              />
            </div>

            <div className="form-group full-width">
              <label className="form-label">
                <FileText size={15} />
                نبذة ووصف المتجر
              </label>
              <textarea
                name="description"
                className="form-control"
                placeholder="أخبر الزبائن عن تخصص متجرك، مدة الضمان، ومصادر استيراد القطع..."
                rows="4"
                value={formData.description}
                onChange={handleChange}
              />
            </div>
          </div>
        </motion.div>

        {/* SECTION 3: Contact & Location */}
        <motion.div
          initial={{ opacity: 0, y: 15 }}
          animate={{ opacity: 1, y: 0 }}
          transition={{ delay: 0.2 }}
          className="settings-section-card glass-panel"
        >
          <div className="section-card-top">
            <div className="section-icon-wrap amber">
              <MapPin size={20} />
            </div>
            <div>
              <h3>الموقع الجغرافي وبيانات التواصل</h3>
              <p>كيفية وصول الزبائن ومندوبي الشحن إلى مستودع أو مقر المتجر</p>
            </div>
          </div>

          <div className="settings-fields-grid">
            <div className="form-group">
              <label className="form-label">
                <Phone size={15} />
                رقم هاتف التواصل والواتساب *
              </label>
              <input
                type="tel"
                name="phone"
                className="form-control"
                placeholder="0910000000"
                value={formData.phone}
                onChange={handleChange}
                required
              />
            </div>

            <div className="form-group">
              <label className="form-label">
                <Building size={15} />
                المدينة *
              </label>
              <input
                type="text"
                name="city"
                className="form-control"
                placeholder="مثال: طرابلس، بنغازي، مصراتة..."
                value={formData.city}
                onChange={handleChange}
                required
              />
            </div>

            <div className="form-group full-width">
              <label className="form-label">
                <MapPin size={15} />
                العنوان التفصيلي وموقع المستودع *
              </label>
              <input
                type="text"
                name="address"
                className="form-control"
                placeholder="مثال: طريق السواني، بجوار مصنع الألبان، طرابلس"
                value={formData.address}
                onChange={handleChange}
                required
              />
            </div>
          </div>
        </motion.div>

        {/* Floating / Sticky Actions Bar */}
        <div className="settings-floating-footer glass-panel">
          <div className="footer-status-indicator">
            <AnimatePresence>
              {isSaved ? (
                <motion.div
                  initial={{ opacity: 0, scale: 0.9 }}
                  animate={{ opacity: 1, scale: 1 }}
                  exit={{ opacity: 0 }}
                  className="save-success-pill"
                >
                  <CheckCircle2 size={18} />
                  <span>تم حفظ وتحديث بيانات المتجر بنجاح!</span>
                </motion.div>
              ) : (
                <span className="unsaved-hint">
                  <Sparkles size={16} />
                  لا تنسَ حفظ التغييرات بعد الانتهاء من التعديل
                </span>
              )}
            </AnimatePresence>
          </div>

          <button type="submit" className="btn btn-primary save-settings-btn">
            <Save size={18} />
            <span>حفظ بيانات المتجر</span>
          </button>
        </div>
      </form>
    </div>
  );
};

export default StoreSettings;
