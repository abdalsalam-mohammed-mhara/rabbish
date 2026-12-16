import React, { createContext, useContext, useState, useEffect } from 'react';
import { getItem, setItem } from '../utils/storage';

const StoreContext = createContext();

export const useStore = () => useContext(StoreContext);

export const StoreProvider = ({ children }) => {
  const [products, setProducts] = useState([]);
  const [categories, setCategories] = useState([]);
  const [stores, setStores] = useState([]);

  const refreshData = () => {
    setProducts(getItem('rabsh_products', []));
    setCategories(getItem('rabsh_categories', []));
    setStores(getItem('rabsh_stores', []));
  };

  useEffect(() => {
    refreshData();
  }, []);

  const getProductById = (id) => products.find(p => p.id === id);
  const getStoreById = (id) => stores.find(s => s.id === id);
  const getCategoryById = (id) => categories.find(c => c.id === id);

  const getProductsByStore = (storeId) => products.filter(p => p.storeId === storeId);
  const getProductsByCategory = (categoryId) => products.filter(p => p.categoryId === categoryId);

  const addProduct = (productData) => {
    const newProduct = {
      ...productData,
      id: `p${Date.now()}`
    };
    const updatedProducts = [...products, newProduct];
    setProducts(updatedProducts);
    setItem('rabsh_products', updatedProducts);
    return newProduct;
  };

  const updateProduct = (productId, updateData) => {
    const updatedProducts = products.map(product => product.id === productId ? { ...product, ...updateData } : product);
    setProducts(updatedProducts);
    setItem('rabsh_products', updatedProducts);
  };

  const deleteProduct = (productId) => {
    const updatedProducts = products.filter(product => product.id !== productId);
    setProducts(updatedProducts);
    setItem('rabsh_products', updatedProducts);
  };

  const addStore = (storeData) => {
    const newStore = { ...storeData, id: storeData.id || `s${Date.now()}` };
    const updatedStores = [...stores, newStore];
    setStores(updatedStores);
    setItem('rabsh_stores', updatedStores);
    return newStore;
  };

  const updateStore = (storeId, updateData) => {
    const updatedStores = stores.map(store => 
      store.id === storeId ? { ...store, ...updateData } : store
    );
    setStores(updatedStores);
    setItem('rabsh_stores', updatedStores);
  };

  const deleteStore = (storeId) => {
    const updatedStores = stores.filter(store => store.id !== storeId);
    setStores(updatedStores);
    setItem('rabsh_stores', updatedStores);
  };

  const value = {
    products,
    categories,
    stores,
    refreshData,
    getProductById,
    getStoreById,
    getCategoryById,
    getProductsByStore,
    getProductsByCategory,
    addProduct,
    updateProduct,
    deleteProduct,
    addStore,
    updateStore,
    deleteStore
  };

  return (
    <StoreContext.Provider value={value}>
      {children}
    </StoreContext.Provider>
  );
};
