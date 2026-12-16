import React, { createContext, useContext, useState, useEffect } from 'react';
import { getItem, setItem } from '../utils/storage';

const OrderContext = createContext();

export const useOrders = () => useContext(OrderContext);

export const OrderProvider = ({ children }) => {
  const [orders, setOrders] = useState([]);

  useEffect(() => {
    setOrders(getItem('rabsh_orders', []));
  }, []);

  const saveOrders = (updated) => {
    setOrders(updated);
    setItem('rabsh_orders', updated);
  };

  const addOrder = (orderData) => {
    const newOrder = {
      ...orderData,
      id: `ord${Date.now()}`,
      status: 'pending', // pending, priced, accepted, delivering, delivered, rejected
      createdAt: new Date().toISOString()
    };
    const updated = [...orders, newOrder];
    saveOrders(updated);
    return newOrder;
  };

  const updateOrderStatus = (orderId, status, extra = {}) => {
    const updated = orders.map(o =>
      o.id === orderId ? { ...o, status, ...extra, updatedAt: new Date().toISOString() } : o
    );
    saveOrders(updated);
  };

  const proposePrice = (orderId, proposedPrice) => {
    updateOrderStatus(orderId, 'priced', { proposedPrice });
  };

  const acceptPrice = (orderId) => {
    updateOrderStatus(orderId, 'accepted');
  };

  const rejectOrder = (orderId) => {
    updateOrderStatus(orderId, 'rejected');
  };

  const assignDelivery = (orderId, driverId) => {
    updateOrderStatus(orderId, 'delivering', { driverId, deliveryDeclinedBy: [] });
  };

  const declineDelivery = (orderId, driverId) => {
    const order = orders.find(item => item.id === orderId);
    if (!order) return;
    const deliveryDeclinedBy = [...new Set([...(order.deliveryDeclinedBy || []), driverId])];
    updateOrderStatus(orderId, 'accepted', { driverId: null, deliveryDeclinedBy });
  };

  const completeDelivery = (orderId) => {
    updateOrderStatus(orderId, 'delivered');
  };

  const getOrdersByStore = (storeId) => orders.filter(o => o.storeId === storeId);
  const getOrdersByUser = (userId) => orders.filter(o => o.userId === userId);
  const getOrdersByDriver = (driverId) => orders.filter(o => o.driverId === driverId);
  const getPendingDeliveryOrders = () => orders.filter(o => o.status === 'accepted' && !o.driverId);

  const value = {
    orders,
    addOrder,
    updateOrderStatus,
    proposePrice,
    acceptPrice,
    rejectOrder,
    assignDelivery,
    declineDelivery,
    completeDelivery,
    getOrdersByStore,
    getOrdersByUser,
    getOrdersByDriver,
    getPendingDeliveryOrders
  };

  return (
    <OrderContext.Provider value={value}>
      {children}
    </OrderContext.Provider>
  );
};
