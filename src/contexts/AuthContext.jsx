import React, { createContext, useContext, useState, useEffect } from 'react';
import { getItem, setItem, removeItem } from '../utils/storage';
import { seedDatabase } from '../data/seedData';

const AuthContext = createContext();

export const useAuth = () => useContext(AuthContext);

export const AuthProvider = ({ children }) => {
  const [currentUser, setCurrentUser] = useState(() => {
    seedDatabase();
    return getItem('rabsh_current_user');
  });

  const [accountRequests, setAccountRequests] = useState(() => {
    return getItem('rabsh_account_requests', [
      {
        id: 'req_init_1',
        requestCode: 'REQ-4521',
        name: 'سالم المحمودي',
        email: 'salem@store.ly',
        password: 'password123',
        phone: '0912345678',
        role: 'store_manager',
        city: 'طرابلس',
        storeName: 'رابش السراج المعتمد',
        status: 'pending',
        createdAt: new Date(Date.now() - 86400000).toISOString()
      },
      {
        id: 'req_init_2',
        requestCode: 'REQ-8930',
        name: 'طارق الزنتاني',
        email: 'tariq@delivery.ly',
        password: 'password123',
        phone: '0925556677',
        role: 'driver',
        city: 'بنغازي',
        vehicleType: 'تويوتا بيك أب',
        status: 'pending',
        createdAt: new Date(Date.now() - 43200000).toISOString()
      }
    ]);
  });

  const loading = false;

  const login = (email, password) => {
    const users = getItem('rabsh_users', []);
    const cleanEmail = (email || '').trim().toLowerCase();
    const user = users.find(u => u.email.toLowerCase() === cleanEmail && u.password === password);
    
    if (user) {
      if (user.isActive === false) {
        return { success: false, message: 'تم إيقاف هذا الحساب مؤقتاً من قبل الإدارة.' };
      }
      const userWithoutPassword = { ...user };
      delete userWithoutPassword.password;
      setCurrentUser(userWithoutPassword);
      setItem('rabsh_current_user', userWithoutPassword);
      return { success: true, user: userWithoutPassword };
    }

    // Check if there is a pending account request with this email
    const requests = getItem('rabsh_account_requests', accountRequests);
    const req = requests.find(r => r.email.toLowerCase() === cleanEmail && r.password === password);
    if (req) {
      if (req.status === 'pending') {
        return { 
          success: false, 
          message: `طلب حسابك (${req.requestCode}) ما زال قيد المراجعة والموافقة من قبل السوبر أدمن.`,
          isPendingRequest: true,
          requestCode: req.requestCode
        };
      }
      if (req.status === 'rejected') {
        return { 
          success: false, 
          message: `تم رفض طلب هذا الحساب مسبقاً. كود الطلب: ${req.requestCode}.`,
          isRejectedRequest: true,
          requestCode: req.requestCode
        };
      }
    }

    return { success: false, message: 'البريد الإلكتروني أو كلمة المرور غير صحيحة' };
  };

  const logout = () => {
    setCurrentUser(null);
    removeItem('rabsh_current_user');
  };

  // Submit registration request (Customer, Store Manager, or Driver)
  const submitAccountRequest = (userData) => {
    const users = getItem('rabsh_users', []);
    const requests = getItem('rabsh_account_requests', accountRequests);
    const cleanEmail = userData.email.trim().toLowerCase();

    if (users.some(u => u.email.toLowerCase() === cleanEmail)) {
      return { success: false, message: 'البريد الإلكتروني مسجل مسبقاً في النظام.' };
    }

    if (requests.some(r => r.email.toLowerCase() === cleanEmail && r.status === 'pending')) {
      return { success: false, message: 'يوجد طلب تسجيل معلق بالفعل بهذا البريد الإلكتروني.' };
    }

    const randomDigits = Math.floor(1000 + Math.random() * 9000);
    const requestCode = `REQ-${randomDigits}`;
    const newRequest = {
      ...userData,
      id: `req_${Date.now()}`,
      requestCode,
      email: cleanEmail,
      status: 'pending',
      createdAt: new Date().toISOString()
    };

    const updatedRequests = [newRequest, ...requests];
    setAccountRequests(updatedRequests);
    setItem('rabsh_account_requests', updatedRequests);

    return { 
      success: true, 
      request: newRequest,
      requestCode: newRequest.requestCode,
      password: userData.password
    };
  };

  // Track request status by code/email and password
  const trackAccountRequest = (codeOrEmail, password) => {
    const requests = getItem('rabsh_account_requests', accountRequests);
    const query = (codeOrEmail || '').trim().toUpperCase();
    const queryEmail = (codeOrEmail || '').trim().toLowerCase();

    const request = requests.find(r => 
      (r.requestCode.toUpperCase() === query || r.email.toLowerCase() === queryEmail) &&
      r.password === password
    );

    if (request) {
      return { success: true, request };
    }
    return { 
      success: false, 
      message: 'لم يتم العثور على طلب مطابق لكود الطلب أو البريد وكلمة المرور المدخلة.' 
    };
  };

  // Super Admin approves request
  const approveAccountRequest = (requestId) => {
    const requests = getItem('rabsh_account_requests', accountRequests);
    const users = getItem('rabsh_users', []);
    const req = requests.find(r => r.id === requestId);

    if (!req) return { success: false, message: 'الطلب غير موجود.' };

    // Update request status
    const updatedRequests = requests.map(r => 
      r.id === requestId ? { ...r, status: 'approved', approvedAt: new Date().toISOString() } : r
    );
    setAccountRequests(updatedRequests);
    setItem('rabsh_account_requests', updatedRequests);

    // Create user in rabsh_users so they can login immediately
    const newUser = {
      id: `u_${Date.now()}`,
      name: req.name,
      email: req.email,
      password: req.password,
      phone: req.phone || '',
      role: req.role,
      city: req.city || 'طرابلس',
      isActive: true,
      permissions: req.role === 'store_manager' ? ['products', 'orders', 'settings', 'team'] : ['orders'],
      createdAt: new Date().toISOString()
    };

    // If store manager, also create store if specified
    if (req.role === 'store_manager') {
      const stores = getItem('rabsh_stores', []);
      const newStoreId = `s_${Date.now()}`;
      newUser.storeId = newStoreId;
      const newStore = {
        id: newStoreId,
        name: req.storeName || `متجر ${req.name}`,
        ownerId: newUser.id,
        ownerName: req.name,
        phone: req.phone || '',
        city: req.city || 'طرابلس',
        address: req.address || 'ليبيا',
        status: 'approved',
        isActive: true,
        rating: 5.0,
        createdAt: new Date().toISOString(),
        subscriptionEnd: new Date(Date.now() + 30 * 86400000).toISOString()
      };
      setItem('rabsh_stores', [newStore, ...stores]);
    }

    setItem('rabsh_users', [newUser, ...users]);

    return { success: true, user: newUser };
  };

  // Super Admin rejects request
  const rejectAccountRequest = (requestId, reason = '') => {
    const requests = getItem('rabsh_account_requests', accountRequests);
    const updatedRequests = requests.map(r => 
      r.id === requestId ? { ...r, status: 'rejected', rejectReason: reason, rejectedAt: new Date().toISOString() } : r
    );
    setAccountRequests(updatedRequests);
    setItem('rabsh_account_requests', updatedRequests);
    return { success: true };
  };

  const register = (userData) => {
    return submitAccountRequest(userData);
  };

  const createTeamAccount = (userData) => {
    const users = getItem('rabsh_users', []);
    const email = userData.email.trim().toLowerCase();
    if (users.some(user => user.email.toLowerCase() === email)) {
      return { success: false, message: 'البريد الإلكتروني مستخدم مسبقاً' };
    }
    const newUser = { ...userData, email, id: `u${Date.now()}` };
    setItem('rabsh_users', [...users, newUser]);
    return { success: true, user: { ...newUser, password: undefined } };
  };

  const value = {
    currentUser,
    login,
    logout,
    register,
    submitAccountRequest,
    trackAccountRequest,
    approveAccountRequest,
    rejectAccountRequest,
    accountRequests,
    createTeamAccount,
    isAuthenticated: !!currentUser
  };

  return (
    <AuthContext.Provider value={value}>
      {!loading && children}
    </AuthContext.Provider>
  );
};
