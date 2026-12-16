import { StrictMode } from 'react'
import { createRoot } from 'react-dom/client'
import { BrowserRouter, Navigate, Route, Routes } from 'react-router-dom'
import 'leaflet/dist/leaflet.css'
import './styles.css'
import { I18nProvider } from './i18n'
import { auth } from './api/client'
import Layout from './components/Layout'
import Login from './pages/Login'
import Overview from './pages/Overview'
import Stores from './pages/Stores'
import Applications from './pages/Applications'
import Subscriptions from './pages/Subscriptions'
import Users from './pages/Users'
import Catalog from './pages/Catalog'
import Orders from './pages/Orders'
import Fleet from './pages/Fleet'
import Finance from './pages/Finance'
import SettingsPage from './pages/Settings'

function RequireAuth({ children }) {
  return auth.token() ? children : <Navigate to="/login" replace />
}

createRoot(document.getElementById('root')).render(
  <StrictMode>
    <I18nProvider>
      <BrowserRouter>
        <Routes>
          <Route path="/login" element={<Login />} />
          <Route element={<RequireAuth><Layout /></RequireAuth>}>
            <Route index element={<Overview />} />
            <Route path="stores" element={<Stores />} />
            <Route path="stores/:id" element={<Stores />} />
            <Route path="applications" element={<Applications />} />
            <Route path="applications/:id" element={<Applications />} />
            <Route path="subscriptions" element={<Subscriptions />} />
            <Route path="users" element={<Users />} />
            <Route path="catalog" element={<Catalog />} />
            <Route path="orders" element={<Orders />} />
            <Route path="fleet" element={<Fleet />} />
            <Route path="finance" element={<Finance />} />
            <Route path="settings" element={<SettingsPage />} />
          </Route>
          <Route path="*" element={<Navigate to="/" replace />} />
        </Routes>
      </BrowserRouter>
    </I18nProvider>
  </StrictMode>,
)
