import React, { useEffect, useState } from 'react';
import { NavLink, Outlet, useNavigate, useLocation } from 'react-router-dom';
import { 
  LayoutDashboard, 
  Ticket, 
  Users, 
  RefreshCcw, 
  FileText, 
  BarChart3, 
  Settings, 
  LogOut, 
  Menu, 
  X,
  XCircle,
  Shield,
  UserCheck,
  Trophy,
  DollarSign,
  Coffee,
  Building2,
  Coins,
  Eye,
  Phone,
  SearchCheck,
  Mail,
  BookOpen,
  Send
  ,
  Bell
} from 'lucide-react';
import { useAuth } from '../contexts/AuthContext';
import NotificationPanel from '../components/NotificationPanel';
import type { Notification } from '../components/NotificationPanel';

interface StoppedWorker {
  worker: string;
  label: string;
  effect: string;
  last_run: string | null;
  stopped_for: string;
}
import { apiClient } from '../services/api-client';
import styles from './DashboardLayout.module.css';

const DashboardLayout: React.FC = () => {
  const { user, logout } = useAuth();
  const navigate = useNavigate();
  const location = useLocation();
  const [sidebarOpen, setSidebarOpen] = useState(true);
  const [notificationsOpen, setNotificationsOpen] = useState(false);
  const [notifications, setNotifications] = useState<Notification[]>([]);
  const [stoppedWorkers, setStoppedWorkers] = useState<StoppedWorker[]>([]);

  useEffect(() => {
    let active = true;
    const loadNotifications = async () => {
      try {
        const result = await apiClient.get<{ success: boolean; data: any[]; stopped_workers?: StoppedWorker[] }>('/admin/notifications');
        if (!active) return;
        setStoppedWorkers(result.stopped_workers || []);
        setNotifications((result.data || []).map((item) => ({
          id: String(item.id),
          title: item.payload?.title || item.event_key.replace(/_/g, ' '),
          message: item.payload?.message || `Booking operational notification: ${item.event_key}`,
          time: item.created_at,
          isRead: item.read_at !== null,
          type: item.event_key.includes('failed') || item.event_key.includes('attention') || item.event_key.includes('late') ? 'error'
            : item.event_key.includes('confirmed') ? 'success'
              : item.event_key.includes('retry') ? 'warning' : 'info'
        })));
      } catch {
        if (active) setNotifications([]);
      }
    };
    loadNotifications();
    const timer = window.setInterval(loadNotifications, 60000);
    return () => {
      active = false;
      window.clearInterval(timer);
    };
  }, [location.pathname]);

  const handleLogout = () => {
    logout();
    navigate('/login');
  };

  const toggleSidebar = () => {
    setSidebarOpen(!sidebarOpen);
  };

  return (
    <div className={styles.dashboardContainer}>
      <aside className={`${styles.sidebar} ${sidebarOpen ? '' : styles.collapsed}`}>
        <div className={styles.sidebarHeader}>
          <h2 className={styles.logoText}>
            {sidebarOpen ? 'Rondo Admin' : 'RA'}
          </h2>
          <button className={styles.toggleButton} onClick={toggleSidebar} title={sidebarOpen ? 'Collapse sidebar' : 'Expand sidebar'}>
            {sidebarOpen ? <X size={24} /> : <Menu size={24} />}
          </button>
        </div>

        <div className={styles.sidebarContent}>
          <nav className={styles.sidebarNav}>
            <NavLink to="/dashboard" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
              <LayoutDashboard size={20} />
              {sidebarOpen && <span>Dashboard</span>}
            </NavLink>

            {user && (
              <NavLink to="/bookings" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <Ticket size={20} />
                {sidebarOpen && <span>Event Bookings</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/admin-users" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <Users size={20} />
                {sidebarOpen && <span>Admin Users</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/customer-management" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <UserCheck size={20} />
                {sidebarOpen && <span>Customer Management</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/team-credentials" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <Trophy size={20} />
                {sidebarOpen && <span>Team Credentials</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/ticket-markup" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <DollarSign size={20} />
                {sidebarOpen && <span>Ticket Markup Pricing</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/hospitality" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <Coffee size={20} />
                {sidebarOpen && <span>Hospitality Services</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/venue-hospitality" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <Building2 size={20} />
                {sidebarOpen && <span>Venue Hospitality</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/currencies" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <Coins size={20} />
                {sidebarOpen && <span>Currency Management</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/display-settings" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <Eye size={20} />
                {sidebarOpen && <span>Display Settings</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/roles-management" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <Shield size={20} />
                {sidebarOpen && <span>Roles & Permissions</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/refunds" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <RefreshCcw size={20} />
                {sidebarOpen && <span>Refunds</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/cancellation-requests" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <XCircle size={20} />
                {sidebarOpen && <span>Cancellation Requests</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/content" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <FileText size={20} />
                {sidebarOpen && <span>Content Management</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/content?tab=contact" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <Phone size={20} />
                {sidebarOpen && <span>Contact Page</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/seo-management" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <SearchCheck size={20} />
                {sidebarOpen && <span>SEO Management</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/email-management" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <Mail size={20} />
                {sidebarOpen && <span>Email Management</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/blog-management" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <BookOpen size={20} />
                {sidebarOpen && <span>Blog Management</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/newsletter-subscribers" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <Send size={20} />
                {sidebarOpen && <span>Newsletter Subscribers</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/partners" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <Users size={20} />
                {sidebarOpen && <span>Partners</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/reports" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <BarChart3 size={20} />
                {sidebarOpen && <span>Reports</span>}
              </NavLink>
            )}

            {user && (
              <NavLink to="/settings" className={({ isActive }) => isActive ? styles.activeLink : styles.navLink}>
                <Settings size={20} />
                {sidebarOpen && <span>Settings</span>}
              </NavLink>
            )}
          </nav>
        </div>

        <div className={styles.sidebarFooter}>
          <button className={styles.logoutButton} onClick={handleLogout}>
            <LogOut size={20} />
            {sidebarOpen && <span>Logout</span>}
          </button>
        </div>
      </aside>      <main className={styles.mainContent}>
        <header className={styles.header}>          <div className={styles.headerLeft}>
            <button className={styles.mobileSidebarToggle} onClick={toggleSidebar}>
              <Menu size={24} />
            </button>
          </div><div className={styles.headerRight}>
            <button
              type="button"
              onClick={() => setNotificationsOpen(true)}
              title="Notifications"
              style={{ border: 0, background: 'transparent', cursor: 'pointer', position: 'relative' }}
            >
              <Bell size={20} />
              {notifications.some((item) => !item.isRead) && (
                <span style={{ position: 'absolute', top: -4, right: -4, width: 8, height: 8, borderRadius: '50%', background: '#ef4444' }} />
              )}
            </button>
            <div className={styles.userInfo}>
              <span className={styles.userName}>{user?.name}</span>
              <span className={styles.userRole}>{user?.role?.replace('_', ' ')}</span>
            </div>
            <button 
              className={styles.logoutButtonHeader} 
              onClick={handleLogout}
              title="Logout"
            >
              <LogOut size={18} />
              <span>Logout</span>
            </button>
          </div>
        </header>

        <div className={`${styles.content} ${location.pathname === '/team-credentials' ? styles.fullWidth : ''}`}>
          {stoppedWorkers.map((item) => (
            <div
              key={item.worker}
              role="alert"
              style={{ margin: '0 0 16px', padding: '12px 16px', borderRadius: 8, border: '1px solid #ef4444', background: '#fef2f2', color: '#991b1b' }}
            >
              <strong>{item.label} is not running.</strong> {item.effect}{' '}
              {item.last_run ? `Last successful run: ${item.stopped_for} ago.` : 'It has never run.'} Ask whoever manages the server to check it.
            </div>
          ))}
          <Outlet />
        </div>
        {notificationsOpen && (
          <NotificationPanel
            notifications={notifications}
            onClose={() => setNotificationsOpen(false)}
            onMarkAsRead={async (id) => {
              await apiClient.post(`/admin/notifications/${id}/read`);
              setNotifications((items) => items.map((item) => item.id === id ? { ...item, isRead: true } : item));
            }}
            onMarkAllAsRead={async () => {
              await apiClient.post('/admin/notifications/read-all');
              setNotifications((items) => items.map((item) => ({ ...item, isRead: true })));
            }}
          />
        )}
      </main>
    </div>
  );
};

export default DashboardLayout;
